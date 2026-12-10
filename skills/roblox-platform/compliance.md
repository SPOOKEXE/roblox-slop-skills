# compliance in depth

read before adding paid random items, trading, ads, subscriptions, user-made content, chat, signs or any player text other players can see.
code: [artifacts/policy-gate.luau](artifacts/policy-gate.luau).

## PolicyService

`PolicyService:GetPolicyInfoForPlayerAsync(player)` answers per player, by region, age group and platform. call it on the server, in pcall, once per session (cache it), and treat a failure as "not allowed".

| field | gate it on |
|---|---|
| `ArePaidRandomItemsRestricted` | true blocks paid random items (see [purchases.md](purchases.md)) |
| `IsPaidItemTradingAllowed` | trading items bought with Robux or Robux-bought currency |
| `AreAdsAllowed` | immersive ads |
| `IsEligibleToPurchaseSubscription` | showing subscription prompts |
| `IsEligibleToPurchaseCommerceProduct` | real-world commerce products |
| `IsContentSharingAllowed` | user-made text, images, video or audio others can see, and sharing content |
| `IsEndlessContentLoadAllowed` | infinite scroll feeds |
| `IsEndlessContentAutoplayAllowed` | media that plays endlessly without input |
| `IsPhotoToAvatarAllowed` | photo-to-avatar prompts |
| `IsSubjectToChinaPolicies` | experiences offered in China |

- `AllowedExternalLinkReferences` is a legacy field that is always empty. do not gate links on it. off-platform links go in the experience's Social Links on the Creator Dashboard, not in in-experience text.
- the gate runs inside the server function that does the thing (roll, trade, prompt), and the client gets a snapshot only to hide ui.
- copy says "not available", never why. no policy detail goes to other players, logs or analytics beyond a boolean.
- hidden features emit no analytics events, or dashboards count people who never saw the feature.
- `CanViewBrandProjectAsync(player, brandProjectId)` is server only, for brand deals with a Roblox-issued project id.
- more than 100 concurrent policy calls in flight errors. warm the cache on join, not per click.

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
- immersive ads and rewarded video ads only for players with `AreAdsAllowed`.
- commerce products only for `IsEligibleToPurchaseCommerceProduct`.

## data deletion and privacy

- right-to-be-forgotten: user ids attached to data store keys (userIds argument or `profile:AddUserId`) let the deletion tooling find them. memory store data holding a user must be removed within 30 days of a request.
- do not store chat group ids, policy answers, or other per-session platform data after the player leaves.
- logs and webhooks carry user ids, not names or message text.
- age or region are never inferred and stored by your own code; ask PolicyService each session.
