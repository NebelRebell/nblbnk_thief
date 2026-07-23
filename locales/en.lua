-- nblbnk_thief - English locale
--
-- Copyright (C) the esx_thief contributors (see README)
-- Copyright (C) 2026 NebelRebell (github.com/NebelRebell)
-- Licensed under the GNU GPL v3 or later, see LICENSE.
--
-- English is the fallback locale, so this file must stay complete. It also
-- adds two keys the original referenced on the server but never defined in
-- English (`of_black_money`, `imp_invalid_amount`).

Locales = Locales or {}

Locales['en'] = {
  no_hands_up       = "The target does not have their hands up.",
  cash              = 'Cash',
  black_money       = 'Black money',
  inventory         = 'Inventory',
  target_inventory  = 'Target inventory',
  steal             = 'Steal',
  ['return']        = 'Back',
  action_choice     = 'Choose an action',
  amount            = 'Amount',
  too_far           = 'You are too far away to do that.',
  no_players_nearby = 'No players nearby.',
  need_weapon       = 'You need to be holding a weapon.',
  ex_inv_lim_source = 'You do not have enough room in your inventory.',
  ex_inv_lim_target = 'The target does not have enough room in their inventory.',
  you_stole         = 'You stole',
  from_your_target  = 'from your target',
  someone_stole     = 'Someone stole',
  of_black_money    = 'of black money',
  invalid_quantity  = 'Invalid quantity.',
  imp_invalid_amount = 'Invalid amount.',
  key_handsup       = 'Raise or lower your hands',
  key_rob           = 'Rob the nearest player',
}
