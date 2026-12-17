# iPhone release worksheet

## Candidate listing

**Name**  Elderwatch

**Subtitle**  Idle RPG & Tower Defence

**Category**  Games, Strategy and Role-Playing

**Keywords**  fantasy,offline,heroes,magic,quest,castle,dungeon,tactical,crafting,medieval,loot

**Description**

Every evening the road bells guide the lost home. Tonight something answers from beneath the hills.

Join the Brass Watch in a portrait tower defence RPG. Raise towers along winding roads, chill the front line and time your hero’s spell to save the gate. Choose a warden, ranger or seer. Change your talents between waves and turn the spoils of the road into new tactics.

Cross Thornvale, walk the ruins of Cinder Abbey and enter the Deep Choir. Earn flawless clears across nine watches or defend a road for as long as you can in an endless vigil.

Your guild mines ore or studies inscriptions while you're away. Play offline, with no ads, energy timers or in-app purchases. Progress is stored on your device.

**Reviewer notes**  No account or network is required. Choose a tower, then tap open ground beside the road. Tap Start wave. Tap a tower to upgrade it, change its aim or sell it. Tap the hero during combat to cast. Hold the gate through four waves to unlock the second road, Ranger and Storm. Delves open after each road's Night watch. The pause menu contains a field guide, sound, haptics, performance and privacy information. Heroes and equipment can be changed between waves. Victory or defeat opens the report. Choose the next road, replay or visit the Atlas. The third map unlocks endless play.

## Data handling copy for review

Elderwatch saves your progress, preferences and the time you last left the game locally on your device. It uses this information to restore play and calculate offline rewards. The game has no account, analytics service, ads or third-party tracking. It does not transmit this data to the developer. Deleting the app removes its on-device save. Device backups are controlled by your Apple settings. No cloud synchronisation is provided by the game.

## Local release review • 16 December 2026

Xcode 27.3 built the unsigned arm64 app for iOS 17 and later. The packaged Info.plist contains the iPhone family, portrait orientation, a generated launch screen and a dark appearance. The source icon is 1024 × 1024 without alpha. The compiled bundle includes the icon, local score, cues and privacy manifest. Both plists passed syntax checks. The manifest declares no tracking, tracking domains, collected data or required-reason APIs.

Source review and inspection of linked libraries found local file saves and bundled resources, with no network client, analytics, tracking, advertising or purchase integration. This review covers the app code and direct dependencies. It does not include packet capture or a final privacy report from a signed archive.

The pause menu contains local data-handling text. A published policy and links inside the app and in store metadata remain outstanding under [App Review Guideline 5.1.1(i)](https://developer.apple.com/app-store/review/guidelines/#data-collection-and-storage). The support site, signing identity and review metadata also remain open.

## TestFlight readiness • 17 December 2026

Ready in the project:

- Version 1.0.0, build 1, from `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION`. Raise the build number for each upload.
- iPhone only, portrait, iOS 17.0 minimum, arm64. Generated launch screen. Dark appearance. Strategy games category.
- `ITSAppUsesNonExemptEncryption` is NO, so no export-compliance question per build.
- Privacy manifest: no tracking, no collected data, no required-reason APIs. Rechecked against the code: no UserDefaults, file timestamps, disk space or boot time APIs.
- App icon is 1024 × 1024 without alpha. A signed Release archive builds without warnings, and the app is 12 MB.

Needs your account (not done, by design):

1. Join the Apple Developer Program. The current team `FLULF65XYA` is a personal team with 7-day profiles, which cannot distribute.
2. Sign in to Xcode › Settings › Accounts.
3. Create the app record for `com.mattcam.Elderwatch` in App Store Connect.
4. Archive with Product › Archive and choose Distribute App › TestFlight & App Store. Or run `xcodebuild archive` and `xcodebuild -exportArchive` with `method` app-store-connect.
5. Add internal testers. Fill in Test Information (what to test, contact email) and the privacy policy URL before external testing.

## Release gates

- Confirm the commercial name, artwork rights, developer identity, bundle identifier and age-rating questionnaire including fantasy violence. Decide storefronts, localisations, support contact and price. No external listing or paid product has been created.
- Publish operator-specific support and privacy pages. Include contact details, retention and deletion practices. Add the final policy link to the app’s privacy section and App Store Connect. The app currently includes offline privacy text only. Review [Apple’s privacy and review requirements](https://developer.apple.com/app-store/review/guidelines/) against the final binary, manifest and data disclosures.
- Configure a signing team and provisioning. Archive the Release scheme for iOS, validate with Organizer and distribute to TestFlight when authorised. The local unsigned build cannot be installed on a retail iPhone or submitted. Recheck [submission requirements](https://developer.apple.com/app-store/submitting/) at release time.
- Capture final screenshots on required iPhone display classes using [Apple’s current specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications). The included QA previews are for review.
- Playtest the oldest supported iPhone and a current Pro device. Measure CPU, GPU, frame pacing, memory, heat and energy in Instruments for an extended 2× vigil. Compare 30 fps against 60 fps. Verify idle suspension, Low Power Mode, silent switch, Bluetooth, audio interruptions, calls, lock, background kill, time-zone changes, full storage, corruption and upgrades from previous saves. Test touch sizes, VoiceOver order, large text, colour contrast and Reduce Motion. The fixed battle HUD caps Dynamic Type at Large and scrollable panels at Accessibility 2. Verify larger layouts, accessible placement and spoken order on device.
- Have new players finish a road and identify counters without coaching. Retune drop pacing and the final two tiers using real results. Check the mix with headphones and speakers, and assess longer music variety. Inspect each art edge, facing change and overlap in a crowded fight.
- Do a production readiness review after device and TestFlight testing. A successful local archive alone does not establish App Review acceptance, product-market fit or commercial viability.

