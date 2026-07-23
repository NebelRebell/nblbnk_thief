-- nblbnk_thief - Bridge adapter for ESX and QBCore
--
-- Copyright (C) 2026 NebelRebell (github.com/NebelRebell)
-- Licensed under the GNU GPL v3 or later, see LICENSE.
--
-- The rest of the resource only calls functions from this module. The
-- original was ESX only and reached into ESX from every file.

Thief = Thief or {}

local isServer = IsDuplicityVersion()

Thief.Framework = nil   -- 'esx' | 'qbcore'
Thief.Ready = false

local ESX, QB

-- ---------------------------------------------------------------------------
-- Localisation
-- ---------------------------------------------------------------------------

function Thief.L(key, ...)
  local active = Locales and Locales[Config.Locale]
  local fallback = Locales and Locales['en']
  local text = (active and active[key]) or (fallback and fallback[key]) or key

  if select('#', ...) > 0 then
    return text:format(...)
  end

  return text
end

--- Formats a number with thousands separators.
function Thief.GroupDigits(value)
  if Thief.Framework == 'esx' and ESX and ESX.Math and ESX.Math.GroupDigits then
    return ESX.Math.GroupDigits(value)
  end

  local formatted = tostring(math.floor(tonumber(value) or 0))
  while true do
    local n
    formatted, n = formatted:gsub('^(-?%d+)(%d%d%d)', '%1,%2')
    if n == 0 then break end
  end

  return formatted
end

-- ---------------------------------------------------------------------------
-- Detection
-- ---------------------------------------------------------------------------

local function detectFramework()
  if Config.Framework ~= 'auto' then
    return Config.Framework
  end

  if GetResourceState('es_extended') == 'started' then
    return 'esx'
  end

  if GetResourceState('qb-core') == 'started' then
    return 'qbcore'
  end

  return nil
end

local function acquireCoreObject()
  if Thief.Framework == 'esx' then
    local ok, obj = pcall(function()
      return exports['es_extended']:getSharedObject()
    end)

    if ok and obj then
      ESX = obj
      return true
    end

    TriggerEvent('esx:getSharedObject', function(obj2) ESX = obj2 end)

    local waited = 0
    while not ESX and waited < 5000 do
      Wait(100)
      waited = waited + 100
    end

    return ESX ~= nil
  end

  if Thief.Framework == 'qbcore' then
    local ok, obj = pcall(function()
      return exports['qb-core']:GetCoreObject()
    end)

    if ok and obj then
      QB = obj
      return true
    end

    return false
  end

  return false
end

CreateThread(function()
  local waited = 0

  while not Thief.Framework and waited < 30000 do
    Thief.Framework = detectFramework()
    if Thief.Framework then break end
    Wait(500)
    waited = waited + 500
  end

  if not Thief.Framework then
    print('^1[nblbnk_thief]^7 No supported framework found. Expected ' ..
          'es_extended or qb-core. The resource stays inactive.')
    return
  end

  if not acquireCoreObject() then
    print(('^1[nblbnk_thief]^7 Framework %s detected but its shared object ' ..
           'was unreachable. The resource stays inactive.'):format(Thief.Framework))
    Thief.Framework = nil
    return
  end

  Thief.Ready = true
  print(('^2[nblbnk_thief]^7 Framework detected: %s | locale: %s')
        :format(Thief.Framework, Config.Locale))
end)

function Thief.WaitUntilReady(timeout)
  local waited = 0
  timeout = timeout or 30000

  while not Thief.Ready and waited < timeout do
    Wait(100)
    waited = waited + 100
  end

  return Thief.Ready
end

-- ===========================================================================
-- Server side: money and identity
-- ===========================================================================

if isServer then

  function Thief.GetPlayer(src)
    if not Thief.Ready or not src then
      return nil
    end

    if Thief.Framework == 'esx' then
      return ESX.GetPlayerFromId(src)
    end

    return QB.Functions.GetPlayer(src)
  end

  --- Display name of a player.
  function Thief.GetName(src)
    local player = Thief.GetPlayer(src)

    if not player then
      return ('ID %s'):format(tostring(src))
    end

    if Thief.Framework == 'esx' then
      return player.getName()
    end

    local ci = player.PlayerData.charinfo
    return ('%s %s'):format(ci.firstname, ci.lastname)
  end

  --- Cash on hand.
  function Thief.GetCash(src)
    local player = Thief.GetPlayer(src)

    if not player then
      return 0
    end

    if Thief.Framework == 'esx' then
      return tonumber(player.getMoney()) or 0
    end

    return tonumber(player.PlayerData.money.cash) or 0
  end

  function Thief.RemoveCash(src, amount)
    local player = Thief.GetPlayer(src)
    if not player then return false end

    if Thief.Framework == 'esx' then
      player.removeMoney(amount)
      return true
    end

    return player.Functions.RemoveMoney('cash', amount) and true or false
  end

  function Thief.AddCash(src, amount)
    local player = Thief.GetPlayer(src)
    if not player then return false end

    if Thief.Framework == 'esx' then
      player.addMoney(amount)
      return true
    end

    return player.Functions.AddMoney('cash', amount) and true or false
  end

  --- Black money. ESX keeps it in the `black_money` account; QBCore has no
  -- such account, so it is handled as an inventory item there.
  function Thief.GetBlackMoney(src)
    if Thief.Framework == 'esx' then
      local player = Thief.GetPlayer(src)
      if not player then return 0 end
      local acc = player.getAccount('black_money')
      return acc and tonumber(acc.money) or 0
    end

    if not Config.BlackMoneyItemQB then
      return 0
    end

    return Thief.GetItemCount(src, Config.BlackMoneyItemQB)
  end

  function Thief.RemoveBlackMoney(src, amount)
    if Thief.Framework == 'esx' then
      local player = Thief.GetPlayer(src)
      if not player then return false end
      player.removeAccountMoney('black_money', amount)
      return true
    end

    if not Config.BlackMoneyItemQB then return false end
    return Thief.RemoveItem(src, Config.BlackMoneyItemQB, amount)
  end

  function Thief.AddBlackMoney(src, amount)
    if Thief.Framework == 'esx' then
      local player = Thief.GetPlayer(src)
      if not player then return false end
      player.addAccountMoney('black_money', amount)
      return true
    end

    if not Config.BlackMoneyItemQB then return false end
    return Thief.AddItem(src, Config.BlackMoneyItemQB, amount)
  end

  --- Name of the weapon the player currently holds, or nil if unarmed.
  -- Used to verify the "must hold a weapon" rule server side.
  function Thief.GetCurrentWeapon(src)
    local ped = GetPlayerPed(src)

    if not ped or ped == 0 then
      return nil
    end

    local weapon = GetSelectedPedWeapon(ped)

    -- Fists count as unarmed.
    if weapon == GetHashKey('WEAPON_UNARMED') or weapon == 0 then
      return nil
    end

    return weapon
  end

  function Thief.Notify(src, key, kind, ...)
    TriggerClientEvent('nblbnk_thief:notify', src, key, kind or 'inform', { ... })
  end

  --- Sends a message built from a locale key plus a coloured suffix, so the
  -- steal notifications read in each player's own language.
  function Thief.NotifyRaw(src, message, kind)
    TriggerClientEvent('nblbnk_thief:notifyRaw', src, message, kind or 'inform')
  end

-- ===========================================================================
-- Client side
-- ===========================================================================

else

  function Thief.Notify(key, kind, ...)
    Thief.NotifyRaw(Thief.L(key, ...), kind)
  end

  function Thief.NotifyRaw(message, kind)
    kind = kind or 'inform'

    if GetResourceState('ox_lib') == 'started' then
      exports.ox_lib:notify({ description = message, type = kind })
      return
    end

    if Thief.Framework == 'qbcore' and QB then
      QB.Functions.Notify(message, kind == 'inform' and 'primary' or kind)
      return
    end

    if Thief.Framework == 'esx' and ESX then
      ESX.ShowNotification(message)
      return
    end

    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(message)
    EndTextCommandThefeedPostTicker(false, true)
  end

  RegisterNetEvent('nblbnk_thief:notify', function(key, kind, args)
    if type(key) ~= 'string' then return end
    Thief.Notify(key, kind, table.unpack(args or {}))
  end)

  RegisterNetEvent('nblbnk_thief:notifyRaw', function(message, kind)
    if type(message) ~= 'string' then return end
    Thief.NotifyRaw(message, kind)
  end)

end
