# web, Open Cloud and OAuth in depth

read before calling the web from a game server, building tools or backends against Roblox, receiving Roblox webhooks (refunds, subscriptions, erasure requests), or adding OAuth.
Engine APIs (`game:GetService`) and Open Cloud (HTTPS with `x-api-key`) are separate systems with separate docs and ids. look each up in its own index.

## HttpService in a game

- server only, with Experience Settings > Security > Allow HTTP Requests on.
- `RequestAsync({ Url, Method, Headers, Body })` returns `{ Success, StatusCode, StatusMessage, Headers, Body }`. it only throws on transport errors, so check `Success` and `StatusCode` too.
- `JSONDecode` throws on bad input: pcall it, then check the shape (types, required fields, sizes) before anything touches game state.
- limits: 500 requests per minute per server for third-party urls. Open Cloud calls from HttpService have their own 2,500 per minute per server, plus each endpoint's own limit per key owner. past it, request calls stall for about 30 s or fail.
- budget the 500 per server: batch events into one request on a timer (every 10 to 30 s) and keep a bounded queue that drops the oldest. one request per player action runs out in a busy server.
- HTTPS only. ports below 1024 except 80 and 443, and port 1194, are blocked.
- requests to Roblox domains: only supported Open Cloud endpoints, only `x-api-key` and `content-type` headers, the key must be a `Secret`, and `..` is not allowed in path parameters.
- every call has a give-up path that leaves the game playable: a dead analytics endpoint never stalls a round.
- retries use exponential backoff and honor a `retry-after` header when present. a retry of a POST that grants or charges carries an idempotency key the server dedupes.
- send ids out, never a player's chat or raw text. what comes back is untrusted text: filter it before showing it to players.

## secrets

- Creator Dashboard > Secrets: up to 500 per experience, 1,024 chars each, each bound to a domain pattern. prefer the exact host over `*.example.com`, never `*`.
- `HttpService:GetSecret(name)` returns a `Secret`. it prints as `Secret(name)`, cannot be read as a string, and only goes into urls (`AddPrefix`, `AddSuffix`) and headers, never bodies.
- live servers and collaborative testing read the dashboard secrets. local studio playtests read local secrets from Experience Settings > Security.
- the secrets store is the only home of a key. a key in a script, data store, attribute, ReplicatedStorage or git repo is leaked: rotate it.
- your own backend authenticates game servers with a pre-shared secret from the secrets store, so others cannot pose as your servers.

## Open Cloud from outside the game

- base `https://apis.roblox.com`, auth header `x-api-key`. v2 resources return paths you can request directly.
- API keys: minimum operations, restricted to the needed experiences, IP-restricted when used from fixed hosts (not when used from game servers), an expiration for short jobs. unused keys auto-expire after 60 days; a tool that runs monthly must refresh its key.
- rate limits: read `x-ratelimit-limit`, `x-ratelimit-remaining`, `x-ratelimit-reset`. on 429, wait at least the reset time. undocumented limits exist, so every client handles 429.
- pagination: pass `nextPageToken` back as `pageToken` with the exact same query. an empty token ends the list. changing a filter mid-list is a 400.
- long-running operations return an operation path. poll with backoff (1, 2, 4 s ...) until `done`.
- errors: 400 bad input (do not retry), 401/403 key or scope (do not retry), 404, 429 (back off), 5xx (retry with backoff).
- data store calls from Open Cloud spend the same experience budget as the game's servers ([data.md](data.md)). a bulk job runs behind its own rate limiter (a leaky bucket, well under the budget) and off-peak, or it throttles live saves.
- a tool that writes a player's key while they are online loses to their session's next save. queue the change for the owner's server instead (a mailbox entry or a profile message), or act only on offline players.

useful jobs:
- data stores: list, read, write, delete entries and versions for support tools; snapshot all stores before a risky deploy; bulk delete with the batch processor.
- memory stores: inspect or flush during incidents (`POST /cloud/v2/universes/{id}/memory-store:flush`, scope LIVE or TEST).
- messaging: publish to a topic live servers subscribe to (admin broadcasts, remote kill switch).
- universes: restart servers, update experience settings.
- user restrictions: bans that apply across places, from a moderation tool.
- secrets and configs: manage them from CI.

## webhooks from Roblox

- triggers: subscription purchased, renewed, resubscribed, cancelled, refunded; transaction refunded (developer products, passes, private servers, paid access); commerce order paid and refunded; right to erasure request; experiment early harm.
- transaction refunded carries the buyer's user id, product type and id, the original price, the place, the receipt id and the time. Roblox revokes a refunded pass itself; a developer product's grant is reversed by the game ([purchases.md](purchases.md), "refunds").
- the endpoint accepts HTTPS POST and answers 2xx within 5 seconds. do the work after answering (queue it).
- a failed delivery is retried 5 times, then dropped for good. alert on endpoint errors, and keep a manual path to apply a refund the webhook missed.
- set a secret and verify the `roblox-signature` header (`t=<timestamp>,v1=<signature>`): base64 HMAC-SHA256 of `"<t>.<raw body>"` keyed with the secret, compared in constant time. reject old timestamps to stop replays.
- duplicates happen. dedupe by `NotificationId`, and commerce events by order id.
- right to erasure: per-player keys are removed by Roblox when deletion templates are set ([data.md](data.md), "right to be forgotten"). the webhook covers the rest: user data inside shared records, memory stores and your own backend. delete it, then record that it was done. group-owned experiences deliver these only to the group owner.

## OAuth 2.0 (acting for a user)

- use OAuth when the app acts for a Roblox user (their creations, their identity). use API keys when your own automation acts for you or your group.
- authorization code flow with PKCE for every client; it is required for public clients (browser, mobile, desktop). confidential clients keep the client secret on a server only.
- per attempt: fresh random `state`, `code_verifier` and `code_challenge` (S256); `nonce` when you use the ID token. check `state` before using the code and handle the `error` query parameter.
- register exact redirect URIs and request the minimum scopes (`openid profile` for sign-in only).
- token exchange posts `application/x-www-form-urlencoded`.
- lifetimes: authorization code 1 minute, single use. access token 15 minutes. refresh token 90 days and single use: each refresh returns a new one, so replace the stored token atomically (a crash between use and store logs the user out).
- token introspection reports `valid` by lifetime and can say true after the user revoked access. call the real resource and handle 401.
- revoke the refresh token when the user disconnects your app. store tokens encrypted, server side only.
