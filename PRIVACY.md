# HydroBar Privacy Policy

*Last updated: December 23, 2026*

HydroBar is a hydration tracker for the Mac menu bar, made by Antoine Deshoux.

## The short version

HydroBar collects no data. (If you turn on Heat on iPhone, your approximate location goes to Apple Weather, not to us.) It has no account, no analytics, no advertising and no tracking. Everything you log stays on your devices and, if you use iCloud sync, in your own private iCloud database.

## What HydroBar stores, and where

HydroBar keeps the following on your Mac only, in its own storage:

- the drinks you log: amount, date and time;
- your settings: goal, presets, unit, reminders, active hours, days off;
- your daily goals, so past days are judged against the goal they had.

The desktop widget reads a copy of today's total and your presets through a storage space shared only between HydroBar and its widget.

Nothing is sent to us. Apart from iCloud sync, and the approximate location the iPhone app sends to Apple Weather if you turn on Heat (see below), the Mac App Store version of HydroBar does not connect to the internet. The direct download contacts GitHub only when you check for updates, to read the latest version number; it sends nothing about you.

## iCloud sync

If you are signed in to iCloud, HydroBar syncs your drinks, daily goals, custom drinks and shared settings between your iPhone and your Mac. The data goes to your private iCloud database, managed by Apple under your Apple Account. We have no access to it and no server of our own. Before the first sync on a device, HydroBar writes a backup of your data on that device.

The shared settings include your streak pauses (their dates; HydroBar does not ask why) and, if you answered it, why you use HydroBar. One answer is never synced: **I follow medical advice** stays on the device where you chose it. Your other devices only receive an empty answer and a setting that turns goal suggestions off, without the reason.

You can turn sync off in Settings › Data on iPhone, or Settings › General on Mac. Your data then stays on each device, and what is already in iCloud stays there until you delete it from your iCloud settings.

## Apple Health (iPhone)

If you turn on **Write water to Health** in Settings › Health, HydroBar writes the water you log to Apple Health, on your iPhone. It writes only the water part of each drink and only drinks logged after you turned it on. **Remove** deletes everything HydroBar wrote to Health.

If you turn on **Exercise** in Settings › Adaptive Goal, or **After a workout** in Settings › Programs, HydroBar reads your workouts from Health to suggest a higher goal or to remind you to drink. It keeps, on your iPhone only, a list of up to 50 workout identifiers it has already seen, so it never reacts twice to the same workout. A workout's kind (walking or another) and its length in minutes are used only while the app is running and are never stored.

Health data never leaves your iPhone through HydroBar: it is not synced to iCloud, not sent to your Mac, not sent to us. Only the goal bonus you accept (an amount, like +40 cl today) is synced, like your goal.

## Weather and location (iPhone)

If you turn on **Heat** in Settings › Adaptive Goal, HydroBar asks for your approximate location, at most once a day, to get today's highest temperature from Apple Weather. Your location is sent to Apple's weather service for that request only. HydroBar keeps only today's temperature, on your iPhone, and never your location. Weather data is provided by Apple Weather.

## Weight

During setup, HydroBar can suggest a daily goal from your weight. The weight is used for this calculation on your Mac and is never saved.

## Microphone and camera

With **Hold during calls** turned on, HydroBar checks whether any app is currently using your microphone or camera, so that reminders wait until your call ends. HydroBar never turns them on, never receives any sound or image, and stores nothing about your calls.

## Focus

If you add HydroBar's filter to a Focus, macOS tells HydroBar when that Focus starts and ends. HydroBar uses this only to change how reminders appear and which day type applies.

## Exports and backups

When you export to CSV or back up to JSON, HydroBar writes the file where you choose. What happens to that file afterwards is up to you.

## Deleting your data

Uninstalling HydroBar deletes its data. You can also use **Reset my day**, or delete individual drinks from today's log.

## Children

HydroBar collects no data from anyone, including children.

## Changes

If this policy changes, the new version will be published here with a new date.

## Contact

Questions: open an issue at <https://github.com/aedhx/HydroBar/issues>.

---

Also on the web: <https://hydrobar.adx.cool/privacy/>. Version française : [docs/PRIVACY.fr.md](docs/PRIVACY.fr.md).
