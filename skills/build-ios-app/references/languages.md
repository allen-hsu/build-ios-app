# Languages and large text

## Texts

Write English in the code: `Text("Back to today")`, and `String(localized: "Back to today")` where a `String` is needed. After a build:

```
bash scripts/ios.sh strings                    # new texts into the catalogue
bash scripts/ios.sh strings zh-Hant ja         # the languages you want, lists all that is missing
bash scripts/ios.sh strings translations.json  # puts them in
```

`translations.json` is `{"Back to today": {"ja": "今日に戻る", "zh-Hant": "回到今天"}}`. The command compares the placeholders and names what is missing or wrong. It only knows the texts of the last build, so build first after you changed a sentence. Run `new_project.py` once more afterwards, so that the project knows the languages.

What went wrong:

- `Text(value)` with a `String` is **not** translated, and nobody warns you. The parameter of your own view must be `LocalizedStringKey` or `LocalizedStringResource`, not `String`.
- `String(localized: "\(a) of \(b)")` has the key `%@ of %@`. An expression with quotes inside the brackets gives a key nobody recognises. Work it out in a line before.
- Two placeholders change places in other languages: `%2$@ … %1$@`.
- English needs "1 day" and "2 days". Use `^[\(n) day](inflect: true)` or a plural in the catalogue. Chinese and Japanese do not.
- `Core/` returns values, not sentences. Let the screen make the sentence. In `swift test` there is no catalogue.
- Names the app looks up (ingredients, units, countries) are data, not interface texts. They need every language in their own table, with the words people really write.
- Numbers, dates and units follow the region of the phone, not its language. Read a typed number with its decimal sign: "1,5" is one and a half in Germany.
- Chinese and Japanese share signs that look different. Set the language of a picture that you draw yourself (`kCTLanguageAttributeName`), or Japanese comes out with Chinese signs.

Write every translation as somebody would say it on that button. Then look at the pictures of every page in every language, not at the file. Say in the report that no native speaker has read them.

## Large text

`open(…, large: true)` starts with the largest size there is. German and Japanese are longer than English, Chinese is shorter, so look at large text in the longest language.

- Two things side by side become two lines: `ViewThatFits` or `AnyLayout` with `dynamicTypeSize.isAccessibilitySize`.
- A fixed height cuts text off. Use `minHeight`.
- A grid that must stay a grid (a month, a keyboard) may stop growing: `.dynamicTypeSize(...DynamicTypeSize.xxxLarge)` on it, with the chosen thing in full size below.
- A bar with three words at the bottom needs signs or a menu at that size.
