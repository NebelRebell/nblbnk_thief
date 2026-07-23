-- nblbnk_thief - Player robbery for FiveM
--
-- Copyright (C) the esx_thief contributors (see README)
-- Copyright (C) 2026 NebelRebell (github.com/NebelRebell)
--
-- This program is free software under the GNU General Public License
-- version 3 or later. See the LICENSE file for details.
--
-- Replaces the original __resource.lua.

fx_version 'cerulean'
game 'gta5'

author 'NebelRebell, based on esx_thief by the contributors listed in the README'
description 'Rob other players at gunpoint, with automatic detection of ESX and QBCore'
version '2.0.0'

-- Load order matters: locales fill the Locales table, config.lua selects the
-- active one, the framework bridge exposes the lookup helper. de.lua is now
-- included; the original shipped it but never loaded it.
shared_scripts {
  'config.lua',
  'locales/en.lua',
  'locales/de.lua',
  'locales/fr.lua',
  'locales/sv.lua',
  'locales/pl.lua',
  'bridge/framework.lua',
}

client_scripts {
  'bridge/ui.lua',
  'client/main.lua',
  'client/handsup.lua',
}

server_scripts {
  'bridge/inventory.lua',
  'server/main.lua',
}
