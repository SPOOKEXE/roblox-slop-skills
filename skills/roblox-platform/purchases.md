# purchases and badges in depth

read before selling anything, granting anything bought, handling a refund, showing a price, or awarding badges. what to sell and at what price is in [monetization.md](monetization.md).
code: [artifacts/process-receipt.server.luau](artifacts/process-receipt.server.luau), [artifacts/player-data.luau](artifacts/player-data.luau), [artifacts/policy-gate.luau](artifacts/policy-gate.luau).

## what to sell with what

| item | api | ownership lives in |
|---|---|---|
| repeatable (currency, potions, revives) | developer product, ProcessReceipt | your save, via receipt ids |
| one-time grant (starter pack, bundle, ladder tier, season premium) | developer product, ProcessReceipt | the account section of your save, via receipt ids |
| permanent live perk (x2, auto sell, +slots, VIP) | game pass, UserOwnsGamePassAsync for access, GetPassOwnershipAsync `.Owned` for permanent grants | roblox, asked when access matters. never saved, never cached for the session |
| recurring perk | subscription, GetUserSubscriptionStatusAsync | roblox, can lapse any month |
| player to player Robux | PromptRobuxTransferAsync + BindReceiptHandler | roblox receipts on both sides |
| real-world goods | commerce products (CommerceService) | roblox, policy gated |

- a pass is a live effect while owned. anything granted once and kept forever is a developer product: a pass that hands out items gives them permanently to free-trial users and to refunded buyers.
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
- only while the buyer is on the server. the answer is still recorded if they leave before it returns.

a purchase resolves only when the callback returns `PurchaseGranted` and the backend records it. the recording can fail after a granted return, and then the same receipt is delivered again: the recorded PurchaseId is what turns that into a no-op. `NotProcessedYet` retries on the next purchase or join, never on a timer. unresolved receipts are not refunded or removed. if ProcessReceipt is never set, receipts are auto-acknowledged and the buyer gets nothing.

`MarketplaceService:BindReceiptHandler(Enum.ReceiptType.DeveloperProduct, handler, productIds?)` is the newer path to the same contract: handlers bound per product id list, or one catch-all, returning `Enum.ReceiptDecision.Processed` or `NotProcessedYet`. a bound handler wins over ProcessReceipt, and unmatched receipts fall through to it. pick one path per project; binding the same product twice errors. the flow below is the same for both.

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
- each grant appends to the purchase log in the account section: receipt id, product id, Robux spent, time, and what was granted. refunds, support tickets and restores all read it.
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

- Pass Free Trials (live since Dec 2 2026, creator opt-in per pass): a player gets a pass's full benefits for one game session, one trial per pass per player. owners are never offered a trial.
- two checks, two jobs:
  - access to a live perk (x2, doors, auto sell, tools): `UserOwnsGamePassAsync`, or `GetPassOwnershipAsync(player, passId).Active`. both are true during a trial.
  - anything permanent (items, currency, saved data, VIP payout, a one-time claim): `GetPassOwnershipAsync(player, passId).Owned`. false during a trial. `StartTime` and `EndTime` are present while a trial runs.
- a trial lasts one game session (one hour in a Studio playtest, and it survives a rejoin within an hour after a system error). it ends with no event; the checks just turn false. so re-check ownership where the perk applies (on join, on spawn, when the perk is used), never hold a session-long `hasPass` flag. Roblox caches the answer internally, so repeated calls are cheap. a hot path that cannot yield reads a server flag refreshed on a short interval and on purchase.
- every check in pcall. on failure, deny access and try again at the next check; never cache a failure.
- never save pass ownership (no "has pass" field, no ownership list, no copy in a second store). a saved copy lets trial users and refunded buyers keep the perk forever.
- `PromptGamePassPurchaseFinished` also fires with `wasPurchased = true` when a trial starts. turn the live perk on from it, but grant nothing permanent until `.Owned` confirms a purchase.
- currency earned under a perk while it was active is kept; the perk itself is not. that is the point of a trial.
- the client can call `GetPassOwnershipAsync` for the local player only, for ui; the server decides.
- gifting a pass: a player in a trial looks like an owner to `UserOwnsGamePassAsync`. the "already has it" check on the recipient reads `.Owned`, so a trial user can still be gifted the pass.
- an item a player may trade is sold as a developer product. a pass perk saved as a tradable item outlives the trial or refund that ended the pass. Roblox marks trial gifting and trading behaviour as still being confirmed: re-read the [passes page](https://create.roblox.com/docs/production/monetization/passes.md) before shipping either.
- cross-experience game pass sales stopped on May 30, 2026. games that sold passes for another experience move to Robux transfers.

## subscriptions

- ids look like `EXP-1234567890`. check `GetUserSubscriptionStatusAsync(player, id).IsSubscribed` at join and on `Players.UserSubscriptionStatusChanged`.
- grant while subscribed, revoke when not. anything persisted because of a subscription (monthly currency drip) is keyed by period so a resubscribe does not grant twice.
- same benefits on every platform, for the full paid term. no extra tasks to unlock paid benefits. no pointing players to buy elsewhere.
- check `IsEligibleToPurchaseSubscription` from PolicyService before showing the purchase prompt.
- prices in Robux can change once every 60 days, with 30 days notice for an increase; local currency prices never. at most 50 subscriptions per experience.

## Robux transfers

- `PromptRobuxTransferAsync(sender, receiverUserId, amount)` from a server script starts it. two receipts come back through `MarketplaceService:BindReceiptHandler(Enum.ReceiptType.RobuxTransferSender | RobuxTransferReceiver, handler)`.
- handlers return `Enum.ReceiptDecision.Processed` or `NotProcessedYet`. the receipt is delivered to whichever server the user is on when it settles, or on their next join.
- a transfer gated on parental consent can settle much later. grants keyed by `TransferRequestId`, deduped the same way as PurchaseId.
- one handler per transfer receipt type, no product filter. registering twice errors.

## prices and the store ui

- prices come from `GetProductInfoAsync(id, Enum.InfoType.Product | GamePass)` called on the client, so price tests, Managed Pricing, regional prices and Roblox Plus discounts show the right number. never hardcode a price in ui, config or code.
- the server never trusts a price from the client and never needs one: receipts carry what was paid.
- spend is logged from receipts only (`receipt.CurrencySpent` into the economy log and analytics), never from a price table. a hard-coded price drifts from what was charged the first time a price test runs.
- `RankProductsAsync` (up to 50 ids, 10 calls per minute) and `RecommendTopProductsAsync` (5 calls per minute) personalize store order. call once at join, in a spawned thread, and handle an empty list.
- products, passes and subscriptions are all buyable from the experience page store tab and the Roblox Shop without being in the game. receipt handling covers that by design.
- a developer product is sold outside the game only when set to Listed (passes always are). Roblox keeps checking each Listed product's receipt handling and pulls a failing one from outside surfaces, with a report under Creator Hub > Monetization > Shop ([monetization.md](monetization.md)).
- one purchase prompt at a time per player. the buy button locks until the prompt's finished event, which closes ui and never grants.

## the account section of the record

- receipt ids, one-time claims (starter pack, bundle ids, ladder tiers, season premium, redeemed codes) and the purchase log live in one account section of the record.
- progression resets (rebirth, prestige, wipe, season reset) replace the progression section and never touch the account section. a reset that copies a hand-kept list of account fields forward re-grants a paid item the first time someone adds a field and forgets the list.
- the account section is never sent to the client whole; the client gets a derived "owned and claimed" snapshot.

## refunds

- a refunded pass or avatar item is revoked by Roblox: the next ownership check is false, and nothing saved says otherwise.
- a refunded developer product stays granted until the game takes it back. the "Transaction Refunded" webhook ([cloud.md](cloud.md)) carries the buyer, product id, receipt id and original price, and covers products, passes, private servers and paid access (subscriptions have their own trigger).
- the backend that receives it queues a reversal keyed by the receipt id: an Open Cloud append to the buyer's mailbox key, or an Open Cloud message that a live server turns into a `store:MessageAsync`. the player's own server applies it inside their session, from the purchase log entry for that receipt, and records the id so a repeated webhook reverses once.
- decide the spent case up front and write it in the product config: take what is left, or carry the shortfall as a debt the wallet owner repays from future earnings. a balance never goes negative silently.
- anything extra the game granted on top of a pass (a one-time bonus item) is reversed the same way.

## paid random items and trading

- paid random items: anything random bought with Robux or with currency bought with Robux. eggs, crates, wheels, random-duration potions, chance upgrades, fusing for a better roll, and odds modifiers (luck boosts, pity, rate-up) all count.
- before the spend, show every final outcome's odds as percentages that sum to exactly 100%, in a pop-up opened by a labelled word, not a lone (i). updated per user when outcomes can only be won once. luck items state their numerical effect and update the shown odds while active. shown odds must equal rolled odds: see "honest odds" in [compliance.md](compliance.md).
- every product with a random outcome is gated, not only the main shop: paid spins, wheels, multi-packs, chests, random-duration items. the server checks policy when the prompt is requested and again in the grant handler.
- when `ArePaidRandomItemsRestricted` is true, the paid roll is blocked on the server and the player gets one of the allowed treatments (earnable path, disclosed fixed order, direct sale at expected value, hide, block, remove the area): see [compliance.md](compliance.md).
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
| receipt delivered again after PurchaseGranted was returned | no second grant, PurchaseGranted again |
| receipt while record is loading | waits, then grants once |
| save fails after grant | NotProcessedYet, retry grants nothing new, then PurchaseGranted |
| buyer leaves mid-grant | grant saved on leave, receipt confirmed on next join |
| product id with no handler | stays unresolved, warning logged; the coverage test already failed in ci |
| receipt re-delivered on a new server after rejoin | granted from the product id or saved purchase record |
| retired product receipt | old grant or compensation, then PurchaseGranted |
| pack bought, then inventory fills before the receipt | what fits is granted, the rest is in the mailbox, PurchaseGranted |
| server shuts down during a paid server boost | remaining time saved as a credit or refunded |
| pass bought mid-session | perk on now and on every rejoin |
| pass free trial starts | live perk on; no permanent grant, `.Owned` is false |
| pass free trial ends mid-session, or pass refunded | perk off at the next check, with no event; nothing saved says otherwise |
| developer product refunded (webhook replayed twice) | the grant is reversed once from the purchase log; the spent case follows the product's rule |
| buy button clicked 10 times fast | one prompt, one receipt |
| rebirth or prestige reset | receipts, one-time claims and purchase log unchanged; no one-time product can be bought or granted twice |
| price changed on the dashboard or by a price test | ui shows the new price; spend log matches the receipt |
| subscription lapses | perk off on the next status change or join |
| policy blocks random items | prompt hidden and server rejects the buy |

Studio prompts are test purchases, so every row but the webhook runs in a playtest. the failure rows need fault hooks (a flag that fails the save, a kick mid-grant), removed after.
