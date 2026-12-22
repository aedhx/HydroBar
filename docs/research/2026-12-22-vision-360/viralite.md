# Self-growth for a free, serverless hydration tracker (researched 2026-12-22)

Tags: **[F]** fact from the linked source · **[V]** vendor or founder claim, not independently checked · **[I]** my inference.

## 0. Read first: three blockers

1. **The live Mac listing is paid.** The App Store lookup for the Mac app returns price 1.99, not free: https://itunes.apple.com/lookup?id=6822246305 [F]. Check this before any launch push.
2. **iCloud and health data.** Guideline 5.1.3(ii) says apps "may not store personal health information in iCloud": https://developer.apple.com/app-store/review/guidelines/ [F]. The app syncs intake through CloudKit. Whether water intake counts is a judgement call [I]. Sharing it with other people raises the stakes, so share a derived state ("day met"), never millilitres, weight or drink types [I].
3. **New Year 2027 is too late for featuring.** Apple asks for two weeks minimum and recommends up to three months: https://developer.apple.com/app-store/getting-featured/ [F]. World Water Day (22 March) is three months away, so nominate now [I].

## 1. Documented growth loops

| App | Mechanic | Measured result | Evidence quality |
|---|---|---|---|
| Duolingo | Friend Streak: up to 5 friends, invite must be accepted, both do one lesson a day | Users with ≥1 are 22% more likely to do the daily lesson: https://blog.duolingo.com/friend-streak/ | Company data, correlational [I]. Retention, not acquisition |
| Locket | A friend's photos appear in your home-screen widget | ~1.5M App Store downloads in the first two weeks of 2022: https://appfigures.com/resources/insights/20220114/5-new-year-new-widget-same-growth-strategy | Third-party estimate |
| Widgetsmith | Personalised widgets, spread by user TikToks | ~131M downloads in five years: https://www.david-smith.org/blog/2025/09/18/widgetsmith-at-five/ | Founder [V]; iOS 14 timing not repeatable [I] |
| Partiful | Each invite link reaches non-users, who RSVP without installing | ~500k MAU, +400% YoY: https://yespress.io/partiful | Secondary, weak |
| Flighty | Year-end "Passport" share card | Feature: https://9to5mac.com/2023/12/12/flighty-year-in-review-features/ · no growth figure found | Mechanic only |
| Spotify Wrapped | Personal annual recap | Downloads +~60% day on day (2023), +~90% (2022): https://sensortower.com/blog/spotify-wrapped-is-on-a-roll | Third party; a giant's scale |
| Strava | Kudos | Runners with more kudos run more often: https://www.voxweb.nl/en/what-kudos-can-do-for-your-motivation-and-sports-pleasure | Academic, correlational |
| one sec | Utility plus published research | 57% fewer target-app openings, n=280: https://pmc.ncbi.nlm.nih.gov/articles/PMC9974409 | Peer reviewed; not a growth figure |
| Tolan | Creator videos, with paid ads | $4M→$12M ARR in four months: https://sandbox.co/plays/tolan-s-tiktok-ugc-growth | Single secondary source |
| Finch | Pet; mostly paid ads plus creator UGC | https://www.systemaic.com/teardowns/finch-self-care | Third-party teardown; do not assume it grew for free |
| Waterllama (direct rival) | Collectible mascot, Apple editorial | App of the Day, 2022 Cultural Impact award (founder post): https://www.linkedin.com/posts/levets_ourwaterllamahas-become-the-first-ukrainian-activity-6938510799166480384-2jxu | Founder [V] |

Gentler Streak, Opal: no usable loop measurement found. I found **no** evidence that any hydration app grew through social features.

**[I]** The transferable loops are (a) something that only works with a second person (Friend Streak, Locket) and (b) an artefact worth posting (recap, widget). (a) acquires; share cards alone rarely do.

## 2. What works without your own server

### CloudKit CKShare (duo, family, office)
- [F] Up to **100 participants** per share, each needs an active iCloud account; a share can cover a whole record zone or a hierarchy: https://developer.apple.com/documentation/cloudkit/ckshare
- [F] Invitees get only the shared records; owner can remove them; private shares admit invited people only; writers can modify or delete anything in the share: https://developer.apple.com/documentation/cloudkit/shared-records
- [F] `CKSyncEngine` supports the shared database: one engine per database: https://developer.apple.com/documentation/cloudkit/cksyncengine-5sie5
- [I] Design: one zone per duo/group; each member writes only their own "today" record. Read-write permission means members could alter each other's records, so validate on read.
- [I] Participants see each other's iCloud identity: say so before inviting. An invitee without the app must first install it; test that path on a clean phone.

### Freshness: the real constraint
- [F] WidgetKit push needs **your own APNs server**, and is budgeted: https://developer.apple.com/documentation/widgetkit/updating-widgets-with-widgetkit-push-notifications
- [F] CKSyncEngine uses silent pushes: https://developer.apple.com/documentation/cloudkit/cksyncengine-5sie5
- [F] Background notifications are not guaranteed, are throttled (no more than two or three per hour advised), and are discarded if the app is force-quit: https://developer.apple.com/documentation/usernotifications/pushing-background-updates-to-your-app
- [I] A silent push can wake the app, which reloads the widget. So a friend widget is possible serverless but **not live**. Design for "sometime today" and show the age of the data. A silent push does not reach the widget itself.

### Other channels
| Feature | Verdict |
|---|---|
| iMessage stickers / app | No server; sticker packs or interactive messages: https://developer.apple.com/documentation/messages. Plush mascot stickers are cheap advertising [I]. No macOS platform listed (Catalyst only) |
| Universal Links / invite page | Needs a domain serving the association file; a static site suffices [I] |
| AirDrop / share sheet | Send the CKShare URL; no server [I]. A NameDrop-specific hook: not verified |
| SharePlay | End-to-end encrypted session over FaceTime infrastructure: https://developer.apple.com/documentation/groupactivities. Drinking water is not a synchronous activity: skip [I] |
| App Clip | Up to 100 MB only with digital invocations or the demo link; no App Intents, HealthKit or background activity: https://developer.apple.com/documentation/appclip/choosing-the-right-functionality-for-your-app-clip. Low value for a free app [I] |
| Live Activities | Mirror to the Mac menu bar and CarPlay since June 2025: https://developer.apple.com/documentation/updates/activitykit. Updating one from a friend's action needs push or an app wake [I] |

## 3. Platform features to adopt early

- **Siri AI and App Intents.** [F] December 2026 developer preview: `@AppIntent(.tool)` exposes *custom* actions to Siri AI, plus custom card snippets: https://developer.apple.com/documentation/updates/appintents. No health/hydration schema domain exists, so the tool route is the one: https://developer.apple.com/documentation/appintents/app-schema-domains. It is a preview; check whether it can ship.
- **EU limit.** [F] Siri AI is in beta and **unavailable in the EU on iPhone and Watch**, French supported elsewhere, available on EU Macs: https://www.apple.com/newsroom/2026/12/the-redesigned-apple-health-app-is-now-available/ and https://www.apple.com/newsroom/2026/06/due-to-dma-siri-ai-delayed-in-eu-for-ios-27-and-ipados-27/
- **Also from June 2026** (same updates page): `UndoableIntent` (matches the existing undo), `SyncableEntity`, and running system shortcuts from interactive widgets.
- **Foundation Models.** [F] iOS 27 adds image input and watchOS support; on-device use needs an Apple Intelligence device: https://developer.apple.com/documentation/updates/foundationmodels · https://developer.apple.com/documentation/foundationmodels. [I] "Photograph your glass to set its size" is serverless and demoable, but volume accuracy from a photo is unproven: prototype first.
- **Visual intelligence.** [F] For returning your app's content as search matches; now also macOS 27: https://developer.apple.com/documentation/visualintelligence. Weak fit [I].
- **Liquid Glass and widgets.** [F] Accented rendering for widgets, controls on Mac and Watch, relevance-based Watch widgets: https://developer.apple.com/documentation/updates/widgetkit. watchOS 27 adds Smart Stack suggestions: https://www.apple.com/newsroom/2026/09/major-updates-for-apples-software-platforms-are-now-available/
- **Health.** [F] Redesigned Health app (iOS 27.3, shipping now) has a Longevity tab drawing on third-party data (same newsroom URL as above). Whether it uses water was not stated. HealthKit's June 2026 additions are workout zones and menopause, nothing on hydration: https://developer.apple.com/documentation/updates/healthkit. Phone-side workout sessions exist since 2025 (same page).
- **AlarmKit** (iOS 26): prominent alarms: https://developer.apple.com/documentation/alarmkit. [I] Do not use it for drinking reminders; it contradicts the calm positioning.
- **Apple Watch** is the largest gap for a hydration app [I].

## 4. App Store featuring and merchandising

- [F] Nominate in App Store Connect (new app, update, launch). Minimum notice: two weeks on the marketing page, three weeks in Help: https://developer.apple.com/help/app-store-connect/manage-featuring-nominations/nominate-your-app-for-featuring
- [F] Editors weigh UX, UI design, innovation, uniqueness, accessibility, localisation, and product page including ratings; no fixed checklist: https://developer.apple.com/app-store/getting-featured/
- [I] Your pitch: felt identity, Mac + iPhone, no account/tracking/subscription, calm (no guilt), French localisation, accessibility, solo developer, one new OS 27 feature.
- **In-App Events.** [F] "Challenge" badge fits a fitness challenge; events show in search, product page and editorial, and download new users; daily tasks do not qualify; 10 published at most: https://developer.apple.com/app-store/in-app-events/. They appear on iOS/iPadOS. [I] Run time-boxed 7-day challenges.
- **Custom product pages.** [F] Up to 70, with keywords; Apple reports 1.6% → ~4.1% conversion on referrals: https://developer.apple.com/app-store/custom-product-pages/ (Apple's own average).
- **What featuring is worth.** [F] App of the Day median download rise 685% the following week (2017–18): https://www.macrumors.com/2018/04/20/new-app-store-download-boost/. Old data, likely optimistic today [I].

| When | Beat | Nominate by [I] |
|---|---|---|
| Jan 2027 | Resolutions | Missed for featuring; use social/press |
| 22 Mar | World Water Day https://www.un.org/en/observances/water-day | Now (end of December) |
| Jun–Aug | Heat: "summer 7 days" event | April |
| September | OS 28 features | June–July |
| December | Year recap | September |

## 5. Launch channels

- [F] HazeOver (paid Mac app, 2015): a Product Hunt front-page slot gave +5575% revenue, then it faded: https://hazeover.com/story.html (founder).
- [F] A recent solo Mac launch: 132 upvotes, #16, **20 downloads** counted at review; an r/macapps post got ~6K views, "not many downloads"; press outreach got nothing: https://chippstudio.substack.com/p/1-launch-producthunt-first-update (founder).
- Hacker News: no Mac-app postmortem with download numbers found. Show HN threads exist (e.g. https://news.ycombinator.com/item?id=23991111).
- TikTok/Reels: reported view→install rates span 0.01%–1.5%, from founder anecdotes: https://www.wade.so/blog/tiktok-to-app-store-conversion-rate (vendor).
- AlternativeTo: no measured result found. Listing is cheap; expect little [I].
- [I] Plan launches as spikes that seed ratings and the duo loop, not as the growth engine. A plush mascot is unusually filmable; consider a real felt prop.

**Workplace.** Evidence is thin: a small app + smart-cup study in two companies (https://pmc.ncbi.nlm.nih.gov/articles/PMC8998380); challenge formats come mostly from vendors (https://wellhub.com/en-us/blog/wellness-and-benefits-programs/hydration-chellenge-at-work). No evaluation of a shared office app found. [I] An iCloud requirement and Apple-only devices exclude colleagues; keep it to an opt-in small group, never employer-run.

## 6. Privacy, legal, harm

- [F] 5.1.3(i): no disclosure of health data for advertising or data mining; plus the iCloud rule in 5.1.3(ii): https://developer.apple.com/app-store/review/guidelines/
- [F] HealthKit data: no third-party disclosure without express permission, and only to a third party also providing a health service: https://developer.apple.com/documentation/healthkit/protecting-user-privacy. [I] Never feed HealthKit-derived values into a share.
- [F] GDPR's household exemption covers a person's private activity, **not** those providing the means: https://gdpr-info.eu/recitals/no-18/
- [F] Health data is defined broadly: https://gdpr-info.eu/recitals/no-35/. [F] CNIL has required clearly informed explicit consent for health data: https://www.globalprivacyblog.com/2023/06/cnil-fines-health-website-for-unlawful-data-processing/
- [I] Even without your server, assume you have obligations: explicit opt-in screen for sharing, minimal fields, one-tap leave/delete, updated privacy policy, adults only or parental care. Get legal advice if in doubt.
- **Harm.** [F] A 65-article review links comparison and competition in health apps to negative emotions: https://journals.sagepub.com/doi/10.1177/07439156231224731. [F] Six experiments: measurement raised output but lowered enjoyment and persistence: https://marketing.wharton.upenn.edu/wp-content/uploads/2016/10/Etkin-Jordan-11-12-15-Hidden-Cost.pdf. Evidence specific to hydration: none found.
- [I] So: cooperation, not ranking; binary shared state; a missed day is silent; pause is invisible to others; easy exit without notifying.

## 7. Ranked: 10 mechanics

Effects are judgement [I], not forecasts. Effort: S/M/L relative.

| # | Mechanic | Expected effect | Effort | Server | Main risk |
|---|---|---|---|---|---|
| 1 | Featuring nominations on a seasonal calendar, each with a real update | Largest possible spike | S per beat | No | Not selected |
| 2 | **Duo**: two mascots, shared calm streak via CKShare, binary "day met" | Best true loop (each user needs one invitee); retention too | L | No | 5.1.3(ii), sync delay, invite friction |
| 3 | 7-day challenges published as In-App Events, joinable with a friend | New search/editorial surface | S–M | No | Small audience; review |
| 4 | Plush mascot iMessage stickers | Ambient discovery in chats | S | No | Low install conversion |
| 5 | Widget with friend's mascot (after 2) | Daily visible reason to keep the duo | M | No (live would need one) | Stale data |
| 6 | Early OS 27 adoption: Siri AI tool intents, undo, Smart Stack; prototype glass photo | Featuring argument | M | No | Preview status; EU iPhone lacks Siri AI |
| 7 | Year/month recap cards with a tracked custom product page link | Seasonal bump; measurable | S | No | Water stats may be dull to post |
| 8 | Launch wave: Product Hunt, r/macapps, Show HN, AlternativeTo, French press | One-off spike, first ratings | S | No | Tens of downloads is a plausible result |
| 9 | Short video with a physical felt mascot | High variance | Ongoing | No | Time sink |
| 10 | Small group "shared garden" (3–8, collective, no ranking) | Office/family spread | L | No | Social pressure, moderation, privacy; only after 2 proves use |

**Skip:** leaderboards, SharePlay, App Clip, AlarmKit nags, employer programmes.

**Order [I]:** fix price/listing → nominate for 22 March → stickers and recap links → duo MVP (test invite on two clean iPhones and measure delivery delay before building the widget).

**Measurement:** with no tracking, use App Store Connect analytics and per-channel custom product page links only.

## Not verified
CloudKit invite flow when the app is not installed; CloudKit push latency in practice; NameDrop hooks; TikTok/AlternativeTo effects for Mac apps; App Review's actual stance on water intake in iCloud.
