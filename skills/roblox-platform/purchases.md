# purchases and badges in depth

read before selling anything, granting anything bought, or awarding badges.
code: [artifacts/process-receipt.server.luau](artifacts/process-receipt.server.luau), [artifacts/player-data.luau](artifacts/player-data.luau), [artifacts/policy-gate.luau](artifacts/policy-gate.luau).

## what to sell with what

| item | api | ownership lives in |
|---|---|---|
| repeatable (currency, potions, revives) | developer product, ProcessReceipt | your save, via receipt ids |
| permanent perk | game pass, UserOwnsGamePassAsync | roblox. never copy it into saves as truth |
| recurring perk | subscription, GetUserSubscriptionStatusAsync | roblox, can lapse any month |
| player to player Robux | PromptRobuxTransferAsync + BindReceiptHandler | roblox receipts on both sides |
| real-world goods | commerce products (CommerceService) | roblox, policy gated |

- sell time and convenience on a few systems (a timer skip, a boost, an extra slot). a paid skip on every system turns the game into a price list.
- never sell proof-of-play rewards: achievements, badges, titles that say "did this". a paid achievement skip makes the achievement mean nothing.
- server-wide boosts sold as time work well: everyone in the server benefits, so buying is social. tiers extend one end time instead of stacking strength, and the end time is replicated so every client counts down.
- gifting a paid item: the recipient picker lists only players whose policy allows that item (a paid random item for a recipient with `ArePaidRandomItemsRestricted` is hidden), and the server checks the recipient's policy again at grant.

## developer products: the receipt contract

roblox calls `MarketplaceService.ProcessReceipt` for every unresolved purchase:
- right after the purchase, when a purchase prompt succeeds, and whenever the buyer joins any server.
- possibly on two servers at once, if the buyer joins a second server before the first returns.
- in any order when several are pending.
- with no timeout: the callback may yield as long as the server lives.

a purchase resolves only when the callback returns `PurchaseGranted` and the backend records it. `NotProcessedYet` retries on the next purchase or join, never on a timer. unresolved receipts are not refunded or removed. if ProcessReceipt is never set, receipts are auto-acknowledged and the buyer gets nothing.

the safe flow:
1. look up the product handler. unknown product, or the service it needs is not ready: NotProcessedYet and a warning (a product added on the dashboard before the code shipped is granted after the next deploy). refusing is safe; pocketing the Robux is not.
2. find the buyer on this server. absent: NotProcessedYet.
3. wait (bounded) for their session-locked record. a store-page purchase can arrive while the record is still loading.
4. if the PurchaseId is already in the record, skip the grant.
5. otherwise record the PurchaseId and grant, in the same record, with no yield between.
6. force a save and wait until `LastSavedData` contains the PurchaseId. then PurchaseGranted. timeout: NotProcessedYet, the id stays recorded so the retry will not grant twice.

grant handlers validate everything first, then mutate. a handler that errors halfway leaves a half grant behind that the retry will add to.
keep the last 100 or so receipt ids per player. replays only happen for unresolved receipts, which are recent.
grants that are not saved data (heal now, spawn a vehicle) still record the receipt id, and must make sense if they apply late (the player respawned, the round ended): convert to a saved credit when the moment has passed.

## one handler registry

- one table: product id -> handler, built from the product config. each owning service registers its own handlers; ProcessReceipt only dispatches. never one long if-chain reaching into every service.
- a test asserts every configured product id has a handler, and every handler id is configured. a missing handler is a receipt stuck on NotProcessedYet forever.
- what a receipt buys comes from its product id, or from a purchase record saved before the prompt (chosen target, chosen variant). never from server memory such as `pendingIntents[userId .. productId]`: the receipt can arrive on another server, after a rejoin or after a crash, and finds nothing.
- retired products keep a handler: the old grant, or a compensation (currency of equal value). removing the handler leaves every unresolved receipt open forever.
- code: [artifacts/product-registry.luau](artifacts/product-registry.luau).

## grants that cannot fail halfway

- check that every part of a reward can land, then spend and grant in one block with no yield. never take the spend (a spin, a daily claim, a ticket, currency) first and grant after: if the grant fails, the spend is gone and the player got nothing.
- multi-packs and bundles check for space before the prompt opens. the receipt can still arrive after the space is gone (store-page purchase, offline gift), so anything that cannot land goes to a saved unclaimed mailbox in the same record, never to nothing. the receipt is then granted.
- paid time (a 30 minute boost, a server-wide boost) is stored as an end time: saved in the record, or for server-wide boosts replicated and refunded or carried as a saved credit if the server shuts down before it ends. time sold must not vanish on shutdown.
- code: [artifacts/reward-grant.luau](artifacts/reward-grant.luau).

## mistakes that cause double grants or lost purchases

- no PurchaseId recorded at all, and PurchaseGranted returned after only marking the record dirty. a crash before autosave loses the paid item, and a re-delivered receipt grants it twice.
- purchase intent kept in server memory. a re-delivered receipt finds no intent and returns NotProcessedYet forever.
- a pack that grants some parts, fails on the rest, and still returns PurchaseGranted.
- setting ProcessReceipt in two scripts. the second silently replaces the first.
- granting, returning PurchaseGranted, and saving later. a crash in between loses the purchase but roblox thinks it was delivered.
- trusting `PromptProductPurchaseFinished` (client or server) to grant. it only says the prompt closed.
- receipt ids saved in a different key or store than the grant. the two saves can diverge.
- raw DataStore player data without a session lock. two servers each see "not granted" and both grant.
- granting by `receipt.CurrencySpent` or a client-sent product id. the product id comes from the receipt only.

## game passes

- at join: `UserOwnsGamePassAsync(userId, passId)` on the server, in pcall with retry. cache in the session (attribute or server table). on failure, assume not owned and check again later; never cache a failure as permanent.
- in session: `PromptGamePassPurchaseFinished` on the server with `wasPurchased = true` grants the perk for this session.
- perks are applied from ownership on every join, never saved as "has pass" in the record (a refunded or deleted pass would keep its perk forever).
- cross-experience game pass sales stop on May 30, 2026. games that sold passes for another experience move to Robux transfers.

## subscriptions

- ids look like `EXP-1234567890`. check `GetUserSubscriptionStatusAsync(player, id).IsSubscribed` at join and on `Players.UserSubscriptionStatusChanged`.
- grant while subscribed, revoke when not. anything persisted because of a subscription (monthly currency drip) is keyed by period so a resubscribe does not grant twice.
- same benefits on every platform, for the full paid term. no extra tasks to unlock paid benefits. no pointing players to buy elsewhere.
- check `IsEligibleToPurchaseSubscription` from PolicyService before showing the purchase prompt.
- prices in Robux can change once every 60 days, local currency prices never. at most 50 subscriptions per experience.

## Robux transfers

- `PromptRobuxTransferAsync(sender, receiverUserId, amount)` from a server script starts it. two receipts come back through `MarketplaceService:BindReceiptHandler(Enum.ReceiptType.RobuxTransferSender | RobuxTransferReceiver, handler)`.
- handlers return `Enum.ReceiptDecision.Processed` or `NotProcessedYet`. the receipt is delivered to whichever server the user is on when it settles, or on their next join.
- a transfer gated on parental consent can settle much later. grants keyed by `TransferRequestId`, deduped the same way as PurchaseId.
- one handler per receipt type (or per product filter). registering twice errors.

## prices and the store ui

- prices come from `GetProductInfoAsync(id, Enum.InfoType.Product | GamePass)` called on the client, so price tests and regional prices show the right number. never hardcode a price in ui.
- the server never trusts a price from the client and never needs one: receipts carry what was paid.
- `RankProductsAsync` and `RecommendTopProductsAsync` personalize store order. both are rate limited: call once at join, in a spawned thread, and handle an empty list.
- products, passes and subscriptions are all buyable from the experience page store tab without being in the game. receipt handling covers that by design.

## paid random items and trading

- paid random items: anything random bought with Robux or with currency bought with Robux. eggs, crates, wheels, random-duration potions, chance upgrades, fusing for a better roll, and odds modifiers (luck boosts, pity, rate-up) all count.
- before the spend, show every final outcome's odds as percentages that sum to exactly 100%, updated per user when outcomes can only be won once. odds modifiers show the new odds numerically. shown odds must equal rolled odds: see "honest odds" in [compliance.md](compliance.md).
- every product with a random outcome is gated, not only the main shop: paid spins, wheels, multi-packs, chests, random-duration items. the server checks policy when the prompt is requested and again in the grant handler.
- when `ArePaidRandomItemsRestricted` is true, the paid roll is blocked on the server and the player gets one of the allowed treatments: a free earnable path to the same item, or a fixed outcome order disclosed before purchase.
- random rewards not bought with anything (a found key opens a chest) need no disclosure.
- trading of items bought with Robux or Robux-bought currency is blocked when `IsPaidItemTradingAllowed` is false.
- the gate runs inside the server purchase or trade function. hiding the button is only a convenience. see [compliance.md](compliance.md).

## badges

- `AwardBadgeAsync(userId, badgeId)` from a server script, only while the player is in the server, only for badges of this experience that are enabled.
- award after the in-game achievement is saved. a badge failure is logged and retried later, never rolls back the achievement.
- already owned counts as success. players can delete a badge and earn it again.
- join sync: `CheckUserBadgesAsync(userId, ids)` takes up to 10 ids, 10 + 5 per player calls per minute. one call per 10 badges, not one UserHasBadgeAsync each.
- `GetBadgeInfoAsync(id).IsEnabled` replaces the deprecated IsDisabled. `AwardBadgeAsync` replaces AwardBadge, `UserHasBadgeAsync` replaces UserHasBadge.
- badge ids live in one config with a comment naming the achievement. a boot audit checks each id with GetBadgeInfoAsync.
- remotes never award badges. a client can only trigger the server check that may lead to one.

## tests

| case | expected |
|---|---|
| same receipt delivered twice | one grant |
| receipt while record is loading | waits, then grants once |
| save fails after grant | NotProcessedYet, retry grants nothing new, then PurchaseGranted |
| buyer leaves mid-grant | grant saved on leave, receipt confirmed on next join |
| product id with no handler | stays unresolved, warning logged; the coverage test already failed in ci |
| receipt re-delivered on a new server after rejoin | granted from the product id or saved purchase record |
| retired product receipt | old grant or compensation, then PurchaseGranted |
| pack bought, then inventory fills before the receipt | what fits is granted, the rest is in the mailbox, PurchaseGranted |
| server shuts down during a paid server boost | remaining time saved as a credit or refunded |
| pass bought mid-session | perk on now and on every rejoin |
| subscription lapses | perk off on the next status change or join |
| policy blocks random items | prompt hidden and server rejects the buy |
