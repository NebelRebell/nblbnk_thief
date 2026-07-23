-- nblbnk_thief - Client logic: robbing the nearest player
--
-- Copyright (C) the esx_thief contributors (see README)
-- Copyright (C) 2026 NebelRebell (github.com/NebelRebell)
-- Licensed under the GNU GPL v3 or later, see LICENSE.
--
-- The client only opens menus and forwards the player's choice. The server
-- decides whether a robbery is allowed and performs every transfer; see
-- server/main.lua.

--- Returns the nearest other player and the distance to them.
-- @return number|nil serverId, number distance
local function getClosestPlayer(maxDistance)
  local ped = PlayerPedId()
  local coords = GetEntityCoords(ped)
  local closest, closestDistance = nil, maxDistance

  for _, playerId in ipairs(GetActivePlayers()) do
    local otherPed = GetPlayerPed(playerId)

    if otherPed ~= ped and DoesEntityExist(otherPed) then
      local distance = #(coords - GetEntityCoords(otherPed))

      if distance < closestDistance then
        closest = GetPlayerServerId(playerId)
        closestDistance = distance
      end
    end
  end

  return closest, closestDistance
end

--- Builds and shows the steal menu from the data the server returned.
local function showStealMenu(target, data)
  local options = {}

  if Config.EnableCash and data.cash and data.cash > 0 then
    options[#options + 1] = {
      label = ('[%s] $%s'):format(Thief.L('cash'), Thief.GroupDigits(data.cash)),
      onSelect = function()
        TriggerServerEvent('nblbnk_thief:steal', target, 'cash', nil, data.cash)
      end,
    }
  end

  if Config.EnableBlackMoney and data.blackMoney and data.blackMoney > 0 then
    options[#options + 1] = {
      label = ('[%s] $%s'):format(Thief.L('black_money'), Thief.GroupDigits(data.blackMoney)),
      onSelect = function()
        TriggerServerEvent('nblbnk_thief:steal', target, 'black_money', nil, data.blackMoney)
      end,
    }
  end

  if Config.EnableInventory and data.inventory then
    for _, item in ipairs(data.inventory) do
      options[#options + 1] = {
        label = ('%s x%d'):format(item.label, item.count),
        onSelect = function()
          -- Ask how many to take, capped at what the victim actually has.
          Thief.AskAmount(Thief.L('amount'), item.count, function(quantity)
            if not quantity then return end
            TriggerServerEvent('nblbnk_thief:steal', target, 'item', item.name, quantity)
          end)
        end,
      }
    end
  end

  if #options == 0 then
    return
  end

  Thief.OpenMenu('nblbnk_thief_steal', Thief.L('target_inventory'), options)
end

-- The server sends this only after it has verified the robbery is allowed.
RegisterNetEvent('nblbnk_thief:openStealMenu', function(target, data)
  showStealMenu(target, data)
end)

-- Start a robbery: ask the server for the nearest player's belongings. The
-- server re-checks distance, hands-up and weapon before answering.
local function startRobbery()
  local target, distance = getClosestPlayer(20.0)

  if not target then
    Thief.Notify('no_players_nearby', 'error')
    return
  end

  if distance > Config.Rob.maxDistance then
    Thief.Notify('too_far', 'error')
    return
  end

  TriggerServerEvent('nblbnk_thief:requestData', target)
end

RegisterCommand('robplayer', function()
  local ped = PlayerPedId()

  if IsEntityDead(ped) or not IsPedOnFoot(ped) then
    return
  end

  if Config.Rob.requireWeapon and not IsPedArmed(ped, 7) then
    Thief.Notify('need_weapon', 'error')
    return
  end

  startRobbery()
end, false)

CreateThread(function()
  if not Thief.WaitUntilReady() then
    return
  end

  RegisterKeyMapping('robplayer', Thief.L('key_rob'), 'keyboard', Config.RobKey)
end)
