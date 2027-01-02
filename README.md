# Build an iPhone app with Claude Code, Codex or Cursor

Paste an idea or a plan. This skill builds the Xcode project, tests it in the simulator and looks at every screen.

![Four screens of a recipe converter built with this skill](screens.jpg)

*Built with it: an app that turns American cups into grams.*

## Install

```bash
npx skills add allen-hsu/build-ios-app
```

For Claude Code, Codex, Cursor, Antigravity and every coding agent that reads skills.

Or as a Claude Code plugin:

```text
/plugin marketplace add allen-hsu/build-ios-app
/plugin install build-ios-app@build-ios-app
```

You need a Mac with Xcode and an iOS simulator.

## Use

Say what you want:

> Build an iPhone app that turns American cups into grams for people who bake at home.

Or paste a whole plan. Three are free: [cross-stitch tracker](https://github.com/allen-hsu/ios-app-ideas/blob/main/prompts/cross-stitch-tracker.md), [aquarium log](https://github.com/allen-hsu/ios-app-ideas/blob/main/prompts/aquarium-log.md), [GPA calculator](https://github.com/allen-hsu/ios-app-ideas/blob/main/prompts/gpa-calculator.md).

Writing takes 15 to 30 minutes. With building and testing, count on one to two hours.

## What is a good prompt to build a whole iPhone app?

One that says who the app is for, what to build first, what to leave out and what it costs. [This free prompt](https://appopportunity.com/blog/claude-code-iphone-app-prompt?ref=github) built a bowling scorebook in 1 h 57 min, for $5.38 at API prices.

## Can I build an iPhone app on Windows?

Yes, with Expo in place of Xcode: [every command, step by step](https://appopportunity.com/blog/iphone-app-without-mac?ref=github). This skill needs a Mac.

## What you get

| In the project | What it is |
|---|---|
| `App/` | The screens, in SwiftUI |
| `Core/` | Rules and calculations, tested on your Mac in seconds |
| `Tests/`, `UITests/` | Tests that use the app like a person and take a picture of every screen |
| `App/Shop.swift` | A one-time purchase with restore and refund, and seven tests |
| `scripts/ios.sh` | One command each to check, build, test and look |

No XcodeGen, no packages. iOS 17 and later.

## What it catches

Six apps were built from pasted plans before this skill was written. These faults kept coming back, so it checks for them:

- A purchase test hangs and asks for an Apple Account.
- Half-typed values are gone after the app was closed.
- The tab bar or the keyboard covers the last button.
- Text buttons are 18 points high and hard to hit.
- The middle of a row does not answer a tap.
- Grey text on a coloured page cannot be read.
- "Copied to iCloud" appears on a phone that is not signed in.

## Commands

| Command | What it does | Time |
|---|---|---|
| `bash scripts/ios.sh check` | Finds compile errors | seconds |
| `bash scripts/ios.sh core` | Tests `Core/` on the Mac | seconds |
| `bash scripts/ios.sh build` | Builds the app and its tests | 1 to 3 min |
| `bash scripts/ios.sh test Class/method` | Runs tests in the simulator | minutes |
| `bash scripts/ios.sh sheet` | Puts the pictures side by side | seconds |
| `bash scripts/ios.sh strings ja` | Lists what has no translation | seconds |
| `bash scripts/ios.sh release` | Builds for a real iPhone | 1 to 3 min |

## Goes well with

- [SwiftUI Pro](https://github.com/twostraws/SwiftUI-Agent-Skill) or [SwiftUI Expert](https://github.com/AvdLee/SwiftUI-Agent-Skill) for current SwiftUI
- [App Store Connect CLI](https://github.com/rorkai/App-Store-Connect-CLI) for the upload

## No idea yet?

- [20 iPhone app ideas](https://github.com/allen-hsu/ios-app-ideas), each with a review that shows why people want it
- [Check your own idea](https://appopportunity.com/check?ref=github): see the bad reviews of every rival app

## Name and keywords

- [App name checker](https://appopportunity.com/app-name-checker?ref=github): App Store, .com and .app
- [App name generator](https://appopportunity.com/app-name-generator?ref=github): six names that no iPhone app has
- [App Store keyword tool](https://appopportunity.com/app-store-keyword-tool?ref=github): how hard a keyword is, easier ones, and the line to paste into App Store Connect

## License

[MIT](LICENSE)
