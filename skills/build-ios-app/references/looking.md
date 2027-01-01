# Using the app and looking at it

## Switches

`App/Testing.swift` reads environment variables, in debug builds only. Read `Testing.folder`, `Testing.defaults` and `Testing.now` in the app instead of the usual places, or the tests write into real entries and every test depends on today's date.

`open("diary", wipe: true, now: "2027-03-01 09:00")` starts with an empty box. `open("diary", now: "2027-04-02 08:00")` closes the app without a warning, a month passes, and everything has to be there. That is the most useful test there is. For things that take a year to enter, add a switch of your own that fills the box with believable entries.

Change nothing about the simulator itself. Language, region, text size and dark pages are given to the app at its start.

Taps that need care:

- After typing, the keyboard moves the page. Wait until the button stands still before you tap it.
- A tap puts the cursor where it lands. To add to a filled field, tap its right end, or the new words stand in the middle.
- A number field that is right-aligned is only as wide as its digits. Let a tap on the whole row put the cursor into it.
- A coloured background that reaches under the keyboard (`ignoresSafeArea`) belongs outside the button and is hidden from VoiceOver. Otherwise the centre of the button lies under a key, for the test and for VoiceOver.
- Camera, photos and location: `xcrun simctl addmedia`, `privacy … grant` and `location … set`, all with the number of the simulator. To let the app read text from a picture without the picker, add a switch that hands it a file.
- Text read from a photo gets fractions and small marks wrong: 1¼ became 14, and ½ became 1½. Read the picture several times at different sizes, compare, mark every number that differs, and ask whether the amount makes sense. Show the line of the photo beside the result.

## What to look for in the pictures

Read them as somebody who has never seen the app, one sheet after the other:

1. Which thing is the most important here? Is it the biggest?
2. Cut-off words, "…", numbers broken in two, a word that starts a line alone.
3. Two greys on one coloured ground. Yellow or light blue with white text.
4. The last row of a long page: is it above the tab bar?
5. A sentence that repeats what the page shows. A label nobody needs.
6. Empty, one entry, two hundred entries.
7. Largest text: does the page still scroll to its button? Are there words of two letters in a column?
8. The same page in dark. Colours that were chosen for white paper glow.

## Apple's own check

`audit("page")` prints what `performAccessibilityAudit` finds. It never fails the test, so read the lines.

- Tap areas and missing labels: always repair.
- Contrast: real for text on your colours. It also names switched-off buttons and text that lies behind the see-through tab bar; look at the picture before you believe it.
- "Cut off" is often a false alarm. The picture decides.
- It is not VoiceOver. Nobody has listened to the app. Say so in the report.

## Files that leave the app

Open every exported file with another program than the one that wrote it (`python3`, `unzip`, `plutil`). Read it back into an empty app, in every language. Put a comma, a quote, a line break and an empty field into the test entries. A cell that begins with `=`, `+`, `-` or `@` is run as a formula by spreadsheets, so write it as text. That Excel or Numbers shows it well was never tried here: say so.
