# Apple-platform design and implementation patterns for gamification in a SwiftUI hydration app (iOS 26 / watchOS 26 / macOS 26 era)

Scope note: research done 2026-12-13. Sources are mostly Apple primary docs (App Store Review Guidelines, HIG JSON pages, WWDC25 sessions), with forum threads and indie or vendor blogs where Apple is silent. By this date WWDC26 has taken place and iOS 27 has likely shipped. This research did **not** cover WWDC26 / iOS 27 changes (see Gaps). APIs introduced at WWDC25 (iOS 26 family) shipped in fall 2025, so they are released, not beta, though they carry an iOS 26 minimum deployment target.

## 1. Game Center: should a non-game app use GameKit achievements and leaderboards?

### Takeaway
It is not forbidden, but it is discretionary and risky. Guideline 2.5.1 requires APIs to be used "for their intended purposes," and Apple frames Game Center as a social *gaming* network. The iOS 26 Games app only gives a dedicated page to apps whose Primary or Secondary category is Games. For a free hydration app, local achievements (optionally mirrored to HealthKit-adjacent surfaces) are the safer, more controllable default.

### Cited Findings
- Guideline 2.5.1: "Apps should use APIs and frameworks for their intended purposes and indicate that integration in their app description. For example, the HomeKit framework should provide home automation services; and HealthKit should be used for health and fitness purposes and integrate with the Health app." — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- An Apple engineer, answering a health/fitness Mac app developer (Oct/Nov 2021), said: "Typically under App Store Review Guidelines 2.5.1 ... we require developers to use an API for their intended purposes. What you describe could be appropriate but it depends on the specific use. For example, if it this is an app tracking engagement in virtual challenges, but not a game then using Game Center could be OK." — [Apple Developer Forums thread 692268](https://developer.apple.com/forums/thread/692268)
- In the same thread, the accepted community answer reports a rejection: "years ago I tried to add GameKit to a non-gaming app and it was ultimately rejected... You'd probably do better to integrate with HealthKit, allowing users to contribute to their activity rings." This is the only approval or rejection data point found, and it is anecdotal. — [Apple Developer Forums thread 692268](https://developer.apple.com/forums/thread/692268)
- Other Game Center mentions in the guidelines are about abuse, not eligibility. 2.5.3 covers malicious code disrupting "Push Notifications and Game Center". 4.5.3 says "Do not use Apple Services to spam, phish, or send unsolicited messages to customers, including Game Center, Push Notifications, Live Activities, etc." 4.5.5 says "Only use Game Center Player IDs in a manner approved by the Game Center terms and do not display them in the app or to any third party." — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- HIG describes Game Center as "Apple's social gaming network, which lets players track their progress and connect with friends across Apple platforms, and boosts the discovery of your game across players' devices." Its guidance is written throughout for "your game" and "players". — [HIG: Game Center](https://developer.apple.com/design/human-interface-guidelines/game-center)
- HIG achievement specs:
  - Four states: locked, in-progress, hidden, completed.
  - Progressive achievements get system encouragement messages ("You're more than halfway to completing...").
  - Title and description are limited to two lines each.
  - The system applies a circular mask to the image.
  - Image is 512x512 pt (1024x1024 px @2x) for iOS/iPadOS/macOS/visionOS, as PNG/TIF/JPG in sRGB or P3.
  - Upload order is display order.
  - The access point should sit in menu or settings screens, not during active flows.

  — [HIG: Game Center](https://developer.apple.com/design/human-interface-guidelines/game-center)
- HIG challenges guidance (added June 9, 2025): "Create challenges that take 1-5 minutes to play, with gameplay that players can complete individually." Also: "Avoid creating challenges that track overall progress or personal best scores... track players' most recent score after each attempt." — [HIG: Game Center](https://developer.apple.com/design/human-interface-guidelines/game-center)
- WWDC25 "Engage players with the Apple Games app":
  - The Games app is pre-installed on iOS 26, iPadOS 26 and macOS 26.
  - "Setting your Primary or Secondary Category to Games is what makes your game eligible to display in the Games app, with its own customized game page."
  - Challenges are new in 2025. They are "built on top of leaderboards", time-limited, with configurable tries and duration.
  - Activities are new in 2025 and deep-link to a destination in the game.
  - "the more Game Center features you add to your game, the more chances your game has to appear across the Games app."

  — [WWDC25 session 215](https://developer.apple.com/videos/play/wwdc2025/215/)
- Apple's developer page confirms the Games app is pre-installed on iOS 26, iPadOS 26 and macOS 26 or later. — [Apple Developer: Games app](https://developer.apple.com/games-app/index.html); [Apple Newsroom, June 2025](https://www.apple.com/newsroom/2025/06/introducing-the-apple-games-app-a-personalized-home-for-games/)
- Operational overhead: achievements must be configured in App Store Connect before an achievements-enabled build can be submitted. — [WWDC20 session 10619](https://developer.apple.com/videos/play/wwdc2020/10619/). A secondary source reports that new or changed achievements and leaderboards go through review before players see them. — [Trophy blog (vendor, promotional)](https://trophy.so/blog/achievements-native-vs-gamification-api)
- Vendor view: Trophy, a gamification-API vendor, recommends non-game apps avoid native store achievements. This is a self-interested source. — [Trophy blog](https://trophy.so/blog/achievements-native-vs-gamification-api)

### Inferences
- **Recommendation: build achievements locally.** Use a local catalog of achievement definitions plus an append-only "earned" record synced with the rest of the user's data. The reasons:
  1. It avoids 2.5.1 ambiguity.
  2. It needs no Game Center sign-in prompt, which would feel alien in a hydration app.
  3. It allows custom design that matches the site identity.
  4. It works offline, on the Mac menu bar, and in widgets.
  5. Achievements can change without App Store Connect review.
- The cons of local achievements are no free social graph, no friend leaderboards or challenges, and no system-level discovery. Even with Game Center, a non-Games-category app would not get a Games app page, so the discovery benefit is mostly lost anyway.
- If social competition is wanted later, the HIG challenge model ("most recent score", 1-5 minute sessions) is a poor fit for hydration, a day-long cumulative habit. That is another sign the API isn't intended for this use.
- The HIG achievement specs (two-line titles, circular-masked 1024 px art, locked/in-progress/hidden/completed states, progressive messages) are still a good *design template* for a local achievement system.

### Gaps
- No documented case found of a non-game health or habit app shipping Game Center in 2024-2026, approved or rejected. The only data points are one 2021 anecdote and Apple's "it depends" answer.
- I did not verify the exact App Store Connect help text on achievement review.

## 2. Where gamification lives on Apple surfaces (widgets, Live Activities, Watch, StandBy, Lock Screen, notifications, App Intents)

### Takeaway
The highest-leverage surface for streak-style engagement is a glanceable, action-oriented widget: Home Screen plus a Lock Screen accessory, interactive via App Intents. Duolingo attributes strong retention to theirs. Live Activities are allowed only for bounded tasks of 8 hours or less and never for promotion, so a "streak Live Activity" is off-guideline, but a short, user-started task could qualify. WWDC25 widened reach: widgets and Live Activities on CarPlay, Live Activities in the Mac menu bar, watchOS 26 relevance widgets and controls, and widget push updates.

### Cited Findings
**Widgets (WidgetKit)**
- Duolingo's streak widget:
  - It started as a hackathon project inspired by iOS 14 widgets, took "more than a year" to build, and launched on iOS in July 2022.
  - It deliberately shows only today's completion status and streak length. Showing whether the streak is "at risk" was "hugely valuable", so other stats were left out.
  - Duo's illustration changes with time of day and status, growing more panicked toward midnight and "relaxed and happy" after practice.
  - "half of the learners with the widget installed have a streak of at least 6 months"; widget users had "far better retention... even after controlling for their higher commitment."
  - Installs "skyrocket[ed]" after an in-app promo with an animated install explainer shown after a lesson.
  - There is also a Lock Screen streak widget.

  — [Duolingo blog: widget feature](https://blog.duolingo.com/widget-feature)
- A secondary source claims Duolingo's iOS streak widget increased user commitment by 60%, and that a red app-icon badge A/B test gave +6% DAU. No primary Duolingo source was found for these numbers. — [Smashing Magazine, Feb 2026](https://smashingmagazine.com/2026/02/designing-streak-system-ux-psychology/)
- Interactive widgets (iOS 17+): "When a person interacts with a button or toggle in your widget, the system runs the underlying app intent's perform() function." Only `Button` and `Toggle` initializers that take an `AppIntent` are supported. — [Apple: Adding interactivity to widgets and Live Activities](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities); [WWDC23 session 10028](https://developer.apple.com/la/videos/play/wwdc2023/10028/)
- Hydration examples:
  - A tutorial builds a widget that adds a cup of water through an AppIntent, using an App Group shared store and a timeline reload. — [Create with Swift](https://www.createwithswift.com/creating-interactive-widget-swiftui/)
  - WaterMinder's widget offers quick-add amounts (180/250/420 ml). — [Yahoo Tech roundup](https://tech.yahoo.com/apps/articles/10-interactive-iphone-widgets-let-163115744.html)
  - Streaks (Crunchy Bagel, an Apple Design Award winner) has interactive Home and Lock Screen widgets that check off habits, plus complications "for every watch face". Its reminders fire around the usual completion time and only if the habit is not done. — [Streaks on the App Store](https://apps.apple.com/us/app/-/id963034692)
- WWDC25 "What's new in widgets":
  - **iOS 26 / macOS 26 Liquid Glass.** Widgets render in *accented* mode with clear or tinted glass. Adapt with the `widgetRenderingMode` environment value and `widgetAccentedRenderingMode(_:)` on images (`.desaturated`, `.accentedDesaturated`, `.fullColor`, etc.).
  - **visionOS 26.** iOS widgets appear automatically, can use `supportedMountingStyles`, `widgetTexture(.paper)`, and the new `systemExtraLargePortrait` family.
  - **CarPlay (iOS 26).** Widgets render StandBy-style as `systemSmall`, full color, no background.
  - **Live Activities in CarPlay.** These use `supplementalActivityFamilies([.small])` and the `activityFamily` environment value. Adopting this "also improves Live Activities on a paired Apple Watch."
  - **macOS Tahoe.** Live Activities from iPhone appear in the menu bar with no code changes. Controls can live in Control Center or the menu bar.
  - **watchOS 26.** Controls appear in Control Center, on the Action button, and in the Smart Stack. **Relevance widgets** (`RelevanceConfiguration`, `RelevanceEntriesProvider`, `WidgetRelevanceAttribute` with `.date(interval:kind:)`) appear in the Smart Stack only when relevant.
  - **Widget push updates.** These work on all WidgetKit platforms via `WidgetPushHandler`, the `.pushHandler(_:)` modifier, and APNs `apns-push-type: widgets`. They are budgeted. The other reload options are `TimelineReloadPolicy` (budgeted) and `WidgetCenter.reloadTimelines(ofKind:)` (not budgeted while the app runs).

  — [WWDC25 session 278](https://developer.apple.com/videos/play/wwdc2025/278/)
- Keynote coverage confirms that iPhone Live Activities appear in the Mac menu bar on macOS 26 and open via iPhone Mirroring, and that the watchOS 26 Smart Stack got a new prediction algorithm. — [TechCrunch WWDC25 recap](https://techcrunch.com/2025/06/09/wwdc-2025-everything-announced-including-liquid-glass-apple-intelligence-updates-and-more/)

**Live Activities / Dynamic Island**
- HIG Live Activities guidance:
  - "Offer Live Activities for tasks and events that have a defined beginning and end. Live Activities work best for tracking short to medium duration activities that don't exceed eight hours."
  - "Don't use a Live Activity to display ads or promotions."
  - "Alert people only for essential updates."
  - "don't use push notifications alongside Live Activities for the same updates."
  - "Update a Live Activity only when new content is available."
  - "Start Live Activities at appropriate times, and make it easy for people to turn them off in your app."
  - Animations last at most 2 seconds.
  - Compact and minimal presentations must fit a 28 pt circle (the limited-width guidance was added October 13, 2026).
  - After an activity ends it lingers up to 4 hours on the Lock Screen, Mac menu bar and watch Smart Stack. A custom dismissal of 15-30 minutes is usually adequate.
  - StandBy shows the minimal presentation and expands to a 2x Lock Screen view on tap.
  - CarPlay deactivates interactive elements.
  - On the Watch, the activity appears at the top of the Smart Stack. Without a watchOS app, a tap opens a full-screen view with an "open on iPhone" button.
  - Changelog: Dec 16, 2025 added macOS/CarPlay guidance; Oct 13, 2026 updated platforms and specs.

  — [HIG: Live Activities](https://developer.apple.com/design/human-interface-guidelines/live-activities)

**Notifications**
- HIG interruption levels:
  - Passive and Active don't break through Focus or scheduled delivery.
  - Time Sensitive overrides scheduled delivery and breaks through Focus.
  - Critical also overrides Ring/Silent and needs an entitlement. It is "extremely rare" and for health/safety.
  - "Use the Time Sensitive interruption level only for notifications that are relevant in the moment... about an event that's happening now or will happen within an hour."
  - The system shows an explainer on the first Time Sensitive notification and periodically re-asks people whether it is working for them.

  — [HIG: Managing notifications](https://developer.apple.com/design/human-interface-guidelines/managing-notifications)
- HIG on marketing:
  - "Never use the Time Sensitive interruption level to send a marketing notification."
  - "Get people's permission if you want to send them promotional or marketing notifications."
  - "Make sure people can manage their notification settings within your app."

  — [HIG: Managing notifications](https://developer.apple.com/design/human-interface-guidelines/managing-notifications)
- HIG on badges: "Use a badge only to show people how many unread notifications they have" and "Don't use a badge to convey numeric information that isn't related to notifications, such as... game scores." Also: "Avoid sending multiple notifications for the same thing, even if someone hasn't responded." — [HIG: Notifications](https://developer.apple.com/design/human-interface-guidelines/notifications)

**Comparable apps**
- Gentler Streak:
  - Rest days don't break the streak.
  - The app suggests rest, mild or intense activity based on readiness.
  - Users can set an illness, injury or vacation status "without the streak being penalized."

  — [Gentler Streak on the App Store](https://apps.apple.com/us/app/gentler-streak-workout-tracker/id1576857102); [TechRadar](https://techradar.com/computing/websites-apps/this-fitness-app-shows-apple-a-better-way-to-track-my-workouts); [Digital Trends](https://digitaltrends.com/?p=3165528)
- Apple's own model: in April 2025 Apple marked 10 years of Activity rings with a limited-edition "Global Close Your Rings Day" award (close all three rings on April 24). Earning it also gave 10 animated stickers and an animated Messages badge, plus a physical pin in Apple Stores. — [Apple Newsroom, April 2025](https://www.apple.com/newsroom/2025/04/get-active-with-apple-watch/). Fitness+ gained dedicated awards in iOS 16. — [MacRumors](https://www.macrumors.com/2022/07/07/apple-fitness-gains-dedicated-awards-in-ios-16/)

### Inferences
**Surface plan for HydroBar**
1. **Home Screen and Lock Screen widgets (core).**
   - Show today's progress, streak count and an "at risk" state, with escalating tone toward the user's day end, like Duolingo.
   - Add a quick-log `Button(intent:)` for one or two preset amounts. Share data via App Group.
   - Reload with `WidgetCenter.reloadTimelines(ofKind:)` after in-app logs. Use a timeline with entries at "at risk" thresholds and at local midnight, so the widget flips state without the app running.
   - Support accented/glass rendering for iOS 26.
2. **Mac menu bar.**
   - The existing HydroBar menu-bar UI is the Mac surface. macOS 26 controls in the menu bar or Control Center could host a "log a glass" control.
   - iPhone Live Activities would also mirror into the Mac menu bar automatically, but that duplicates HydroBar's own menu bar item.
3. **Live Activity: only for bounded flows.** Examples: a user-started "hydration challenge for the next 2 hours" or a workout-hydration session. A permanent "today's streak" activity conflicts with the 8-hour and no-promotion rules. Keep animations to 2 seconds or less and avoid duplicating a notification for the same update.
4. **Apple Watch (later).**
   - Show a complication or accessory widget with ring progress and streak.
   - A watchOS 26 relevance widget could surface in the Smart Stack near usual drinking times.
   - A watchOS 26 Control could log water from Control Center or the Action button.
   - `supplementalActivityFamilies([.small])` improves the Watch rendering of any iPhone Live Activity.
5. **StandBy.** It shows `systemSmall` widgets and the minimal Live Activity presentation, so design the small widget for large-scale glanceability.
6. **Notifications.**
   - Reminders are `active` or `passive`. Use `timeSensitive` at most for a user-opted "streak ends within the hour" nudge, which fits the "within an hour" rule. Keep it opt-in, since the system will let users revoke it.
   - Never use time-sensitive for marketing-style messages such as "come back!".
   - Don't use the badge for a streak count.
   - Follow Streaks' pattern of reminding only when not yet done.
7. **App Intents / Shortcuts.** The same `AppIntent` that powers the widget button can be exposed as an App Shortcut ("Log a glass"). That one intent serves widgets, Siri, Spotlight, the Action button and Controls.

### Gaps
- No primary Duolingo engineering write-up on WidgetKit implementation (timeline strategy, reload budgets) was found. The "60%" figure is secondary only.
- No developer-authored write-up from the Gentler Streak team or Crunchy Bagel on streak-design rationale was found. Only store listings and press were available.
- I did not verify what changed for widgets, Live Activities or watchOS at WWDC26 (iOS 27 / watchOS 27).

## 3. Celebration and reward UX patterns (confetti, haptics, SF Symbols, medallions, share cards, sound) and accessibility

### Takeaway
Apple's motion guidance pushes toward brief, precise, cancellable feedback that is paired with haptics or audio and never the only signal. Use big celebrations (particles, medallion reveal, share card) for rare milestones. Everyday logs get subtle SF Symbol effects and a `.sensoryFeedback(.success)`. SF Symbols 7 Draw animations (iOS 26+) suit "ring/drop drawn in" moments.

### Cited Findings
- HIG Motion:
  - "Add motion purposefully... Don't add motion for the sake of adding motion. Gratuitous or excessive animation can distract people and may make them feel disconnected or physically uncomfortable."
  - "Aim for brevity and precision in feedback animations."
  - "In apps, generally avoid adding motion to UI interactions that occur frequently."
  - "Let people cancel motion... don't make people wait for an animation to complete before they can do anything."
  - "Make motion optional... avoid using it as the only way to communicate important information... supplement visual feedback by also using alternatives like haptics and audio."

  — [HIG: Motion](https://developer.apple.com/design/human-interface-guidelines/motion)
- SwiftUI `sensoryFeedback` (iOS 17+) has a `.success` case, documented as indicating "that a task or action has completed". It is triggered by a state change via `.sensoryFeedback(_:trigger:)` or the conditional variant `sensoryFeedback(_:trigger:condition:)`. — [Apple: SensoryFeedback](https://developer.apple.com/documentation/swiftui/sensoryfeedback); [Apple: sensoryFeedback(_:trigger:condition:)](https://developer.apple.com/documentation/swiftui/view/sensoryfeedback(_:trigger:condition:)); [Swift with Majid](https://swiftwithmajid.com/2023/10/10/sensory-feedback-in-swiftui/)
- Haptics restraint: "you shouldn't overwhelm the user with haptics. Use them to improve accessibility and significant task results." — [Use Your Loaf](https://useyourloaf.com/blog/swiftui-sensory-feedback/)
- A common confetti pattern overlays a particle view and attaches `.sensoryFeedback(.success, trigger: isActive)`. Open-source components read the `accessibilityReduceMotion` environment value. — [Medium tutorial](https://medium.com/@jaredcassoutt/swiftui-tutorials-designing-a-dynamic-confetti-effect-aa531c5adfb1); [Swift Kit confetti component (MIT)](https://theswiftk.it.com/swiftui/confetti)
- SF Symbols 7 (iOS 26, iPadOS 26, macOS 26, watchOS 26, tvOS 26, visionOS 26) adds Draw animations.
  - `drawOn` makes a symbol appear "as a whole, or one motion group at a time." `drawOff` is the reverse. Variable Draw uses draw annotations.
  - They are applied with `symbolEffect(_:options:isActive:)` and options such as `.byLayer`, `.wholeSymbol`, `.individually`.
  - Custom symbols need draw annotations, with at least two guide points per path.

  — [Apple: SF Symbols](https://developer.apple.com/sf-symbols); [Apple docs: drawOn](https://developer.apple.com/documentation/symbols/symboleffect/drawon); [WWDC25 session 337 "What's new in SF Symbols 7"](https://developer.apple.com/videos/play/wwdc2025/337/); [Create with Swift](https://www.createwithswift.com/implementing-draw-animations-for-sf-symbols-in-swiftui/)
- Known SF Symbols 7 bug: `.drawOn.byLayer` combined with `.repeat(.continuous)` can make the symbol not display. Apple DTS called it "a bug" and asked for a report. — [Apple Developer Forums thread 802926](https://developer.apple.com/forums/thread/802926)
- Share cards use `ImageRenderer` ("creates images from SwiftUI views"), with `scale` and `isOpaque` settings and `cgImage`/`nsImage` outputs, plus `ShareLink` with `SharePreview` (items must be `Transferable`). — [Apple: ImageRenderer](https://developer.apple.com/documentation/swiftui/imagerenderer); [Apple: ShareLink](https://developer.apple.com/documentation/swiftui/sharelink); [Apple: SharePreview](https://developer.apple.com/documentation/swiftui/sharepreview)
- Share-card pitfalls reported on the forums:
  - "Save Image" from the share sheet dismissing the presenting view. — [thread 818479](https://developer.apple.com/forums/thread/818479)
  - A Save crash in "Designed for iPad" apps on Mac. — [thread 766529](https://developer.apple.com/forums/thread/766529)
  - PNG export failures on iOS 17. — [thread 745776](https://developer.apple.com/forums/thread/745776)
  - Blurry `ImageRenderer` output if `scale` isn't set. — [thread 717315](https://developer.apple.com/forums/thread/717315)
- Duolingo milestone celebrations:
  - Duo transforms into a phoenix ("Fire Duo") on milestone days such as one week, one month, 100 days and one year. The phoenix was chosen as a cross-cultural symbol.
  - Timing was tuned as carefully as the art.
  - A share card can be saved or posted in-app.
  - "Early metrics have indicated that... more people are keeping their streaks alive." No numbers were given, and accessibility was not discussed.

  — [Duolingo blog: streak milestone animation](https://blog.duolingo.com/streak-milestone-design-animation)
- Apple's limited-edition award came bundled with animated stickers and a Messages badge as shareable rewards. — [Apple Newsroom, April 2025](https://www.apple.com/newsroom/2025/04/get-active-with-apple-watch/)
- Milestone cadence commonly recommended: days 7, 30, 50, 100, 365. When a streak breaks, "acknowledge the progress already made" rather than only reporting the loss. — [Smashing Magazine, Feb 2026](https://smashingmagazine.com/2026/02/designing-streak-system-ux-psychology/)

### Inferences
**Tiered celebration system**
- **Tier 0, every log.** A subtle SF Symbol effect (bounce, or a variable-value fill on a drop) plus a light `sensoryFeedback(.increase)` or `.impact`. No overlay, per HIG's "avoid motion on frequent interactions."
- **Tier 1, daily goal reached.** A `drawOn` ring or drop, `.sensoryFeedback(.success)`, and a short optional sound.
- **Tier 2, streak milestone or achievement unlocked.**
  - Show a medallion reveal with a brief particle burst (e.g. `Canvas`/`TimelineView` or a `CAEmitterLayer` wrapper), tap-to-dismiss, plus a "Share" `ShareLink` with an `ImageRenderer` card.
  - Render the card at an explicit `scale` and design it for the site identity.
  - For Apple Fitness-style medallions, a 3D look can be approximated with layered gradients, specular highlights and `rotation3DEffect` driven by motion or drag. A pre-rendered asset is the cheaper alternative.
- **Reduce Motion.** When `accessibilityReduceMotion` is true, replace particles and scale or spin with a crossfade, a static medallion and the haptic. When `accessibilityReduceTransparency` is on, keep glass effects legible. Haptics and sound should honor system settings, and sound should have an in-app toggle.
- **VoiceOver.**
  - Make the medallion a single accessibility element with a label like "Achievement unlocked: 7-day streak".
  - Post an `AccessibilityNotification.Announcement` when an achievement unlocks, so non-visual users get the reward moment.
  - Give locked achievements a label that states the requirement and progress ("Locked, 4 of 7 days").
  - Mark decorative particles `accessibilityHidden`.

### Gaps
- No Apple-published spec was found for how Apple Fitness renders its 3D award medallions (SceneKit/RealityKit vs. pre-rendered). Third-party replicas are flat.
- No Apple HIG text explicitly addresses "celebrations" or confetti. The guidance above is extrapolated from Motion and Playing haptics.
- I did not fetch the HIG "Playing haptics" page or the Core Haptics docs (`CHHapticEngine`, AHAP patterns) in this pass.

## 4. Data modelling and edge cases for streaks (time zones, day boundary, backfill, freezes, goal changes, CloudKit sync, double counting, testing)

### Takeaway
Store immutable intake events as an absolute instant plus the IANA time zone in effect when logged. Derive "local day" with `Calendar` in that zone, compare calendar dates rather than 24-hour spans, and compute streaks from the event log rather than storing a mutable counter. CloudKit/SwiftData sync is last-writer-wins with no merge hook and can create duplicates. Model data so duplicates collapse and recomputation is idempotent.

### Cited Findings
- Store timestamps in UTC and the user's time zone as an IANA identifier ("America/New_York"), never as an offset, because offsets don't encode DST rules. Send the zone with each event, and on iOS use `TimeZone.current.identifier`. Don't infer the zone from IP. — [DEV: Streak timezone & DST handling guide](https://dev.to/charlie_brinicombe/streak-timezone-dst-handling-the-complete-implementation-guide-3bja)
- DST makes local days 23 or 25 hours long, so "24-hour arithmetic" fails on fall-back days. Compare local calendar dates instead. Test with specific instants around DST transitions. — [DEV guide](https://dev.to/charlie_brinicombe/streak-timezone-dst-handling-the-complete-implementation-guide-3bja)
- Travel:
  - Update the stored zone when it changes and evaluate with the new zone.
  - The hard case is crossing the date line (UTC+12 to UTC−12), which can produce an apparent two-day gap. The guide says there is "no universally correct fix" and recommends documenting the behavior.
  - Freezes should be consumed at the user's *local* midnight.

  — [DEV guide](https://dev.to/charlie_brinicombe/streak-timezone-dst-handling-the-complete-implementation-guide-3bja)
- Day evaluation rules:
  - Same local date is a no-op, the next date increments, and a bigger gap breaks the streak unless a grace mechanism applies.
  - Grace options: a streak freeze, a 2-3 hour extra window past the deadline, a decay model instead of a reset, and a downtime window if the system fails.
  - Use event-based storage (action, UTC timestamp, time zone) and track `longest_streak` and `total_active_days`.
  - Keep a support "restore streak" back door.

  — [Smashing Magazine, Feb 2026](https://smashingmagazine.com/2026/02/designing-streak-system-ux-psychology/)
- Real-world time-zone bugs:
  - The Tidbyt Duolingo integration ignored the device zone and defaulted to Europe/London. Duolingo returned "midnight of each day via an epoch timestamp" that the app then shifted into local time, which mis-dated days. — [Tidbyt community](https://discuss.tidbyt.com/t/duolingo-time-zone/2665)
  - freeCodeCamp's streak didn't account for the user's time zone while its calendar did, so the two disagreed. — [freeCodeCamp forum](https://www.freecodecamp.org/forum/t/camper-streak-dates-off/6781)
  - Duolingo's status page lists a "Streak Progress Display Issue" incident, with no root cause published. — [Duolingo status](https://status.duolingo.com/incidents/v7dzdkyl12zd)
- Gentler Streak treats rest days as non-breaking and lets users declare illness, injury or vacation status without penalty. This is a precedent for "earned or declared rest days". — [Gentler Streak on the App Store](https://apps.apple.com/us/app/gentler-streak-workout-tracker/id1576857102)
- CloudKit sync behavior:
  - NSPersistentCloudKitContainer, which SwiftData's CloudKit sync builds on, uses a last-writer-wins merge policy.
  - Two offline devices creating "the same" object end up with two records, not one. Apple points developers to its "Remove duplicate data" guidance.
  - Duplicates also arise when multiple app instances upload the same data.

  — [Apple Developer Forums 761768](https://developer.apple.com/forums/thread/761768); [Forums 772421 (dedup logic)](https://developer.apple.com/forums/thread/772421); [Forums 745329](https://developer.apple.com/forums/thread/745329); [Forums 751480 (conflicts with SwiftData)](https://developer.apple.com/forums/thread/751480)
- A developer blog notes SwiftData + CloudKit has "no field-level merge, no conflict callback, and no way to intercept individual records." — [Robert Torres blog](https://me-torresrobert-com.pages.dev/blog/cloudkit-sync-conflicts-swiftdata)
- Alternatives with richer merging:
  - SQLiteData's CloudKit sync defaults to field-wise last-edit-wins, with opt-in per-field merge policies in progress. — [structuredpath/sqlite-data-conflict-resolution](https://github.com/structuredpath/sqlite-data-conflict-resolution)
  - Ensembles 3 is another sync option. — [Axiom cloud-sync notes](https://charleswiltgen.github.io/Axiom/skills/persistence/cloud-sync)

### Inferences
**Model**
- `IntakeEvent` has these fields:
  - `id`: a client-generated UUID that is never reused.
  - `instant` (Date).
  - `timeZoneID` (String, IANA), captured at log time.
  - `amountML`.
  - `source`: app, widget, watch, Mac, HealthKit import.
  - `healthKitUUID?` for dedup against HealthKit.
  - `createdAt`, `deletedAt?` as a tombstone.
- Derive `localDay` (a `DateComponents` year, month and day in the event's own zone) at read time, or cache it as a denormalized string such as "2026-12-13". Using the zone *at log time* means travel never retroactively re-buckets past days.
- **Daily goal snapshot.** Keep a `DayRecord`/`GoalHistory` entry keyed by `localDay` that holds the goal in effect that day.
  - Lowering the goal mid-day should not retroactively complete past days.
  - Raising it should not retroactively break past streak days.
  - "Goal met" is evaluated against the goal snapshot for that day.
- **Streak is derived, not stored.**
  - Compute current and longest streak by walking `localDay` keys backwards from "today" in the *current* zone.
  - Cache the result if needed, but treat it as recomputable.
  - This makes backfill trivial: logging yesterday's forgotten glass, which HydroBar already supports via its "forgotten drink" form, simply recomputes.
  - Product decision: allow backfill only within N days, or only for days with app activity, to limit abuse. Mark backfilled events (`createdAt` much later than `instant`) in case achievements should exclude them.
- **Freezes / rest days.** Store them as explicit `StreakProtection` records keyed by `localDay`, with a type (earned freeze, declared rest, sick, travel). Never store them as mutations of a counter. They then sync as discrete records, and a duplicate is harmless when keyed by day.
- **Achievements.** Store them as `AchievementUnlock` records with a deterministic ID such as `"\(achievementID)"` or `"\(achievementID)-\(periodKey)"`. A duplicate unlock from two devices collapses to the same logical key, so dedupe on read, and the celebration shows once per device at most. Also store a "seen celebration" flag locally, not synced, so the confetti doesn't replay on every device.
- **Sync.** With SwiftData + CloudKit:
  - Unique constraints are not supported with CloudKit-backed stores. This is commonly reported but was not verified in this pass, so treat it as a gap. Do dedup in a post-sync pass, per Apple's "Remove duplicate data" pattern.
  - Because events are append-only and idempotent and streaks are derived, last-writer-wins only matters for mutable settings, such as the goal or reminder times.
- **Day boundary.** Supporting a custom "day starts at 4 am" for night owls means `localDay = calendarDate(instant − dayStartOffset, in: zone)`. Store `dayStartOffset` in the goal history so changing it doesn't re-bucket history.
- **Deterministic testing.**
  - Inject a clock (e.g. a `Clock`/`now` provider protocol) and a `Calendar` with a fixed `timeZone` into the streak engine.
  - Write table-driven Swift Testing cases for:
    - 23:59/00:01 boundaries;
    - DST spring-forward and fall-back days in e.g. Europe/Paris and America/New_York;
    - eastward and westward flights, including Pacific/Auckland to Pacific/Honolulu across the date line;
    - backfill into a broken streak;
    - goal changes mid-day;
    - duplicate event IDs arriving from sync;
    - freezes consumed at local midnight.
  - The DEV guide's advice to test exact UTC instants around transitions supports this.

### Gaps
- No Duolingo engineering post on streak time-zone bugs was found. Their blog posts on streaks are product or marketing pieces.
- I did not verify current SwiftData-with-CloudKit constraints (unique attributes, optional relationships) against Apple docs this pass.
- I found no public data on how the 2-3 hour grace window or freezes affect retention, and no Duolingo freeze statistic.

## 5. HealthKit: reading and writing dietary water, and counting other apps' water toward achievements

### Takeaway
`HKQuantityType(.dietaryWater)` can be read and written. Reading includes samples from all sources the user authorized, including other apps, so achievements *can* count HealthKit water. The app must dedupe against its own writes, and guideline 5.1.3 limits how that data is used and stored.

### Cited Findings
- Water is accessed via `HKQuantityType(.dietaryWater)`. — [Kodeco watchOS with SwiftUI, ch. 12 HealthKit](https://www.kodeco.com/books/watchos-with-swiftui-by-tutorials/v2.0/chapters/12-healthkit); [Apple: HKQuantityTypeIdentifier](https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier)
- A common bug: requesting water only in the *share* (write) set yields zero results on read. Read access must be requested in the `read:` set separately. — [Apple Developer Forums 761848](https://developer.apple.com/forums/thread/761848)
- `HKSourceQuery` "searches for sources (apps and devices) that have saved matching samples to the HealthKit store", and source-based predicates (`predicateForObjectsFromSources`) can filter by app. — [Apple: Reading data from HealthKit](https://developer.apple.com/documentation/healthkit/reading-data-from-healthkit)
- `HKStatisticsQuery` computes sums for cumulative quantities via `HKStatisticsOptions` (`.cumulativeSum`). Per-source options are referenced but not described on the fetched page. — [Apple: HKStatisticsQuery](https://developer.apple.com/documentation/healthkit/hkstatisticsquery); [Apple: Executing statistical queries](https://developer.apple.com/documentation/healthkit/executing-statistical-queries)
- Guideline 2.5.1: "HealthKit should be used for health and fitness purposes and integrate with the Health app." — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- Guideline 5.1.3(i): health/HealthKit data may not be used "for advertising, marketing, or other use-based data mining purposes other than improving health management." — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- Guideline 5.1.3(ii): "Apps must not write false or inaccurate data into HealthKit... and may not store personal health information in iCloud." — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)

### Inferences
**Recommended pattern**
- HydroBar writes its own logs to HealthKit, tagging them with sync-identifier metadata (`HKMetadataKeySyncIdentifier` / `HKMetadataKeySyncVersion`) for idempotent rewrites.
- It reads `dietaryWater` via an anchored query (`HKAnchoredObjectQuery`) to import external samples, *excluding* samples whose source is HydroBar itself (`HKSource.default()`) to avoid double-counting.
- External samples become `IntakeEvent(source: .healthKit, healthKitUUID:)`, so re-import is idempotent.

**Counting external water toward achievements**
- It is allowed and user-friendly: users who log water in another app or through Siri/Health keep their streak.
- Offer a setting ("Count water from other apps"), and possibly exclude imported samples from "logged in HydroBar" style achievements.
- An achievement shown on screen or on a share card is "improving health management", not marketing, so it is consistent with 5.1.3(i). Never send HealthKit-derived values to analytics.

**Watch out for 5.1.3(ii)**
- "may not store personal health information in iCloud" is a real review risk if HealthKit-sourced samples are mirrored into a CloudKit/SwiftData store.
- The conservative design is to sync only HydroBar-originated logs via CloudKit, and have each device re-read HealthKit, which syncs across the user's devices itself, rather than copying imported HealthKit samples into iCloud.
- Whether self-logged water intake (not from HealthKit) counts as "personal health information" is ambiguous. Many hydration apps sync via iCloud, but I did not find a citable ruling.

**Platforms**
- HealthKit is available on iPhone, Apple Watch and iPad (iPadOS 17+).
- I did not verify it on the macOS menu bar app. HealthKit on macOS was historically unavailable, so the Mac must rely on CloudKit-synced HydroBar logs rather than reading HealthKit directly. This needs verification.

### Gaps
- I could not fetch Apple's documentation describing how statistics queries merge overlapping samples from multiple sources (the user's Data Sources priority in Health) or the `.separateBySource` option. The fetched pages didn't include that text.
- I did not verify HealthKit availability on macOS 26.
- I found no Apple ruling or forum answer on whether user-entered hydration logs synced via CloudKit violate 5.1.3(ii).

## 6. Apple guideline constraints: rewards, notifications for marketing, HIG on gamification and notifications, health claims

### Takeaway
A free app with non-purchasable, non-monetary rewards is on safe ground. The main constraints are:
- no forced store actions (ratings or reviews) in exchange for rewards;
- no marketing via notifications or Live Activities without opt-in, and never time-sensitive;
- HealthKit data not used for marketing and written accurately;
- no medical or health-accuracy claims, such as "prevents kidney stones" or "measures your hydration level," without validated methodology.

### Cited Findings
- 3.2.2(x): "Apps must not force users to rate the app, review the app, download other apps, or other store-related actions in order to access functionality, content, or use of the app. Apps may otherwise incentivize users to take specific actions within apps (such as by completing a level or watching an ad)." — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- Section 3 intro: "If we find that you have attempted to manipulate reviews, inflate your chart rankings with paid, incentivized, filtered, or fake feedback... we will take steps... which may include expelling you from the Apple Developer Program." — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- 3.1.1: unlocking features or functionality requires in-app purchase. Purchased credits or currencies may not expire. Loot boxes must disclose odds. — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- 4.5.4: "Push Notifications should not be used for promotions or direct marketing purposes unless customers have explicitly opted in to receive them via consent language displayed in your app's UI, and you provide a method in your app for a user to opt out." Notifications "must not be required for the app to function." — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- 4.5.3 bans using Push Notifications, Live Activities and Game Center for spam or unsolicited messages. — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- HIG requires explicit opt-in and an in-app settings screen for marketing notifications, and bans time-sensitive marketing. Live Activities may not show ads or promotions. — [HIG: Managing notifications](https://developer.apple.com/design/human-interface-guidelines/managing-notifications); [HIG: Live Activities](https://developer.apple.com/design/human-interface-guidelines/live-activities)
- 1.4.1: "Apps must clearly disclose data and methodology to support accuracy claims relating to health measurements, and if the level of accuracy or methodology cannot be validated, we will reject your app." Also: "Apps should remind users to check with a doctor in addition to using the app and before making medical decisions." — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- 5.1.3(i)/(ii): no marketing use of health data, no false data written to HealthKit, and no personal health info stored in iCloud. — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- 2.5.1 requires intended-purpose API use (the Game Center question in section 1) and that HealthKit integrations "integrate with the Health app." — [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)

### Inferences
**Allowed**
- Achievements, streaks, freezes earned by behavior, and celebratory share cards are all fine. 3.2.2(x) explicitly permits in-app incentives "such as by completing a level."

**Not allowed**
- "Rate us to earn a streak freeze" or "Leave a review to unlock a badge" (3.2.2(x) plus review-manipulation rules).
- Selling streak freezes or repair without IAP (3.1.1). Not relevant while HydroBar is free, but it matters if Duolingo-style "streak repair" monetization is ever considered.

**Reminders vs. marketing**
- Streak or hydration reminders the user configured are informational, not marketing. Anything like "new feature!" or "come back, we miss you" is promotional and needs separate explicit opt-in.
- Keep reminders `active` or `passive`. Make "streak at risk within the hour" an opt-in `timeSensitive` notification.

**Copy and health claims**
- Avoid claims like "optimal hydration", "medically recommended 2.7 L", or "improves kidney health" unless sourced.
- Present goals as user-set, with a "consult a doctor" note in goal-setting or onboarding per 1.4.1.
- Don't label achievements in ways that imply medical outcomes.

**HealthKit writes**
- Back-dated or edited entries must be written with their true intake time. Deleting a log in HydroBar should delete the corresponding HealthKit sample, to stay "accurate" under 5.1.3(ii).

### Gaps
- The Review Guidelines fetch was truncated after about 100k characters (sections beyond 5.2 not read). Any later clauses on contests, sweepstakes (5.3) or other rewards were not captured in this pass.
- I found no HIG page specifically about "gamification", "streaks" or "achievements" for non-game apps. The guidance is assembled from the Motion, Notifications, Live Activities and Game Center pages.
- I did not research WWDC26 (June 2026) or iOS 27 / watchOS 27 / macOS 27 changes. Since iOS 27 has likely shipped by December 2026, the report writer should flag that "iOS 26 era" APIs above may have newer successors or additions.
