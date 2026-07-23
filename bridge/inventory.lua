-- nblbnk_thief - Bridge adapter for inventory systems
--
-- Copyright (C) 2026 NebelRebell (github.com/NebelRebell)
-- Licensed under the GNU GPL v3 or later, see LICENSE.
--
-- Server side only.

Thief = Thief or {}

if not IsDuplicityVersion() then
  return
end

Thief.InventorySystem = nil

local function detectInventory()
  if Config.Inventory ~= 'auto' then
    return Config.Inventory
  end

  if GetResourceState('ox_inventory') == 'started' then
    return 'ox_inventory'
  end

  if GetResourceState('qb-inventory') == 'started' then
    return 'qb-inventory'
  end

  return Thief.Framework == 'esx' and 'esx' or 'qb'
end

CreateThread(function()
  if not Thief.WaitUntilReady() then
    return
  end

  Thief.InventorySystem = detectInventory()
  print(('^2[nblbnk_thief]^7 Inventory detected: %s'):format(Thief.InventorySystem))
end)

--- Returns a snapshot of a player's inventory as a flat list of
-- { name, label, count }. Only entries with a positive count are included.
function Thief.GetInventory(src)
  local result = {}

  if Thief.InventorySystem == 'ox_inventory' then
    local items = exports.ox_inventory:GetInventoryItems(src) or {}
    for _, item in pairs(items) do
      if item.count and item.count > 0 then
        result[#result + 1] = { name = item.name, label = item.label or item.name, count = item.count }
      end
    end
    return result
  end

  local player = Thief.GetPlayer(src)
  if not player then return result end

  if Thief.Framework == 'esx' then
    for _, item in ipairs(player.inventory or {}) do
      if item.count and item.count > 0 then
        result[#result + 1] = { name = item.name, label = item.label or item.name, count = item.count }
      end
    end
    return result
  end

  -- QBCore
  for _, item in pairs(player.PlayerData.items or {}) do
    if item and item.amount and item.amount > 0 then
      result[#result + 1] = { name = item.name, label = item.label or item.name, count = item.amount }
    end
  end

  return result
end

function Thief.GetItemCount(src, item)
  if Thief.InventorySystem == 'ox_inventory' then
    return tonumber(exports.ox_inventory:GetItemCount(src, item)) or 0
  end

  local player = Thief.GetPlayer(src)
  if not player then return 0 end

  if Thief.Framework == 'esx' then
    local entry = player.getInventoryItem(item)
    return entry and entry.count or 0
  end

  local entry = player.Functions.GetItemByName(item)
  return entry and entry.amount or 0
end

--- Label and limit of an item for the current player, so the caller can
-- check whether a transfer would overflow the thief's inventory.
-- @return string label, number limit  (-1 means no limit)
function Thief.GetItemMeta(src, item)
  if Thief.Framework == 'esx' and Thief.InventorySystem == 'esx' then
    local player = Thief.GetPlayer(src)
    local entry = player and player.getInventoryItem(item)
    if entry then
      return entry.label or item, entry.limit or -1
    end
  end

  -- ox_inventory and qb enforce weight rather than per-item counts, so no
  -- fixed limit is reported; the add call itself will refuse an overflow.
  return item, -1
end

function Thief.AddItem(src, item, count)
  if type(item) ~= 'string' or type(count) ~= 'number' or count <= 0 then
    return false
  end

  if Thief.InventorySystem == 'ox_inventory' then
    return exports.ox_inventory:AddItem(src, item, count) and true or false
  end

  local player = Thief.GetPlayer(src)
  if not player then return false end

  if Thief.Framework == 'esx' then
    player.addInventoryItem(item, count)
    return true
  end

  return player.Functions.AddItem(item, count) and true or false
end

function Thief.RemoveItem(src, item, count)
  if type(item) ~= 'string' or type(count) ~= 'number' or count <= 0 then
    return false
  end

  if Thief.InventorySystem == 'ox_inventory' then
    return exports.ox_inventory:RemoveItem(src, item, count) and true or false
  end

  local player = Thief.GetPlayer(src)
  if not player then return false end

  if Thief.Framework == 'esx' then
    player.removeInventoryItem(item, count)
    return true
  end

  return player.Functions.RemoveItem(item, count) and true or false
end
