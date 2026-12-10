# monetization in depth

read before deciding what to sell, at what price, where it is offered, or how a starter pack, bundle, subscription, season pass, VIP or rewarded ad is shaped.
the transaction code (receipts, ownership checks, grants) is in [purchases.md](purchases.md). policy gates, odds and fair presentation are in [compliance.md](compliance.md). recurring offers on a clock are in [live-ops.md](live-ops.md). the earn and spend loop is in `roblox-gameplay` currency-loop.md, and reasons to come back are in `roblox-gameplay` replayability.md.

source strength: strong = Roblox docs and announcements, or the GameAnalytics 2025 Roblox benchmark. observed = patterns across real catalogues and purchase logs. weak = blogs and pricing guides. numbers below carry their source.

## rules

- the paid catalogue sits on a game that is already fun free. Roblox discovery weighs retention and monetization together (Aug 2026, strong): if retention is low, fix the core loop before adding products.
- fair and optional, offered at natural moments, never paywalling the fun. no pay-to-win in competitive modes, no paywalled progress, no punishing free players, no aggressive popups.
- never sell a fix for a pain the game created on purpose: streak restores sold on loss aversion, timers that exist only to be skipped. Roblox docs say players dislike appointment mechanics and removable timers; sell skips only on timers that exist for pacing.
- sell to two buyers: tourists want something now (cheap entry, consumables, starter pack), locals want long-term value (passes, subscriptions, season pass, recurring bundles).
- repeatable products earn far more than one-time items (strong). passes convert players into payers; currency packs and big bundles make the money (observed).
- breadth matters: a paying session buys 5 to 13 products in 1 to 3 minutes, sweeping the catalogue (observed). a narrow catalogue capped at 299 with no automation, timed boost, luck, bulk or repeatable product leaves most of that sweep unspent.
- descriptions state the exact effect in numbers ("x2 cash from every source", "+100 slots"). vague copy refunds badly and breaks fair presentation.

## the catalogue

games ship 5 to 9 passes; a full simulator sold about 21 products in all (observed).

| kind | sold as | examples |
|---|---|---|
| automation | pass | auto collect, auto sell, auto rebirth, auto upgrade, auto open, buy-max button, instant auto shuffle. 95 to 199 (weak) |
| stat multipliers | pass, or a product ladder | x2 cash (250 to 400, weak), x2 XP, +50% cash, double health, faster, more ammo |
| luck | pass, or a product ladder | lucky roll, ultra lucky, +1 loot roll. ~99+ (weak). luck on a paid roll is a paid random item modifier ([compliance.md](compliance.md)) |
| capacity | pass | +100 inventory slots, +500 slots for 199 (weak), +1 equip, dual wielding, infinite storage |
| access and tools | pass | freecam, teleporter, keycard, vehicle, job, team or area unlocks |
| social and cosmetic | pass | VIP, radio, boombox, sound pack. cosmetics are the safest no-pay-to-win sale |
| power skip | pass at the anchor price | skip to endgame, ~2,499 (observed) |
| currency packs | developer product | 5 to 7 sizes with a real bulk discount |
| consumables | developer product | revives, rerolls, spins, eggs, timer skips, timed boosts, event currency |
| one-time offers | developer product | starter pack, limited bundle, instant unlock, season premium track |
| server spectacle | developer product | nuke, spawn a boss, server event, mega server |
| tips | developer product | grants a thank-you only |

- automation calls the same gated server function as the button: a pass skips the press, never the checks (`roblox-gameplay` currency-loop.md).
- anything granted once and kept forever (starter pack, item bundle) is a developer product, never a pass. a pass is read from Roblox when access matters; Pass Free Trials and refunds both make a "pass that grants items" hand out permanent loot ([purchases.md](purchases.md)).
- recurring perks (daily payout, monthly currency) fit a subscription better than a one-time pass.
- Pass Free Trials (Creator Hub, Monetization, Shop, Free Trials) suit passes whose effect is felt inside one session: a multiplier, auto sell, extra speed. a pass whose value is a slow payout or a rare roll shows nothing in a trial.

## names

- lead with the benefit. store tiles truncate names at about 16 to 18 chars, so the key word goes first: "x2 Cash", "Auto Sell", "+100 Slots".
- never spend width on "Gamepass", "Pass" or "Product".
- the icon shows the effect (the item, the multiplier number), not the game logo.

## prices

- rungs: 25, 49, 99, 199, 399, 799, then 1,499 and 2,499 (weak, matches observed). entry 15 to 49, core 99 to 499, anchor ~2,499 (observed). 41% of observed prices end in 9.
- Roblox keeps 30%: a 99 item nets ~69 Robux. DevEx pays $0.0038 per Robux (since Sep 2025, strong), and $0.0054 on eligible purchases by age-verified U.S. players 18 and over (strong).
- weak: keep at least one item under 100; conversion drops at 400 to 600; show the anchor first so the core rungs read cheap.
- prices get tuned after launch. every price shown comes from `GetProductInfoAsync`, never hard-coded ([purchases.md](purchases.md)). hard-coded prices break Managed Pricing, Roblox Plus discounts and regional pricing at once.
- Managed Pricing (strong): one opt-in that covers price optimization and regional pricing. new games and new items are enrolled by default, item by item opt-out. Roblox runs price tests of ~3 weeks, at least every 90 days, and adopts a price only if total revenue rises. the opt-in flow blocks on hard-coded prices: every price is read from Roblox first.
- regional pricing (strong): +4 to 10% spend, +1 to 6% players and playtime, +43 to 52% pass purchases in discounted regions. nothing to build beyond reading prices.
- Roblox Plus (Apr 30 2026, replaces Premium for new subscribers, strong): Roblox-funded 10% off in-game items, 20% from month 3. creators are paid the undiscounted price. Roblox-provided discounts (tested Sep 2026) also pay creators full price. your own sale on top is real and dated, or absent ([compliance.md](compliance.md)).
- Plus also pays the game (strong): 250 Robux a month for the first three months of each player who subscribes through `PromptRobloxSubscriptionPurchase` in the game (held 60 days), and 10% when a Plus subscriber sends Robux through `PromptRobuxTransferAsync`. offer the prompt at a moment the discount is visible: next to a price.

## ladders

- a tier ladder is separate developer products bought in order, cheap per step. observed money ladder: x2 = 4, x4 = 12, x5 = 17, x6 = 22 ... x10 = 42 (+5 per tier, ~220 for the whole ladder, climbed in 2 to 4 minutes). observed luck ladder: x2 = 7, x4 = 20, x6 = 27, x8 = 34, x10 = 49.
- only the next tier is offered. the server refuses a tier whose previous tier is not owned, and the owned tier is saved from the receipt.
- the first rung is priced as an "offer" (under 10). it turns non-payers into payers; the later rungs and the bulk items behind them earn.

## currency packs and bulk

- the bulk discount is real and steep: the top pack gives ~15x the amount for ~5.3x the price, ~2.8x better per Robux (observed). a gentle ladder (20, 25, 28 per Robux) that tops out low leaves money on the table. top packs sit at 1,599 to 4,499 (observed).
- each pack says what it buys now in the game's terms (an hour of income, the next unlock), sized from the current earn rate (`roblox-gameplay` currency-loop.md).
- the same pack bought 13 times in a row means a bigger tier or a quantity picker is missing.

## consumables

- every single-use consumable (egg, reroll, revive, spin) gets x1, x5 and x10 buttons, or a quantity picker. 19 eggs in 9 minutes, 10 rerolls in a minute or 12 revives in a session are one buyer clicking past a missing button (observed).
- bulk random packs (5x for 235, 100x for 399 and 699; single 129, reroll 35, reveal 9, observed) are where cheap-ladder games make their real money. every paid random rule applies ([compliance.md](compliance.md)).
- revives: 5, 20, 36 per use, or an extra-lives pass at 249 (observed).
- skips: small timer skips at 9 to 19; quantity skips priced flat per unit with a skip-all anchor (~1,699) (observed).
- timed boosts: longer durations must be clearly cheaper per minute. +5 min at 135 vs +15 min at 360 is only ~11% cheaper and reads as no deal (observed). time is stored as an end time ([purchases.md](purchases.md)).
- server spectacle (nuke 99, spawn NPC 12, server event 49, mega server 117, observed) is bought again and again because the whole server sees it. name the buyer in the announcement.

## starter pack

- one-time developer product, 14 to 199 (observed), offered first in the store and once in context. Roblox cites +2 to 10% revenue (industry benchmark).
- a real discount against the parts bought alone. the window can run minutes to days; it is set in config and never restarts.
- never on the first load screen. offer it after the first loop lands, when the player knows what the contents are for.
- it needs spend depth behind it: a starter pack with nothing to buy next converts once and stops.
- it hides itself once claimed, live, the moment the receipt lands.

## limited bundles and daily offers

- a recurring limited bundle is the return driver for payers: new contents each period, observed bought 9 times by one payer over months at prices rising 399 to 799. one-off passes do not bring payers back.
- a top currency pack is often bought within minutes of a bundle (observed), so the currency tab is one tap from the bundle.
- a daily rotating premium item: the offer is a seeded pick from (UserId, UTC day), fully shown before buying, one purchase then sold out until tomorrow. the buyer sees exactly what they get, so it is not a paid random item, and it gives a daily reason to open the shop ([live-ops.md](live-ops.md)).
- in-world buy buttons (~99 each) placed along the walking path are bought one at a time as the player reaches them (observed). put offers where the player already goes.

## subscriptions

- price in Robux (49+) or local currency ($2.99, 4.99, 7.99, 9.99, 14.99). payout 70%; local currency pays 70% in month 1, then 100% (strong).
- best for: monthly currency, a designed monthly item pack, VIP perks, the season pass premium track.
- same benefits on every platform. no extra tasks after payment (battle passes exempt). no mutually exclusive tiers. at most 50 per game. price rules and checks are in [purchases.md](purchases.md).

## season pass

- market: premium track 249 to 1,199 Robux, 15 to 60 levels, skip-all 999 to 2,399 (observed, weak).
- the premium track is a developer product keyed by season id, or unlocked by a subscription. not a pass: seasons end, passes do not.
- buying mid-season grants premium rewards for every tier already done.
- design rules (tiers, missions, timing) are in [live-ops.md](live-ops.md).

## VIP

- VIP pass: tag, area access, and a daily payout per UTC day played ([live-ops.md](live-ops.md)). the payout checks `.Owned`, so a trial never pays and a refund stops it on its own.
- if the payout is the main value, sell it as a subscription instead.

## the store

- Robux items are a tab of the normal shop, not a separate screen. owned state flips live when a purchase lands. claimed one-time products hide themselves. a pass id of 0 in config shows "soon".
- personalize order with `RankProductsAsync` / `RecommendTopProductsAsync` ([purchases.md](purchases.md)).
- Roblox Shop (Jul 2026, strong): personalized Top Picks need developer products set to Listed (passes always are) and a working ProcessReceipt. the global Shop button is off by default; turn it on. personalized Shop: +5% spend per user.
- items are discoverable and buyable outside the game (Oct 2026): the home page, search, the page after a Robux purchase. every product must grant correctly when bought from outside, which the receipt contract already covers. Roblox keeps checking, and delists a product whose receipts fail until it is fixed ([purchases.md](purchases.md)).
- give every developer product its own icon: outside the game a product with none shows a default image.
- cross-game pass and product sales ended May 30 2026.

## where to offer

- at the moment of need: out of slots -> capacity, died -> revive, short of the next unlock -> the pack that covers it.
- intermission offers, a pre-run shop, items displayed as 3D models in the lobby.
- one offer at a time. never stack modals. complementary prompts (after a purchase, "also add...") sparingly.
- payer and tenure buckets from `GetPlayerSegmentsAsync` pick which offer a player sees ([live-ops.md](live-ops.md)).

## rewarded video

- Roblox rewarded video ads only. shown at natural pauses or friction points (after a loss, at a chest, x2 on offline earnings), with the reward visible before opting in, and consumable rewards.
- targets (strong): opt-in 10 to 20%+, 2 to 4+ views per viewer, 0.5+ impressions per DAU, up to ~3% of earnings early on.
- creator must be 13+, ID verified with 2-step verification on, with 2k+ monthly unique visitors. no ads for under 13 or where `AreAdsAllowed` is false ([compliance.md](compliance.md)).
- ask for an ad (`AdService:GetAdAvailabilityNowAsync`) only at the moment the offer is shown, so filled requests turn into impressions. roll a new placement out through an experiment first ([live-ops.md](live-ops.md)).

## purchase behaviour (observed)

| spend share | category |
|---|---|
| ~57% | premium currency packs |
| ~14% | bundles and starter packs |
| ~13% | gear, vehicles, access |
| ~8% | paid random |
| ~3% | skips |
| ~2% | timed boosts |
| ~1.5% | multipliers |
| <1% | automation |
| <0.5% | revives (but many purchases) |

- the usual order: a cheap entry item (4 to 29), then automation and multipliers (60 to 199), then luck and ladder tiers, then a large bulk random or currency pack (399 to 4,499) 5 to 25 minutes later. every rung of that path must exist.
- cheap automation, multipliers and revives convert non-payers. currency packs and big bundles earn.
- live bundles bring payers back over months. one-off passes do not.

## done

done = a catalogue table (product, kind, price, loop step it attaches to, where it is offered) in the game notes, and each line below checked against it:
- the catalogue covers entry (under 50), core (99 to 499), anchor (~2,499), at least one repeatable product, a bulk currency ladder and x5/x10 on every consumable.
- every product names the loop step it attaches to and the moment it is offered. the whole loop is playable with none of them.
- every one-time grant is a developer product. every pass is a live effect read from Roblox where it applies.
- no price in code or ui text: a search for the catalogue's prices in the source finds none, and every shown price comes from `GetProductInfoAsync`.
- every description states its effect as a number.
- starter pack, bundles and sales have real windows from config, real discounts and no restarting timers.
- every developer product is Listed, has an icon and a handler, and one was bought from the store page and granted on join.
- paid random items, luck and odds pass [compliance.md](compliance.md).
