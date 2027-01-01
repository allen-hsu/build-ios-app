# The project and xcodebuild

## Why it is made this way

- **Synced folders.** `App`, `Core`, `Tests` and `UITests` are `PBXFileSystemSynchronizedRootGroup`. A new file is in the project the moment it is saved. Never write a file list by hand. Everything in the four folders is compiled or copied, so `Info.plist`, `README` and scripts live outside: an `Info.plist` inside `App/` ends in "Multiple commands produce".
- **`Core/` is compiled twice.** The app compiles the files itself, and `Package.swift` offers the same files to `swift test` on the Mac. So there is no module, no `import Core` in the app and no `public`. In `CoreTests` write `@testable import Core`. A file that `Core` reads (a table, a map) goes into `App/` for the app; let the function take the data as an argument, and let the test read the file by its path (`#filePath`).
- **`Support/App.xcconfig`** holds name, identifier, team and version. Nothing repeats them.
- **Swift 5 mode, iOS 17.** Enough for every one of our apps. In this mode a bare regex between slashes does not compile, write `#/…/#`. If the person or another skill wants Swift 6, change `SWIFT_VERSION` in `new_project.py` at the beginning, not at the end.
- **Permissions and other keys** go into `Support/Info.plist` (camera, photos, location, each with a sentence that says what for). Entitlements: write `Support/<Name>.entitlements` and run `new_project.py` again, it finds the file. A free Apple Account cannot sign iCloud, push or App Groups, so give the person a way to run without them.
- **A widget or another target** is easier to add in Xcode (File, New, Target). If it must be done by script, follow the pattern of `kinds` in `new_project.py`; the widget reads what the app writes only through an App Group.

Run `new_project.py` again after the first translations: it tells the project which languages the catalogue holds.

## xcodebuild and the simulator

- **Choose the simulator by its number,** never by name and never `booted`. Names repeat, and several can run. `ios.sh device <number>` chooses one and remembers it. Do not erase, rename or shut down a simulator you did not start.
- **One at a time.** Two builds or tests on one Mac make each other's app starts so slow that tests fail for no reason. `ios.sh` waits for a lock file. If other people or agents work on the same Mac, agree on one file and set `IOS_LOCK`.
- **Groups of tests, 2 to 7 minutes each.** One run put everything into one go, hit the limit after 40 minutes and had no result at all. `ios.sh test` stops after eight minutes and says in which test it was. On a busy Mac that is about three screen tests in one go.
- **Build once, then `test-without-building`.** Do not start a build while a test runs: it swaps the app underneath.
- **A slow Mac looks like a hanging app.** An app start took 40 seconds under load, once 7 minutes. Look at the processor time of the app before you search for a bug: no processor time means it waits.
- **"App animations complete notification not received"** in the log: something moves for ever, and every single tap waits a minute for it. Stop endless animations when `TEST_BOX` is set.
- **"Multiple matching elements":** a sheet has a button with the same words as the page below. Use identifiers.
- **Never stop programs by name** (`pkill`, `killall`). Only by the number of a process you started.
- **Command lines:** zsh treats `$name:F…` as an instruction. Write `${name}`.
