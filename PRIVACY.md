# HydroBar Privacy Policy

*Last updated: December 24, 2026*

HydroBar is a hydration tracker for iPhone and for the Mac menu bar, made by Antoine Deshoux.

## The short version

HydroBar collects no data. (If you turn on Heat on iPhone, your approximate location goes to Apple Weather, not to us.) It has no account, no analytics, no advertising and no tracking. Everything you log stays on your devices and, if you use iCloud sync, in your own private iCloud database.

## What HydroBar stores, and where

HydroBar keeps the following on your devices, in its own storage, and, with iCloud sync, in your private iCloud database:

- the drinks you log: amount, date and time;
- the custom drinks you create;
- your settings: goal, presets, unit, reminders, active hours, days off, challenges;
- your streak pauses and, if you answered it, why you use HydroBar (one answer is never synced, see below);
- your daily goals, so past days are judged against the goal they had;
- the coach's memory: which tips you accepted or declined, and on which day, and the moment you chose for a daily glass, if any, with its time.

The widgets read a copy of today's total, your goal, your presets, your recent days and your streak through a storage space shared only between HydroBar and its widgets. Drinks you add from a widget wait there until HydroBar records them.

Nothing is sent to us. The App Store versions of HydroBar connect to the internet only for iCloud sync, for the App Store (the optional support pack) and, on iPhone, for Apple Weather if you turn on Heat (see below). The direct download contacts GitHub only when you check for updates, to read the latest version number; it sends nothing about you.

## iCloud sync

If you are signed in to iCloud, HydroBar syncs your drinks, daily goals, custom drinks and shared settings between your iPhone and your Mac. The data goes to your private iCloud database, managed by Apple under your Apple Account. We have no access to it and no server of our own. Before the first sync on a device, HydroBar writes a backup of your data on that device.

The shared settings include your streak pauses (their dates; HydroBar does not ask why) and, if you answered it, why you use HydroBar. One answer is never synced: **I follow medical advice** stays on the device where you chose it, and in that device's own backups. Your other devices only receive an empty answer and a setting that turns goal suggestions off, without the reason.

The shared settings also include whether the coach is on, the kinds of tips you accepted or declined, with the last dates and how many times in a row you declined, and the moment you chose for a daily glass (such as “Breakfast”) with its time and start day. If you wrote that moment in your own words, those words stay on the device where you wrote them, and in that device's own backups; your other devices only receive the time and the start day.

You can turn sync off in Settings › Data on iPhone, or Settings › General on Mac. Your data then stays on each device, and what is already in iCloud stays there until you delete it from your iCloud settings.

## Apple Health (iPhone)

If you turn on **Write water to Health** in Settings › Health, HydroBar writes the water you log to Apple Health, on your iPhone. It writes only the water part of each drink and only drinks logged after you turned it on. **Remove** deletes everything HydroBar wrote to Health.

If you turn on **Exercise** in Settings › Adaptive Goal, or **After a workout** in Settings › Programs, HydroBar reads your workouts from Health to suggest a higher goal or to remind you to drink. It keeps, on your iPhone only, a list of up to 50 workout identifiers it has already seen, so it never reacts twice to the same workout. A workout's kind (walking or another) and its length in minutes are used only while the app is running and are never stored.

Health data never leaves your iPhone through HydroBar: it is not synced to iCloud, not sent to your Mac, not sent to us. Only the goal bonus you accept (an amount, like +40 cl today) is synced, like your goal.

## Weather and location (iPhone)

If you turn on **Heat** in Settings › Adaptive Goal, HydroBar asks for your approximate location, at most once a day (again if you turn Heat off and on), to get today's highest temperature from Apple Weather. Your location is sent to Apple's weather service for that request only. HydroBar keeps only today's temperature, on your iPhone, and never your location. Weather data is provided by Apple Weather.

## Weight

During setup, HydroBar can suggest a daily goal from your weight. The weight is used for this calculation on your device and is never saved.

## Ask

With **Ask**, you type a question, or a drink to log, in a few words. HydroBar reads what you type on your device, and answers with texts written in advance in the app or with figures from your log. It uses no artificial intelligence.

HydroBar never stores or sends what you type, and forgets it when you close Ask. A drink goes into your log only when you confirm it; it is then kept and synced like any other drink, without your words. HydroBar only remembers, on that device, that it has already shown you its notice (answers may contain mistakes and are not medical advice).

Two things in Ask act outside HydroBar, and only when you tap them:

- **A source** (also in **Good to Know**) opens the page of the organization it names in your browser. That site then receives your visit like any other; HydroBar adds neither your question nor anything from your log.
- **The emergency number** comes from the region set on your device, not from your location. On iPhone, it opens the phone with that number; HydroBar never calls on its own. On Mac, the copy button puts only that number in the clipboard, in place of what was there. It stays until you copy something else and, if you use Universal Clipboard, your nearby Apple devices can paste it too.

## Microphone and camera

With **Hold during calls** turned on, HydroBar checks whether any app is currently using your microphone or camera, so that reminders wait until your call ends. HydroBar never turns them on, never receives any sound or image, and stores nothing about your calls.

## Focus

If you add HydroBar's filter to a Focus, macOS tells HydroBar when that Focus starts and ends. HydroBar uses this only to change how reminders appear and which day type applies. In the direct download, **Sync with Focus Mode** asks for your permission to read whether a Focus is on, not which one, to change how reminders appear; HydroBar never stores or sends this.

## Exports and backups

When you export to CSV or back up to JSON, HydroBar writes the file where you choose. What happens to that file afterwards is up to you.

## Deleting your data

You can use **Reset my day**, or delete individual drinks from today's log.

- **On iPhone**, deleting HydroBar deletes the data it keeps on the iPhone.
- **On Mac**, moving HydroBar to the Trash leaves its data in your Library folder. To delete it too, with the Mac App Store version, remove the folders whose names contain `com.adxcool.HydroBar` in `~/Library/Containers` and `~/Library/Group Containers`; the Finder may show them simply as “HydroBar”. With the direct download, remove the `HydroBar` folder in `~/Library/Application Support` and the files whose names contain `com.adxcool.HydroBar` in `~/Library/Preferences`.
- **In iCloud**, your data stays until you delete it from your iCloud settings.
- **In Apple Health**, the water HydroBar wrote stays until you delete it: use **Remove HydroBar Data from Health** in Settings › Health before deleting the app, or the Health app afterwards.

## Children

HydroBar collects no data from anyone, including children.

## Changes

If this policy changes, the new version will be published here with a new date.

## Contact

Questions: open an issue at <https://github.com/aedhx/HydroBar/issues>.

---

Also on the web: <https://hydrobar.adx.cool/privacy/>. Version française : [docs/PRIVACY.fr.md](docs/PRIVACY.fr.md).
