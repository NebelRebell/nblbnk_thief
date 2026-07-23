-- nblbnk_thief - Configuration
--
-- Copyright (C) the esx_thief contributors (see README)
-- Copyright (C) 2026 NebelRebell (github.com/NebelRebell)
-- Licensed under the GNU GPL v3 or later, see LICENSE.

Config = {}

-- Active locale. Shipped: 'en', 'de', 'fr', 'sv', 'pl'.
-- Missing keys fall back to English.
Config.Locale = 'en'

-- Force a framework instead of detecting it. 'auto' | 'esx' | 'qbcore'
Config.Framework = 'auto'

-- Force an inventory system. 'auto' | 'ox_inventory' | 'qb-inventory' | 'esx' | 'qb'
Config.Inventory = 'auto'

-- Force a menu system. 'auto' | 'ox_lib' | 'qb-menu' | 'esx'
Config.Menu = 'auto'

-- What a thief may take.
Config.EnableCash       = true
Config.EnableBlackMoney = true
Config.EnableInventory  = true

-- Black money source.
-- ESX holds it in the `black_money` account. QBCore has no such account, so
-- it is treated as this inventory item instead; set to false to disable
-- black money on QBCore.
Config.BlackMoneyItemQB = 'markedbills'

-- Robbery rules. All of these are ENFORCED SERVER SIDE; the client values
-- below are only for the initial prompt.
Config.Rob = {
  -- Maximum distance in metres between thief and victim. Checked on the
  -- server from GetEntityCoords, so it cannot be spoofed by the client.
  maxDistance = 3.0,

  -- The victim must have their hands up. This was the original's intent but
  -- it was only ever checked on the client; the server now requires it too.
  requireHandsUp = true,

  -- The thief must be holding a weapon. Also re-checked server side via the
  -- ped's current weapon.
  requireWeapon = true,

  -- A hands-up state older than this many seconds is treated as stale and
  -- rejected, so a victim who put their hands up and walked off long ago
  -- cannot be robbed on that basis.
  handsUpTimeout = 300,
}

-- Key to raise and lower hands. Rebindable under
-- Settings > Key Bindings > FiveM. The original hardcoded X.
Config.HandsUpKey = 'X'

-- Key to start robbing the nearest player. The original hardcoded G.
Config.RobKey = 'G'
