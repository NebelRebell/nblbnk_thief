-- nblbnk_thief - Client logic: hands up
--
-- Copyright (C) the esx_thief contributors (see README)
-- Copyright (C) 2026 NebelRebell (github.com/NebelRebell)
-- Licensed under the GNU GPL v3 or later, see LICENSE.
--
-- Raising your hands tells the server you may be robbed. The state is stored
-- server side and required there before any robbery can happen.

local ANIM_DICT = 'random@mugging3'
local ANIM_NAME = 'handsup_standing_base'

local handsUp = false
local canToggle = true

--- Lets other resources (e.g. a jail script) block the hands-up toggle.
AddEventHandler('handsup:toggle', function(allowed)
  canToggle = allowed and true or false
end)

local function loadAnim()
  if HasAnimDictLoaded(ANIM_DICT) then
    return true
  end

  RequestAnimDict(ANIM_DICT)

  for _ = 1, 100 do
    if HasAnimDictLoaded(ANIM_DICT) then
      return true
    end
    Wait(10)
  end

  return false
end

local function toggleHandsUp()
  if not canToggle then
    return
  end

  local ped = PlayerPedId()

  if handsUp then
    handsUp = false
    ClearPedSecondaryTask(ped)
    TriggerServerEvent('nblbnk_thief:setHandsUp', false)
  else
    if not loadAnim() then
      return
    end

    handsUp = true
    TaskPlayAnim(ped, ANIM_DICT, ANIM_NAME, 6.0, -6.0, -1, 49, 0, false, false, false)
    TriggerServerEvent('nblbnk_thief:setHandsUp', true)
  end
end

RegisterCommand('handsup', function()
  toggleHandsUp()
end, false)

CreateThread(function()
  if not Thief.WaitUntilReady() then
    return
  end

  RegisterKeyMapping('handsup', Thief.L('key_handsup'), 'keyboard', Config.HandsUpKey)
end)

-- Keep the animation running while hands are up; some actions clear it.
CreateThread(function()
  while true do
    local wait = 500

    if handsUp then
      wait = 200
      local ped = PlayerPedId()

      if not IsEntityPlayingAnim(ped, ANIM_DICT, ANIM_NAME, 3) then
        if loadAnim() then
          TaskPlayAnim(ped, ANIM_DICT, ANIM_NAME, 6.0, -6.0, -1, 49, 0, false, false, false)
        end
      end
    end

    Wait(wait)
  end
end)

AddEventHandler('onResourceStop', function(resource)
  if resource ~= GetCurrentResourceName() then
    return
  end

  if handsUp then
    ClearPedSecondaryTask(PlayerPedId())
  end
end)
