-- nblbnk_thief - Server logic
--
-- Copyright (C) the esx_thief contributors (see README)
-- Copyright (C) 2026 NebelRebell (github.com/NebelRebell)
-- Licensed under the GNU GPL v3 or later, see LICENSE.
--
-- SECURITY REWRITE. The original server accepted "steal X from player Y" and
-- "give me player Y's full inventory" from any client with no checks at all:
-- no proximity, no hands-up requirement, no source/target check, no amount
-- validation. A modified client could drain or inspect any player on the
-- server from anywhere. Every action here now re-verifies all of that from
-- state the server controls.

-- Hands-up state per player source: { up = boolean, time = os.time() }
local handsUp = {}

-- ---------------------------------------------------------------------------
-- Hands up
-- ---------------------------------------------------------------------------

RegisterNetEvent('nblbnk_thief:setHandsUp', function(up)
  local src = source
  -- A player may only ever set their OWN hands-up state, which is inherently
  -- safe: claiming to have your hands up only makes you robbable.
  handsUp[src] = { up = up and true or false, time = os.time() }
end)

AddEventHandler('playerDropped', function()
  -- The original never cleaned this table, leaking an entry per player and
  -- leaving stale hands-up state behind.
  handsUp[source] = nil
end)

-- ---------------------------------------------------------------------------
-- Shared validation
-- ---------------------------------------------------------------------------

--- Verifies that `src` is allowed to rob `target` right now. Every check
-- uses server-side state.
-- @return boolean ok, string|nil errorKey
local function canRob(src, target)
  if type(target) ~= 'number' or target == src then
    return false
  end

  if not Thief.GetPlayer(src) or not Thief.GetPlayer(target) then
    return false
  end

  if Config.Rob.requireHandsUp then
    local state = handsUp[target]

    if not state or not state.up then
      return false, 'no_hands_up'
    end

    if (os.time() - state.time) > Config.Rob.handsUpTimeout then
      return false, 'no_hands_up'
    end
  end

  if Config.Rob.requireWeapon and not Thief.GetCurrentWeapon(src) then
    return false, 'need_weapon'
  end

  -- Proximity from the actual ped positions, so the client cannot claim to
  -- be next to a victim it is nowhere near.
  local pedA, pedB = GetPlayerPed(src), GetPlayerPed(target)

  if not pedA or pedA == 0 or not pedB or pedB == 0 then
    return false
  end

  if #(GetEntityCoords(pedA) - GetEntityCoords(pedB)) > Config.Rob.maxDistance then
    return false, 'too_far'
  end

  return true
end

--- Ensures an amount is a positive whole number not exceeding a cap.
local function saneAmount(amount, cap)
  amount = tonumber(amount)

  if not amount or amount ~= math.floor(amount) or amount <= 0 then
    return nil
  end

  if cap and amount > cap then
    return nil
  end

  return amount
end

-- ---------------------------------------------------------------------------
-- Revealing the target's belongings
--
-- Gated behind the same checks as the theft itself, so a client cannot use
-- it to snoop on arbitrary players.
-- ---------------------------------------------------------------------------

RegisterNetEvent('nblbnk_thief:requestData', function(target)
  local src = source
  local ok, errKey = canRob(src, target)

  if not ok then
    if errKey then Thief.Notify(src, errKey, 'error') end
    return
  end

  local data = {
    cash       = Config.EnableCash and Thief.GetCash(target) or 0,
    blackMoney = Config.EnableBlackMoney and Thief.GetBlackMoney(target) or 0,
    inventory  = Config.EnableInventory and Thief.GetInventory(target) or {},
  }

  TriggerClientEvent('nblbnk_thief:openStealMenu', src, target, data)
end)

-- ---------------------------------------------------------------------------
-- Stealing
-- ---------------------------------------------------------------------------

RegisterNetEvent('nblbnk_thief:steal', function(target, kind, itemName, amount)
  local src = source
  local ok, errKey = canRob(src, target)

  if not ok then
    if errKey then Thief.Notify(src, errKey, 'error') end
    return
  end

  -- ---- Cash ----
  if kind == 'cash' then
    if not Config.EnableCash then return end

    amount = saneAmount(amount, Thief.GetCash(target))
    if not amount then
      Thief.Notify(src, 'imp_invalid_amount', 'error')
      return
    end

    Thief.RemoveCash(target, amount)
    Thief.AddCash(src, amount)

    local shown = Thief.GroupDigits(amount)
    Thief.NotifyRaw(src, ('%s ~g~$%s ~w~%s'):format(Thief.L('you_stole'), shown, Thief.L('from_your_target')), 'success')
    Thief.NotifyRaw(target, ('%s ~r~$%s'):format(Thief.L('someone_stole'), shown), 'error')
    return
  end

  -- ---- Black money ----
  if kind == 'black_money' then
    if not Config.EnableBlackMoney then return end

    amount = saneAmount(amount, Thief.GetBlackMoney(target))
    if not amount then
      Thief.Notify(src, 'imp_invalid_amount', 'error')
      return
    end

    if not Thief.RemoveBlackMoney(target, amount) then return end
    Thief.AddBlackMoney(src, amount)

    local shown = Thief.GroupDigits(amount)
    Thief.NotifyRaw(src, ('%s ~g~$%s ~w~%s %s'):format(Thief.L('you_stole'), shown, Thief.L('of_black_money'), Thief.L('from_your_target')), 'success')
    Thief.NotifyRaw(target, ('%s ~r~$%s ~w~%s'):format(Thief.L('someone_stole'), shown, Thief.L('of_black_money')), 'error')
    return
  end

  -- ---- Inventory item ----
  if kind == 'item' then
    if not Config.EnableInventory or type(itemName) ~= 'string' then return end

    amount = saneAmount(amount, Thief.GetItemCount(target, itemName))
    if not amount then
      Thief.Notify(src, 'invalid_quantity', 'error')
      return
    end

    local label, limit = Thief.GetItemMeta(src, itemName)

    -- Respect the thief's own carry limit where the inventory reports one.
    if limit and limit ~= -1 and (Thief.GetItemCount(src, itemName) + amount) > limit then
      Thief.Notify(src, 'ex_inv_lim_source', 'error')
      Thief.Notify(target, 'ex_inv_lim_target', 'inform')
      return
    end

    if not Thief.RemoveItem(target, itemName, amount) then return end
    Thief.AddItem(src, itemName, amount)

    Thief.NotifyRaw(src, ('%s ~g~x%d %s ~w~%s'):format(Thief.L('you_stole'), amount, label, Thief.L('from_your_target')), 'success')
    Thief.NotifyRaw(target, ('%s ~r~x%d %s'):format(Thief.L('someone_stole'), amount, label), 'error')
    return
  end
end)
