# nblbnk_thief

**Rob other players at gunpoint — one install, runs on both ESX and QBCore.**

A victim raises their hands, a thief draws a weapon, steps close and takes
cash, black money or items straight from their pockets. A small, sharp
interaction — and, in its original form, a serious security hole. This
version closes it.

Shipped languages: **English, German, French, Swedish, Polish.**

---

## How it works

1. A player presses **X** to raise their hands (rebindable). This tells the
   server they may be robbed.
2. A thief holds a weapon, stands within a few metres and presses **G**
   (rebindable).
3. The thief sees the victim's cash, black money and inventory and picks what
   to take; for items they choose an amount.
4. The server verifies everything and moves the goods.

---

## One resource, both frameworks

| Area | Detected | Fallback |
| :--- | :--- | :--- |
| **Framework** | `es_extended`, `qb-core` | resource stays inactive and says so |
| **Inventory** | `ox_inventory`, `qb-inventory` | the framework's stock inventory |
| **Menu** | `ox_lib`, `qb-menu` | the stock ESX menu |

Black money is an ESX `black_money` account. QBCore has no such account, so
there it is handled as a configurable inventory item
(`Config.BlackMoneyItemQB`, default `markedbills`); set it to `false` to
disable black money on QBCore.

## Installation

1. Copy the folder to `resources/nblbnk_thief`.
2. Add `ensure nblbnk_thief` to your `server.cfg`.
3. Restart. The console reports which framework, inventory and menu were
   detected.

There is no database step: this resource stores nothing.

## Configuration

Everything is in `config.lua`: locale, framework and inventory overrides,
what may be stolen, the black-money item for QBCore, the robbery rules
(distance, hands-up requirement, weapon requirement, hands-up timeout) and
the two key bindings.

---

## What was fixed

The original had a catastrophic security flaw. The whole "hands up, draw a
weapon, stand close, open a menu" sequence existed **only on the client**;
the server accepted the result without a single check.

### Security

1. **Anyone could rob anyone, from anywhere.** `esx_thief:stealPlayerItem`
   was a server event taking `target, itemType, itemName, amount` straight
   from the client and moving money or items with no validation at all — no
   proximity, no hands-up requirement, no check that the two players were
   different, no amount sanity. A modified client could run

   ```lua
   TriggerServerEvent('esx_thief:stealPlayerItem', anyPlayerId, 'item_money', nil, 9999999)
   ```

   and drain any player on the server instantly and repeatedly. The theft is
   now a single server event that re-checks, from server-side state, that the
   victim has their hands up, that the thief holds a weapon, that the two are
   within range (measured from the actual ped positions) and that the amount
   is a positive whole number the victim actually has.

2. **Anyone could read anyone's pockets.** `esx_thief:getOtherPlayerData`
   returned any player's full inventory, accounts and cash to any client that
   asked, with no checks. Revealing a victim's belongings is now gated behind
   the exact same validation as the theft.

3. **Hands-up state was never cleaned up and never timed out.** The server
   table grew by one entry per player and kept stale state forever. It is now
   cleared on disconnect, and a hands-up older than a configurable timeout is
   rejected.

### Defects

4. **Your German translation was never loaded.** `de.lua` shipped with the
   resource but was missing from the manifest, so it never applied. It is
   included now.

5. **The server referenced two locale keys that did not exist in English**
   (`of_black_money`, `imp_invalid_amount`), so those messages fell back to
   French or to the raw key. Both are defined now.

6. **Non-numeric amount input crashed the flow.** The item amount came from a
   text dialog and was compared with `> 0` without a number check, so a
   non-numeric entry raised a Lua error. Amounts are validated now.

7. **A disconnected target threw.** The steal handler called inventory
   methods on the target player object without a nil check.

8. **Dead, duplicated code.** A second `getValue` net-event mechanism
   mirrored the server callback and was never used; both of its branches were
   identical anyway. Removed.

### Structure

9. `__resource.lua` replaced by `fxmanifest.lua` with `fx_version 'cerulean'`.
10. All ESX calls moved behind bridge adapters, which is what makes QBCore
    support possible; the ESX-only `_U` helper became a locale lookup of its
    own, so the resource no longer depends on `@es_extended/locale.lua`.
11. **X and G were hardcoded**; both are rebindable key mappings now.

## Security model

The client shows menus and forwards a choice. The server owns every transfer
and, before both revealing a victim's belongings and moving anything,
re-verifies hands-up state, the weapon, the distance from the real ped
positions, that thief and victim differ, and that the amount is a positive
whole number within what the victim holds.

## Testing status

**Verified.** All Lua files parse cleanly. Static analysis for accidental
globals. Every event name cross-checked between client and server. Locale key
sets compared across all five languages.

**Not verified.** No test run on a live FXServer, against neither ESX nor
QBCore. QBCore black-money handling assumes an item; adjust
`Config.BlackMoneyItemQB` to your server.

## Known limits

- **The victim must cooperate** by raising their hands, as in the original.
  This is a consent-style robbery mechanic, not a forced one.
- **No cooldown between robberies** beyond the hands-up requirement. Add one
  if your server needs it.

---

## Authors and licence

This resource is a fork of **`esx-community/esx_thief`** and builds on the
work of everyone in its history: **ElPumpo**, **Delduwaht**, **LuaDeldu**,
**MajorMarcin**, **Samuel** and **Vanheden**. The German translation was
contributed by **NebelRebell**.

Reworked, and hardened against the exploits above, by **NebelRebell** —
<https://github.com/NebelRebell>.

Released under the **GNU General Public License version 3 or later**, the
licence the original carried, left unchanged. Full text in [`LICENSE`](LICENSE.txt).
Anyone redistributing this resource — modified or not — must also release it
under the GPL-3.0, ship the source and keep the copyright notices intact.
