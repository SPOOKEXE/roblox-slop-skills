# progression

characters that grow: stats, levels and mastery, items and gear, status effects, abilities, loot tables. read when a game has a stat sheet, equipment, rolled or upgradeable items, buffs and debuffs, skills, classes or drops, in an rpg or in any game that borrows one of them. the currency side (prices, XP curve, quests) is in [currency-loop.md](currency-loop.md), the numbers pass in [balance.md](balance.md), the fight itself in [combat.md](combat.md).

every number below is a starting value, tuned in the balance pass.

## size it first

this file lists a dozen systems, and a game needs few of them to start.
- the first slice has a stat sheet of 3 stats (health, damage and one more), one equip slot, one loot table and the stat pipeline. the loop is played with those before anything is added.
- each further system (sockets, enchants, crafting, pets, mastery, sets) enters when a named gap in the loop calls for it (`roblox-new-content-explore`), one at a time, as a new source into the same pipeline.
- two systems that give the same reward the same way are one system. sockets, enchants and crafted parts all attach modifier rows to an item; pick one for the first year.

## the stat sheet

- primary attributes are the few numbers a player spends points on (3 to 5). each feeds derived stats through a formula in config ("vitality: +10 max health per point").
- derived stats are what other systems read: damage, armor, max health, max resource, move speed, and percent stats such as crit chance, attack speed, cooldown reduction and resistances.
- every stat is a config row: id, display name, default, min, cap, format (flat or percent), group (offense, defense, utility). the stat screen is generated from the rows, so a new stat is a row.
- every stat moves a felt column in the balance table (time to kill, hits to die, minutes per goal). a stat that moves none is cut.
- every attribute is wanted by at least two builds. one that every build maxes, or none picks, is retuned or cut.
- percent stats that remove something carry a hard cap in the row: cooldown reduction 40 to 50%, damage resistance 75%, dodge 50%. uncapped, stacked sources reach 100% and the system they shrink stops existing.

## one stat pipeline

every bonus in the game reaches a stat through one function, in one order.
- final = (base + flat adds) x (1 + sum of percent adds) x each multiplier, then clamped to the row's min and cap.
- a bonus is a modifier row: stat id, kind (flat, percent, multiplier), amount, source id. gear, set bonuses, status effects, titles, pets, zone rules and paid boosts all add rows and remove them by source id. nothing writes a final value.
- percent adds sum: two +50% sources give +100%, not x2.25. multipliers are kept for a short named list (a global event, a paid boost), so compounding is counted on purpose.
- the server resolves a stat when its rows change, never per frame, and replicates the final values. `Humanoid.WalkSpeed` and `Humanoid.MaxHealth` are outputs of the pipeline ([movement.md](movement.md), one modifier stack).
- every light has a source: the stat screen can list each row behind a number ("+12 from Iron Helm, +10% from Fed").
- a paid boost is one more source. the maxed player with every boost active still sits inside the bands in the balance table, or the boost is resized (`roblox-platform` monetization.md).

done when a pure test applies every source in random order, removes them in another order, and each stat is exactly back at its base.

## levels, points and mastery

- the XP curve and level gates are tuned together ([currency-loop.md](currency-loop.md) numbers).
- every level hands the player a choice or an unlock (a point to spend, a skill, a slot, an area). a level that only raises hidden numbers goes unnoticed.
- mastery is a second axis that grows by use: one track per weapon type or skill line, fed by meaningful actions through `RecordStat` ([currency-loop.md](currency-loop.md) quests): hits that land on same-stage enemies, never swings in the air. it gates that line's skills and its top-tier gear, so a new weapon type is a fresh climb for a maxed player.
- skill and talent trees are unlock rows with requirements ([artifacts/unlock-tree.luau](artifacts/unlock-tree.luau)): level the earlier node to open the next.
- points can be taken back: free up to an early level, then for a price that grows. a player locked into a bad build makes a new account or leaves.
- a requirement (level, attribute, mastery) is checked by the server on equip and again whenever the stat drops. a respec that removes the strength an item needs moves that item to the bag, or to the unclaimed mailbox when the bag is full.

## items: definition and instance

- the definition is a config row shared by every copy: id, name, icon, base values, and its capability fields.
- the instance is what the save holds. stackables are `definition id -> count` and carry nothing else. rolled gear is a row with a unique id, its definition id, rarity, rolls, attached modifier ids, lock flags and an optional look id.
- one item kind with optional capability fields (`Equip`, `Consume`, `Material`, `Cosmetic`), not one class per item type. systems ask whether the field is there. food that is also a crafting ingredient is one row with two fields.
- rarity adds things, each tier by a rule in config: one more affix, a higher roll range, a socket. tier names are locked in `words.md`.
- an affix rolls inside a range from the definition. the save holds the roll as a fraction of the range (0 to 1) and the value is computed from config, so a retune of the range reaches every copy already owned.
- show roll quality on the detail card as a percent of the best possible roll, so two copies of one item compare at a glance.
- rolls happen on the server at the grant and are saved in the same write (random rewards, [currency-loop.md](currency-loop.md)).
- sockets, enchants and crafted parts are the same mechanism: modifier rows attached to the instance, fed to the pipeline with the instance id as the source.
- lock flags live on the instance: favourite (set by the player), bound (no trade), no-sell. every path that removes an item (sell, trade, merge, craft, trash) asks one `CanRemove(item, reason)`.
- look is stored apart from stats: a slot holds the stat item and an optional look id. the paid catalogue attaches to looks, so a cosmetic sale never sells power.
- a pet, mount or companion is an item instance with a level field. same model, same pipeline, no parallel system.

## equipment and loadouts

- slots are config: slot id, which item kinds fit, how many. accessory slots share a cap (3 worn, 1 per kind).
- an item names the slots it fills. a two-handed weapon fills main and off hand; nothing else needs to know.
- equip is one server function: it checks ownership, requirements and the slot, swaps the item, and swaps its modifier rows by source id.
- set bonuses count equipped pieces by set id and add rows at thresholds (2 and 4 of 5), so a partial set is still a choice.
- a saved loadout is a named list of instance ids per slot. equipping it is one request, each slot checked by the server; a slot whose item is gone stays as it is and the reply says which.
- the detail card compares against what is equipped (`roblox-ui` flows.md, shop and inventory).

## status effects

- an effect is a data row: id, modifier rows, restriction flags (rooted, silenced, cannot use items), duration, stack rule (refresh, stack to N, strongest wins), tick (damage or healing per second), cleanse group, icon.
- its modifiers enter the pipeline with the effect as source. tick damage goes through the hit resolver ([combat.md](combat.md)) like any other source.
- code asks for the flag (`Has(character, "Silenced")`), never for the effect by name. a new effect with an old flag needs no new code.
- expiry is a server time written once. clients count down locally from it ([artifacts/timed-state.luau](artifacts/timed-state.luau) shows the pattern for combat states).
- a control effect on a player leaves 2 to 3 s of immunity to that flag when it ends, so a group cannot chain it.
- every effect on the player shows an icon with its time left and a tell on the character, and a death names the effect that caused it.

done when every effect row is applied and expired in a test, alone and stacked, and the stats and flags are back at base.

## abilities as recipes

- an ability is a config row: a delivery (self, melee arc, projectile, ground area, locked target), a damage type, an ordered list of operations (on hit: explode radius 8, split in 3, apply burn), a cost and a cooldown.
- each operation is one function in the shared skill registry ([combat.md](combat.md), bosses). a new ability is a row; enemies and bosses draw from the same rows.
- every operation that deals damage calls the hit resolver, and its telegraph uses the same geometry as its hit test.
- composition has a budget: each operation has a power cost, and the total stays under the ability tier's budget, with at most about 3 operations. when players build their own abilities, the server checks the recipe against owned parts and the budget.
- damage types earn their place by behaviour (burn ticks, frost slows, shock chains). types that differ only in color are one type. 3 or 4 is enough for resistances to be a choice.
- the tooltip reads the same row the server uses, and shows the next level's values beside the current ones.

## loot tables

- one table per source id (an enemy kind, a chest tier, a boss): guaranteed rows, then rolled rows of item or sub-table, weight, count range and an optional condition. "nothing" is a row with a weight, so the odds add up in the open.
- nest by rarity: source, then rarity tier, then item. a new item joins its tier's sub-table and no rarity odds move.
- the server rolls with `Random`, once per player in co-op ([combat.md](combat.md)). find bonuses come from the pipeline, are capped, and change weights in one documented way (multiply the rare tiers' weights, renormalise).
- rare rows under about 1% carry visible bad-luck protection ([balance.md](balance.md) randomness).
- a source far below the player pays less: past about 5 to 10 levels of gap the rolled rows thin out, so the best place to farm is the current zone.
- sell-back is a fixed fraction of the buy price (25 to 50%), and a test walks every item and craft chain to prove none sells for more than it costs.
- every grant goes through `Grant` with a reason, which also feeds a short "recently received" list the player can open.

done when:
- a pure test rolls each table 100,000 times, the observed rates match the config within tolerance, and the expected value per kill is the income figure in the balance table.
- a validation test finds no orphans: every item has at least one source, every material at least one recipe or sink that uses it, every recipe output a use.

## power growth

- stat sources compound (level, gear, sets, passives, boosts) while enemy rows usually grow by health alone. left unchecked, the game starts hard and ends as a walkover.
- so the maxed player is a column in the balance table, with every source on, and time to kill and hits to die hold their bands there.
- later zones get harder by behaviour: a new enemy role, a telegraph to learn, two roles that cover each other. an enemy that differs from the last zone's only in health and damage is the same enemy.
- at the top, progress widens instead of climbing: a new weapon line through mastery, a new build, a new set. each widens the choice by a felt step (about 20% in its own situation) without raising the ceiling.

## done

- the pipeline test, the effect test, the loot simulation and the orphan check pass.
- a search of the code finds stats written in one place and items removed through `CanRemove`.
- a new stat, item, effect, ability and loot row were each added as config only, with no new code.
- the starting and the maxed player sit inside the balance bands with every boost active ([balance.md](balance.md) done).
- a save with one of every item kind loads, shows the same rolls and equips the same loadout after a rejoin.
