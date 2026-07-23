-- nblbnk_thief - Bridge adapter for menus and input dialogs
--
-- Copyright (C) 2026 NebelRebell (github.com/NebelRebell)
-- Licensed under the GNU GPL v3 or later, see LICENSE.
--
-- Supports ox_lib, qb-menu and the stock ESX menu.

Thief = Thief or {}

if IsDuplicityVersion() then
  return
end

Thief.MenuSystem = nil

local openOptions = nil

local function detectMenu()
  if Config.Menu ~= 'auto' then
    return Config.Menu
  end

  if GetResourceState('ox_lib') == 'started' then
    return 'ox_lib'
  end

  if GetResourceState('qb-menu') == 'started' then
    return 'qb-menu'
  end

  return 'esx'
end

CreateThread(function()
  if not Thief.WaitUntilReady() then
    return
  end

  Thief.MenuSystem = detectMenu()
  print(('^2[nblbnk_thief]^7 Menu: %s'):format(Thief.MenuSystem))
end)

--- Opens a selection menu.
-- @param options table list of { label, disabled, onSelect }
function Thief.OpenMenu(id, title, options)
  if type(options) ~= 'table' or #options == 0 then
    return
  end

  openOptions = options

  if Thief.MenuSystem == 'ox_lib' then
    local entries = {}
    for index, option in ipairs(options) do
      entries[#entries + 1] = {
        title    = option.label,
        disabled = option.disabled or false,
        onSelect = function()
          if options[index].onSelect then options[index].onSelect() end
        end,
      }
    end
    exports.ox_lib:registerContext({ id = id, title = title, options = entries })
    exports.ox_lib:showContext(id)
    return
  end

  if Thief.MenuSystem == 'qb-menu' then
    local entries = { { header = title, isMenuHeader = true } }
    for index, option in ipairs(options) do
      if option.disabled then
        entries[#entries + 1] = { header = option.label, isMenuHeader = true }
      else
        entries[#entries + 1] = {
          header = option.label,
          params = { event = 'nblbnk_thief:menuSelect', args = { index = index } },
        }
      end
    end
    exports['qb-menu']:openMenu(entries)
    return
  end

  local elements = {}
  for index, option in ipairs(options) do
    if not option.disabled then
      elements[#elements + 1] = { label = option.label, value = index }
    end
  end

  local ESX = exports['es_extended']:getSharedObject()
  ESX.UI.Menu.CloseAll()
  ESX.UI.Menu.Open('default', GetCurrentResourceName(), id, {
    title = title, align = 'top-left', elements = elements,
  }, function(data, menu)
    local option = options[data.current.value]
    menu.close()
    if option and option.onSelect then option.onSelect() end
  end, function(data, menu)
    menu.close()
  end)
end

--- Asks the player for a positive integer. Calls back with the number, or
-- nil when the input was cancelled or not a valid whole number.
function Thief.AskAmount(title, maximum, callback)
  if Thief.MenuSystem == 'ox_lib' then
    local input = exports.ox_lib:inputDialog(title, {
      { type = 'number', label = Thief.L('amount'), min = 1, max = maximum, required = true },
    })
    callback(input and math.floor(tonumber(input[1]) or 0) or nil)
    return
  end

  if Thief.MenuSystem == 'esx' then
    local ESX = exports['es_extended']:getSharedObject()
    ESX.UI.Menu.Open('dialog', GetCurrentResourceName(), 'thief_amount', {
      title = title,
    }, function(data, menu)
      local value = math.floor(tonumber(data.value) or 0)
      menu.close()
      callback(value > 0 and value or nil)
    end, function(data, menu)
      menu.close()
      callback(nil)
    end)
    return
  end

  -- qb-menu has no free-text input of its own; fall back to a small set of
  -- fractions of the maximum so the flow still works without ox_lib.
  local options = {}
  for _, fraction in ipairs({ 1, 0.5, 0.25 }) do
    local value = math.max(1, math.floor(maximum * fraction))
    options[#options + 1] = { label = tostring(value), onSelect = function() callback(value) end }
  end
  Thief.OpenMenu('thief_amount', title, options)
end

function Thief.CloseMenu()
  if Thief.MenuSystem == 'ox_lib' then
    exports.ox_lib:hideContext()
  elseif Thief.MenuSystem == 'esx' then
    exports['es_extended']:getSharedObject().UI.Menu.CloseAll()
  end
end

AddEventHandler('nblbnk_thief:menuSelect', function(payload)
  if not openOptions or type(payload) ~= 'table' then return end
  local option = openOptions[payload.index]
  if option and option.onSelect then option.onSelect() end
end)
