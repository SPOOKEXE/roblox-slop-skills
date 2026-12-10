# growth in depth

read before setting retention or revenue targets, reading the dashboard, choosing what to build next, publishing to all ages, planning an update cadence or sending notifications.
use it to set a target and pick the next piece of work: find the game's weakest number against its genre benchmark, read "what moves which number", and build for that one.
what to sell is in [monetization.md](monetization.md). analytics, funnels and a/b tests are in [live-ops.md](live-ops.md). reasons to come back are designed in `roblox-gameplay` replayability.md. what to build next for a weak number: `roblox-new-content-explore`.

source strength: strong = Roblox docs and announcements, or the GameAnalytics 2025 Roblox benchmark. weak = blogs and benchmark sites without published method. dates matter: discovery and payout rules change every few months, so check the current docs before building on one.

## metrics

- D1, D7, D30 = share of new players who return on day 2, 8 and 31 (D7 = returned on the 8th day).
- Roblox publishes no fixed targets. the dashboard shows similar-experience benchmarks (50th to 90th percentile) by genre; the docs example is D1 12.4% to 24.1% (strong). benchmarks do not feed the algorithm.
- session time is unreliable in multi-place games: each teleport can split a session.

GameAnalytics 2025 Roblox benchmark (strong). D1 median by average session length:

| session length | 0 to 3 min | 7 to 12 | 13 to 18 | 19 to 24 | 25+ |
|---|---|---|---|---|---|
| D1 median | 4.3% | 7.9% | 10.2% | 11.5% | 10.8% |

- ranges across session-length buckets: D1 p90 9% to 19%. D7 median 0.4% to 1.8% (p90 1.8% to 5.9%). D30 median 0.13% to 0.5% (p90 0.6% to 1.45%). ARPPU median $0.48 (0 to 3 min sessions) to $2.12 (25+).
- session length: median 6.6 min, p75 14.5, p90 26.4. daily playtime: median 16.8 min, p75 34.6, p90 64.9. median 2 sessions per day. 7 to 18 minute sessions are healthy.
- weak (an unsourced vendor guide): D1 20/30/40% good/great/excellent, D7 8/15/20%, D30 3/7/10%; 40 to 60% leaving within 2 minutes is normal, over 70% means a broken first session; pass conversion 3 to 5% average, 8 to 12% good. these sit far above the medians above: read them as top-game targets, not a baseline.
- platform (strong): 132M DAU Q1 2026, 138M DAU Q3 2026.

## what moves which number (Roblox docs, strong)

| metric | driven by |
|---|---|
| D1 | core loop, first session (fun in 5 minutes or less), performance |
| D7 | progression |
| D30 | small updates every 2 to 4 weeks, big ones every 2 to 3 months, social systems |

first session:
- teach controls and the core loop, fun in 5 minutes or less, show short, mid and long goals, end the tutorial on a designed moment of joy, low early XP thresholds.
- funnel every step ([live-ops.md](live-ops.md)). a/b test tutorial length and starting currency with Roblox Experiments, tune live with configs.
- before a wide launch, run a limited public test (a weekend or a week) to measure D1 and session length.
- weak: load under 10 s, the player acts within 10 s, first reward in 30 to 60 s, minimal HUD, other players visible, icon matches the gameplay.

## discovery: Recommended For You

the 28-day model (Jun 2026, strong):
- signals per window (day 1, days 2 to 7, days 8 to 28): playtime, play days, qualified sessions, intentional co-play days, spend days, Robux spent.
- first-session signals: play-through rate and first-play bounce rate.
- the top four: play-through rate, first-play bounce, play days per user, playtime per user. all are per-user averages.
- only users who arrived organically through Recommended For You count. players bought with ads do not feed it.
- co-play counts invites, sessions together and private servers.
- Aug 2026: long-term retention and monetization both drive impressions. low retention: fix core gameplay first. monetization stays fair and optional at natural moments ([monetization.md](monetization.md)).

what it means for the build:
- thumbnail, icon, tags and description show the real game. clickbait causes first-play bounces that sink the strongest signals. near-identical clones get reduced discoverability.
- the first minute decides play-through and bounce. no long load, no wall of text, something to do at once.
- play days beat one long session. give a daily reason to return (daily quests, rotating offer, limited bundle) ([live-ops.md](live-ops.md)).
- design for playing with friends: invite prompts, private servers, compact maps, parties, co-op, trading, guilds, daily, weekly and all-time leaderboards, veterans gifting newcomers. never split friends into solo instances.
- spend days count days with a purchase, so repeatable small offers count more than one big buy.

## Creator Rewards

replaced engagement payouts in Jul 2025 (strong). payouts are held 60 days.

| program | pays | condition |
|---|---|---|
| Daily Engagement | 5 Robux per Active Spender per day | spender has $9.99+ qualifying spend in 60 days, plays 10+ min, and the game is among the first three they launch that day |
| Audience Expansion | 35% of the first $100 a new or reactivated user spends in 60 days | user joined or rejoined Roblox through the game's Share Link (or its direct link or a search for its exact name, as their first session that day), played 10+ min that day, and the game averages 100+ DAU for the next 60 days |

- be an early-in-the-day habit: the daily reset, claimable rewards and daily quests are worth the most in the first minutes of a player's day.
- make share links worth using: the link lands the friend in the sharer's server or at the thing being shown, and inviting is one tap from the moments players want to show off.

## publishing

- from May 19 2026, publishing an all-ages game needs ID verification, 2-step verification, and Roblox Plus or a refundable 1,000 Robux fee per game (strong).
- new all-ages games are first trialled with age-checked 16+ users. the first audience is older than the target one.
- list every event in Experience Events (up to 10 listed).

## notifications

- opt-in: `ExperienceNotificationService:PromptOptIn` only for 13+, fixed Roblox text, at most once per 30 days per user. call `CanPromptOptInAsync` first. ask right after a moment that shows what notifications are for, never at join.
- sending: at most 1 notification per user per day per experience, and the send result says when a user is over it. strings 99 chars, launchData 200 bytes. the game needs 100+ visits. with one a day, pick the most valuable thing ready for this player, never a broadcast.
- each one is personalized and actionable: "your crops are ready", "the event you joined starts in 1 hour". launchData routes the join to that thing and is validated as untrusted (`roblox-engine`).
- banned content: disguised ads, false time pressure, bait-and-switch ([compliance.md](compliance.md)).
- notifications and rewarded ads never reach under 13. plan returns that work without them.

## update cadence (strong unless marked)

- minor updates every 1 to 2 weeks, or every 2 weeks to a month, each under 3 weeks of effort. major systems every 2 to 3 months. a 6 to 12 month roadmap.
- new systems ship on the major track. building a system inside a cadence release slips both.
- over-committing the cadence burns the team; a missed promised date costs more than a smaller update.
- weekly fixed-time drops spike concurrent players but go stale without depth behind them.
- read funnels and cohorts, not only the loudest players. hardcore fans are not the players who bounce.

## churn

- read retention per cohort (install week, a/b arm, platform) to find where players leave, then fix that step.
- weak: flag regulars who miss 3 days in a row, and greet their return with a welcome-back reward sized to the time away, granted once.
- a reactivated user brought back through a Share Link also counts for Audience Expansion.

## mistakes

- clickbait thumbnails or tags. bounces sink discovery.
- buying players with ads and expecting Recommended For You to follow. ad users do not count.
- comparing to weak benchmarks and calling a median game broken, or to medians and calling a weak game fine. use the dashboard's genre benchmark.
- events with no expected-value model inflate currency ([live-ops.md](live-ops.md)).
- hard-reset 30-day streaks, stale weekly events, solo instances that split friends, clones.
