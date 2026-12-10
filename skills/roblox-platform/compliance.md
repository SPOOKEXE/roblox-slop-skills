# compliance in depth

read before adding paid random items, odds displays, sales and countdowns, bots, engagement rewards, trading, ads, notifications, subscriptions, user-made content, chat, admin tools, signs or any player text other players can see, or answering a data deletion request.
these rules change a few times a year. before shipping a feature on one, re-read its page (`https://create.roblox.com/docs/reference/engine/classes/PolicyService.md`, and the search at `/docs/api/search?q=`).
code: [artifacts/policy-gate.luau](artifacts/policy-gate.luau).

## PolicyService

`PolicyService:GetPolicyInfoForPlayerAsync(player)` answers per player, by region, age group and platform. call it on the server, in pcall, once per session (cache it), and treat a failure as "not allowed".

| field | gate it on |
|---|---|
| `ArePaidRandomItemsRestricted` | true blocks paid random items (see "paid random items" below) |
| `IsPaidItemTradingAllowed` | false: no trading of items bought with Robux or Robux-bought currency |
| `AreAdsAllowed` | immersive ads and rewarded video ads |
| `IsEligibleToPurchaseSubscription` | showing subscription prompts |
| `IsEligibleToPurchaseCommerceProduct` | real-world commerce products |
| `IsContentSharingAllowed` | user-made text, images, video or audio others can see, and sharing content |
| `IsEndlessContentLoadAllowed` | infinite scroll feeds |
| `IsEndlessContentAutoplayAllowed` | media that plays endlessly without input |
| `IsPhotoToAvatarAllowed` | photo-to-avatar prompts |
| `IsSubjectToChinaPolicies` | experiences offered in China |

- `AllowedExternalLinkReferences` is a legacy field that is always empty. do not gate links on it. off-platform links go in the experience's Social Links on the Creator Dashboard, not in in-experience text.
- the gate runs inside the server function that does the thing (roll, trade, prompt), and the client gets a snapshot only to hide ui. the ui flag is cosmetic: a hidden button with an ungated server path is not a gate.
- list every product and system with a random outcome bought directly or indirectly with Robux (shop rolls, paid spins, wheels, multi-packs, chests, fusion) and check each on the server at prompt time and grant time. gating only the main shop and trading misses the rest.
- copy says "not available", never why. no policy detail goes to other players, logs or analytics beyond a boolean.
- hidden features emit no analytics events, or dashboards count people who never saw the feature.
- `CanViewBrandProjectAsync(player, brandProjectId)` is server only, for brand deals with a Roblox-issued project id.
- more than 100 concurrent policy calls in flight errors. warm the cache on join, not per click.
- a join-time call that failed is retried with backoff in the background. until it answers, every gate reads closed, and a remote that arrives before the answer is refused, not queued.
- test both answers: Studio's Player Emulator (Test menu) sets region and policy, so each gate is seen open and closed.

## paid random items

- a paid random item is any random outcome paid for with Robux or with currency bought with Robux: eggs, chests, crates, wheels, spins, random-duration items, enhancement (chance to upgrade), combination (fuse for a better roll), and probability modifiers (luck, pity, rate-up).
- randomness earned free (a found key opens a chest, a quest reward roll) is exempt. once the same currency can be bought with Robux, it is paid.
- before the spend, list every final outcome with numerical odds that sum to 100%.
- the odds pop-up opens from a control labelled with a word ("Odds", "Info", "Details"), never a lone (i) icon.
- outcomes that can only be won once update the shown odds for this player once won.
- a luck item states its numerical effect ("+25% chance of Rare and above") and, while active, the shown odds update to the boosted numbers.
- when `ArePaidRandomItemsRestricted` is true, the paid roll is blocked on the server and the player gets one of:
  - a free earnable path to the same item
  - a fixed outcome order, disclosed before purchase
  - direct sale of the item at its expected value
  - the item hidden
  - the purchase blocked with a "not available" message
  - the whole area or feature removed for that player
- `IsPaidItemTradingAllowed` false: items bought with Robux or Robux-bought currency cannot be traded, gifted through trade, or listed. the check runs in the server trade function.

honest odds:
- the odds panel is served by the server from the same function and table the roll uses, for this player's current modifiers (luck, pity, boosts). shown odds and rolled odds can then never drift.
- any luck, pity, new-player boost or rate-up that changes odds shows in the odds panel as numbers. no hidden luck, and no pity system switched off "for a test" while the panel still promises it.
- reveal reels and spin fillers (the items sliding past the result) are drawn from the real distribution. weighting fillers toward rares makes rares "just miss" more than their odds. never near-miss on paid rolls.
- a secret top rarity may show a silhouette instead of its look, but always prints its percentage.

## fair presentation

- discounts are real: compared against a price the item actually sold at. no permanent "sale", no short sales that exist only to pressure.
- no fake low stock. a stock count is a real count.
- countdowns show a real end time from config. no inaccurate timers, and no timer that restarts when it hits zero or on rejoin.
- wording toward minors is not pushy: "View Item", not "GET IT NOW" or "LAST CHANCE".
- promotions, offers and their art are suitable for all ages.
- keep your own purchase log from receipts (product, price paid, time), so a disputed purchase can be checked.
- pass ownership, including Pass Free Trials, is asked of Roblox where it matters and never saved ([purchases.md](purchases.md)). a trial that keeps its perk or hands out permanent loot misrepresents what was bought.

## bots and fake players

- never present bots as real people. bots carry a visible label ("bot", "cpu") in every list, leaderboard and match result.
- never give bots the names, avatars or headshots of real users, least of all the player's friends. "you vs people you know" built from fake data is deception.

## engagement rewards

- check Roblox's current rules on rewarding engagement (favourites, likes, follows, group joins, reviews) before shipping one. they change.
- anything granted for engagement is checked and recorded on the server, once per player. never trust a client-only check for anything that grants.

## chat

- every player-to-player message (chat window, bubbles, team chat, whispers, custom chat ui) goes through a `TextChannel` of TextChatService. a custom chat system built on remotes breaks the rules even if it filters.
- TextChannels filter, respect privacy and parental settings, and make messages reportable. `TextChannel:SendAsync` from the client is the send path.
- private channels created for two users call `TextChannel:SetDirectChatRequester(player)`. gate user-started private chat with `CanUsersDirectChatAsync`.
- `CanUserChatAsync(userId)` and `CanUsersChatAsync(a, b)` decide whether to show chat features at all. both users must be in the server.
- system text (round timers, admin announcements) uses `TextChannel:DisplaySystemMessage` on the client and is not player chat.
- chat commands are `TextChatCommand` instances. the command only requests; the server checks permissions before acting.
- `ShouldDeliverCallback` (server) decides who receives what, e.g. proximity or team chat. `OnIncomingMessage` (client) styles messages (prefix, color, tags) through TextChatMessageProperties; it never swaps in unfiltered text.
- never forward raw chat to webhooks, logs, analytics or saves. treat message text as hostile in rich text: escape `<` `>` `&` before inserting player text into RichText labels.

## other player text

- anything a player writes that another player can see (sign, pet name, guild name, bio, trade note) goes through `TextService:FilterStringAsync(text, fromUserId)` on the server after submit, never per keystroke.
- use `GetNonChatStringForBroadcastAsync()` for text everyone sees, `GetNonChatStringForUserAsync(userId)` for text shown to one viewer.
- saved player text is stored raw and filtered again every time it is shown, because filters change. a failed filter call shows nothing, not the raw text.
- player-editable text visible to others is rate limited to at most one change per minute per player.
- text from outside roblox (web apis, generated names) is filtered before display too.

## subscriptions, ads and commerce

- subscription benefits match the description on every platform for the full paid term, with no extra tasks to unlock them and no prompts to pay elsewhere.
- commerce products only for `IsEligibleToPurchaseCommerceProduct`.

ads (rules from May 4 2026):
- register every ad integration in Ads Manager, and label ads as ads.
- no independent rewarded ads: rewarded video goes through Roblox's own ad product only. no third-party ad SDKs.
- rewarded ads are banned for players under 13. immersive and rewarded ads only where `AreAdsAllowed` is true.
- no food, cosmetics, pharma or finance ads shown to under 13.

## notifications

- experience notifications and opt-in prompts are 13+ only ([growth.md](growth.md) has the limits).
- banned content: disguised ads, false time pressure ("last chance!" when nothing ends), bait-and-switch (the notification promises what the join does not deliver).
- text is personalized and true: what is ready, what starts, for this player.

## data deletion and privacy

- right-to-be-forgotten: per-player keys carry the user id in a fixed pattern (`User_{UserId}`) and a deletion template names it, so Roblox removes them on request ([data.md](data.md)). user data anywhere else (shared records, memory stores, your backend) is removed within 30 days from the erasure webhook ([cloud.md](cloud.md)).
- do not store chat group ids, policy answers, or other per-session platform data after the player leaves.
- logs and webhooks carry user ids, not names or message text.
- log game actions (bought, rolled, traded, opened menu), never raw input: no key codes, click streams or mouse samples sent to the server. an activity tail is built from actions.
- age or region are never inferred and stored by your own code; ask PolicyService each session.

## admin tools

- covert spectate mirrors the target's ui and camera, and the server drops every write from the spectator while it is live, so watching cannot change the game.
- mark read-only admin endpoints explicitly (a `readOnly = true` flag in the command table). never infer it from the name: a command called `GetX` can still write.
- every admin write goes through the same functions and ids as normal play, and is logged with the admin's user id.
