# "À deux" over CloudKit: technical recommendation (2026-12-23)

Legend: **[V]** verified in SDK 27 headers, Apple docs or an Apple engineer's reply. **[R]** repo read. **[F]** developer reports only. **[?]** not proven, needs a device. Nothing has run against iCloud. The code type-checks (Swift 6, iOS 18.0 and macOS 15.1 targets): `../duo-typecheck/Duo.swift`.

## Decision

One zone `Duo` in the inviter's private database, one zone-wide `CKShare`, `publicPermission = .none`, **one seat created with `oneTimeURLParticipant()`**. Plain `CKDatabase` calls, no second `CKSyncEngine`. Link sent with `ShareLink`; accepted by system callback **or by pasting it in the app**. Toast alert = a record type per author + a visible subscription.

## 1. Share shape

- Zone-wide fits unrelated records; a hierarchy adds nothing here. Custom private zones support it by default. **[V]** CKShare.h
- CloudKit has no "max 2" setting (limit 100). **[V]** With `.none`, only invited seats can join. A one-time URL creates a seat without email or phone; any recipient can claim it; afterwards it works as the normal URL for them (iOS 18 / macOS 15). **[V]** CKShare.h, CKShareParticipant.h. So one seat = two people. Avoid `publicPermission = .readWrite`: it admits every link holder.
- Whoever opens the link first takes the seat: show "X a rejoint" with one-tap removal.
- Swift trap: `oneTimeURL(for:)` is marked iOS/macOS 26; on 18/15 call the refined Objective-C method (below). Compiles; runtime on 18 **[?]**.
- `.readWrite` lets each person modify the other's records too. **[V]** Acceptable for two, but not tamper-proof.

**Identity.** Since iOS 26, participant names are withheld from apps lacking `com.apple.developer.icloud-extended-share-access` ([Apple engineer](https://developer.apple.com/forums/thread/788427)). **[V]** For names, don't request `InProcessShareOwnerParticipantInfo`: use an in-app display name, stored encrypted. **Corrected 2026-12-24:** the same entitlement is still required, with the single value `InProcessOneTimeLinks`: without it, adding a one-time seat to a share stops the app on macOS 27 (seen, SIGTRAP) and presumably iOS 26+. [Apple's reference](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.icloud-extended-share-access) lists it for one-time links. It replaces the iCloud name in our UI only. What Apple's invitation screen displays is outside our control: **[?]**, warn the user.

**Metadata.** Each side can technically read record creation/modification dates, hence roughly when a goal was reached. Never display them; mention them in the privacy text. Absence of a day is also visible: show "rien", never "manqué".

| Type | Record name | Fields |
|---|---|---|
| `DuoDay` | `day-<owner\|guest>-2026-12-23` | `day` String |
| `DuoProfile` | `profile-<role>` | `name` (encrypted), `left` Int |
| `DuoCheersOwner`, `DuoCheersGuest` | `cheers-<role>` | `sentAt` Date |

Publish from the linking date only; each author deletes own days older than 35 days. The cheers record is **updated, never deleted**: zone subscriptions fire on any change. **[V]**

## 2. Inviting and accepting

| Option | Verdict |
|---|---|
| `ShareLink(item: url)`, plus "Copier le lien" | **Choose.** Same code on both platforms, no participant management UI |
| `CKShareTransferRepresentation` | System collaboration UI; can add people, change access |
| `UICloudSharingController` | iOS only; same problem |
| `NSSharingService(.cloudSharing)` | Mac only; own popover over our transient one |

The Mac popover is `.transient` **[R]** and may close when the share menu opens **[?]**; "Copier le lien" avoids the issue.

**Programmatic acceptance** (`shareMetadata(for:)` then `accept`) is "fully supported" for zone-wide shares ([Apple engineer](https://developer.apple.com/forums/thread/822913)). **[V]** Hence "Coller une invitation" is the fallback for every case below.

- Add `CKSharingSupported = true` to **both** Info.plists. Missing today. **[V][R]**
- **iPhone:** SwiftUI is scene-based, so the callback goes to a scene delegate; cold launch delivers it in `connectionOptions.cloudKitShareMetadata`. **[V]** No scene delegate exists today **[R]**.
- **Mac:** `application(_:userDidAcceptCloudKitShareWith:)` on the existing AppDelegate. **[V]** Open a window or popover to confirm. Browser-opened links are reported to stall on iCloud.com. **[F]**
- **App not installed:** tapping leads to the App Store, but the invitation is *not* delivered at first launch; it must be tapped again ([report](https://developer.apple.com/forums/thread/813055)). **[F]** Message text: "1. Installe l'app. 2. Reviens toucher ce lien."
- **App only on Mac:** open the link on the Mac or paste it.
- Before accepting: refuse if role is `.owner` or already linked; delete our own *pending* zone first (crossed invitations).

## 3. Reading and writing

**Plain operations**, because:
1. Under about 80 tiny records; a full read without change token needs no local sync state.
2. State is derived from the server: no zone = no link. Reinstalling or adding a Mac just works.
3. An engine adopts any existing `CKDatabaseSubscription` it finds in its database. **[V]** Ours is a visible alert in the shared database: a second engine could adopt it. `subscriptionID` can prevent that, but it is needless risk.
4. One engine per database in production **[V]**, so the owner side would have to go through the journal's engine anyway.

Offline: good days are reconciled (computed minus published) at launch, foreground and goal reached. A failed toast says so; no queue. Delete a day only from the device that published it.

**Effect on the existing engine [R]:**
- `EngineBridge` has no `nextFetchChangesOptions`: it fetches **every** private zone, `Duo` included.
- `translate(.fetchedRecordZoneChanges)` does not filter by zone. `receive()` would cache system fields for Duo records and the share, polluting `knownRecordNames`; deleted Duo days would be requeued, then dropped because the provider returns nil. `decode` ignores unknown types, so **no journal corruption**.
- Zone deletions are already filtered on `RecordCodec.zoneID`: deleting/recreating `Duo` cannot trigger a journal reset.
- **Required first commit:** restrict scope *and* filter records by zone. Add tests.

```swift
func nextFetchChangesOptions(_ context: CKSyncEngine.FetchChangesContext,
                             syncEngine: CKSyncEngine) async -> CKSyncEngine.FetchChangesOptions {
    var options = context.options
    options.scope = .zoneIDs([RecordCodec.zoneID])
    return options
}
// translate: keep only recordID.zoneID == RecordCodec.zoneID
```

Never write an "orphan zone cleanup": thread 822913 traced its lost zones to exactly that.

## 4. Toast notification

- Shared database: only `CKDatabaseSubscription`, no query or zone subscriptions. **[V]** It has a `recordType` filter **[V]**; combined with a visible alert there: **[?]**, the main spike.
- Owner side: `CKRecordZoneSubscription` with `recordType`. No predicate, so no index.
- `DuoDay` writes match neither filter: no alert.
- Apple excludes only the *device* that made the change **[V]**: the sender's Mac would ring for their iPhone's toast. One type per author solves this.
- **Leave `shouldSendContentAvailable` false.** When true, CloudKit pushes are not delivered after a force-quit ([QA1917](https://developer.apple.com/library/archive/qa/qa1917/_index.html)). **[V]** Alert-only should therefore survive it; confirm on device **[?]**.
- Silent push + local notification: rejected. Low priority, throttled, no guarantee. **[V]**
- Text: each recipient saves their *own* subscription, so the partner's name could be baked into `alertBody`. **Rejected 2026-12-24:** iCloud stores that text unencrypted; the alert never carries a name. `alertLocalizationKey` handles mixed-language devices but, without args, no name. Args on database subscriptions: **[?]**.
- Pushes may be coalesced: no counter; suggest one toast a day.
- Mac: registration and the push entitlement exist **[R]**; same subscription. Delivery with the app quit **[?]**. iPhone and Mac both ring.
- Needs notification permission; otherwise show the toast at next opening.

## 5. Ending

| Event | Other side sees | Action |
|---|---|---|
| Owner leaves: delete zone | Zone gone from `allRecordZones()`; `zoneNotFound` on direct access | "Vous n'êtes plus à deux", clear cache |
| Guest leaves: delete own days, set `left`, then delete share record from shared DB (removes only them **[V]**) | `left == 1`; the seat may return to `pending` and the old link readmit them **[F]** | Owner's app deletes the zone |
| Owner erases app data in iCloud settings | Owner: `userDeletedZone`/`purged`; guest as row 1 **[?]** | Do not recreate |
| Sign-out | Local: `notAuthenticated` / `.noAccount` | Clear cache; touch nothing on the server |
| Account switch | — | On `CKAccountChanged`, compare user ID, clear cache, look for a link again |
| Owner storage full | Guest gets `quotaExceeded` **[V]** | "Pas envoyé" |

Conclude "ended" only when `allRecordZones()` **succeeds** without `Duo`, never from a network error. If the guest leaves offline, keep the request and retry. The guest's profile and cheers records remain until the owner's app next opens.

## 6. Production, entitlements, review

1. In Development, run every write and save **both** subscriptions, then "Deploy Schema Changes". Schema and indexes are copied, not records. **[V]** Four record types, no custom index. Encryption cannot be added to an existing field **[V]**: get `name` right first.
2. TestFlight/App Store and the DMG use Production; a debug build cannot link with them.
3. Present **[R]**: CloudKit, container, push (both), `remote-notification` + `fetch` (iPhone), production settings in the DMG. **Missing:** `CKSharingSupported`, scene delegate, Mac callback. **New entitlement** (corrected 2026-12-24): `com.apple.developer.icloud-extended-share-access` = [`InProcessOneTimeLinks`], to enable on the App ID shared by both apps, then new provisioning profiles, Developer ID included. No approval request, all distribution types.
4. Keep `AppSync.gate` in front of `CKContainer`, as today.

**App Review.** Guideline 5.1.3(ii) forbids storing "personal health information in iCloud". **[V]** Already relevant to journal sync; sharing makes it more visible. Never derive "bonne journée" from data read in Health; explicit consent screen before linking. 4.5.4: push optional, nothing sensitive: use "Santé !", no hydration status. 1.2: the only free text is the name; cap at 30 characters, one-tap leave. Update the privacy policy. Reviewers need two accounts: attach a video.

## 7. Testing

**One person, two accounts:** iPhone on account A; a second macOS user session on account B. Paste the link to skip Messages. A second real iPhone is needed for "not installed" and force-quit.

**Spike before any UI (gate):** (a) one-time link on iOS 18 and 26+; a third account refused; (b) filtered visible alert, guest side; (c) `DuoDay` silent; (d) force-quit iPhone, quit Mac; (e) sender's other device silent; (f) cold launch and pasted link; (g) each departure; (h) all again in Production.
If (b) fails: silent push + local notification, with no delivery promise.

**Unit tests** behind `DuoTransport`: `reduce(records, role, guestIn)`, reconciliation, crossed invitations, departure vs network error, account change, 35-day pruning, no alert type for days, engine zone filter. `CKShare` participants cannot be faked: pass `guestIn` as a Bool.

## Skeleton

```swift
protocol DuoTransport: Sendable {
    func createInvitation() async throws -> URL
    func accept(link: URL) async throws
    func snapshot() async throws -> DuoSnapshot?      // nil = no link
    func publish(goodDays: Set<String>, removing: Set<String>, name: String) async throws
    func sendCheers() async throws
    func leave() async throws
}

// Invitation
_ = try await db.save(CKRecordZone(zoneID: ownZone))
let share = CKShare(recordZoneID: ownZone)
share.publicPermission = .none
let seat = CKShare.Participant.oneTimeURLParticipant()
seat.permission = .readWrite
share.addParticipant(seat)
// save, then on the *saved* share:
static func oneTimeURL(_ share: CKShare, _ seat: CKShare.Participant) -> URL? {
    if #available(iOS 26, macOS 26, *) { return share.oneTimeURL(for: seat.participantID) }
    return share.__oneTimeURL(forParticipantID: seat.__participantID)
}

// Toast: same record, overwritten
let r = CKRecord(recordType: role.cheersType, recordID: cheersID)
r["sentAt"] = Date()
_ = try await db.modifyRecords(saving: [r], deleting: [], savePolicy: .allKeys)

// Subscription to the *other* author's type
let sub = CKDatabaseSubscription(subscriptionID: "duo-cheers-shared")   // guest
sub.recordType = role.other.cheersType
let info = CKSubscription.NotificationInfo()
info.title = "Santé !"; info.alertBody = body; info.soundName = "default"
sub.notificationInfo = info

// iPhone
func application(_ app: UIApplication, configurationForConnecting session: UISceneSession,
                 options: UIScene.ConnectionOptions) -> UISceneConfiguration {
    let c = UISceneConfiguration(name: nil, sessionRole: session.role)
    c.delegateClass = ShareSceneDelegate.self   // willConnectTo + userDidAcceptCloudKitShareWith
    return c
}
```

Other sources: [Shared Records](https://developer.apple.com/documentation/cloudkit/shared-records), [schema deployment](https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema), [background pushes](https://developer.apple.com/documentation/usernotifications/pushing-background-updates-to-your-app), [App Review](https://developer.apple.com/app-store/review/guidelines/), [participant pending after leaving](https://github.com/afollestad/Markneat/issues/7).
