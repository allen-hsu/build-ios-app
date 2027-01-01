# The App Store

Read on Apple's pages on 1 January 2027. Rules change, so read the page before you rely on a line.

## What Apple turns down

From the [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/):

- **Copies (4.1, 4.3).** Another app with small changes, somebody else's name or icon, the same app under several identifiers. An app made from a template has to be sent in by the one whose content it is, and offer something of its own (4.2.6). If you started from a finished project, change what it does or whom it is for, not only the name.
- **A purchase without a way to restore it (3.1.1).** Also one that the reviewer cannot find or that does not work (2.1). Send it in with the first version and say in the notes where it is.
- **No privacy policy (5.1.1).** Needed on the App Store page **and** inside the app, also when the app collects nothing. The person has to publish one at an address of their own. Put the link into the settings and leave a clear place for the address.
- **Unfinished parts (2.1).** Placeholder texts, "coming soon", buttons without effect, crashes.
- **Pictures that do not show the app in use (2.3.3),** and prices or names of other products in name, subtitle or pictures (2.3.7). The name has at most 30 letters.
- **Permissions without a reason.** The sentence for camera, photos or location says what the app does with it. Ask when the person taps the thing that needs it, not at the start. The app works without a yes.

## The privacy file

`App/PrivacyInfo.xcprivacy` is needed as soon as the code uses certain parts of iOS. App Store Connect refuses the upload otherwise. The project starts with the first line; add what you use:

| Used | Category | Reason |
|---|---|---|
| `UserDefaults`, `@AppStorage` | `NSPrivacyAccessedAPICategoryUserDefaults` | `CA92.1`, with an App Group also `1C8F.1` |
| Date or size of files in the app's own folder | `NSPrivacyAccessedAPICategoryFileTimestamp` | `C617.1` |
| Date or size of files the person picked | the same | `3B52.1` |
| Free space, before writing | `NSPrivacyAccessedAPICategoryDiskSpace` | `E174.1` |
| Time since the phone was started | `NSPrivacyAccessedAPICategorySystemBootTime` | `35F9.1` |

"Collects no data" in App Store Connect is only true if nothing leaves the phone. The person's own iCloud and Apple's purchase do not count as collecting.

## Texts and pictures

- Name 30, subtitle 30, keywords 100, promotional text 170 letters. Keywords with commas and no spaces, no word that is already in the name or subtitle.
- iPhone pictures: Apple requires at least one at 1206 x 2622 or 1179 x 2556. The large ones, 1320 x 2868, are optional. Up to ten, PNG or JPEG, no transparency.
- iPhone Duo pictures (1398 x 2034 outside, 2007 x 2853 inside) are required from April 2027 for apps built with the iOS 27.1 SDK or newer.
- Take them with a test, from a box with believable entries of a whole month. The first try of ours had headlines that the picture did not show. Read the headline, look at the picture, and ask whether it is there.
- The description says what costs money.
- With `--ipad` the store wants iPad pictures, too, and somebody has to look at the app on an iPad. iPhone only is a fair choice for a first version.

## The way there, for the person

Join the Apple Developer Program. Sign the agreement for paid apps. Put name, identifier and team into `Support/App.xcconfig`. Make the app and its product in App Store Connect. In Xcode: Product, Archive, Distribute App. Try it on real phones with TestFlight first.
