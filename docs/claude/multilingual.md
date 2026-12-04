# English and German (#28)

Built on 2026-12-04, modelled on pan (`../pan/docs/claude/multilingual.md`).
The msgids are English; German is the only translation.

## Decisions (by the user)

- **#79 Choosing the locale:** the user's setting (`users.locale`), then the
  "locale" cookie, then Accept-Language ("de-AT" counts as "de"), then English.
  No URL prefix. Sign-up saves the page language as the setting. `nil` means
  not chosen yet; users from before #28 have nil.
- **#80 Switcher:** EN/DE in the navbar before the theme toggle. `POST /locale`
  sets the cookie (one year) and, when logged in, the setting, then the page
  reloads. No "Are you sure?".
- **#81 Admin (Backpex) is English only**, including its layout (our links in
  `layouts/admin.html.heex` are plain English, no switcher there). Unlike pan,
  the admin navigation doesn't follow the user's language.
- **#82 Mails go out in the page language.** All of them (login link,
  confirmation, email change) are sent from LiveViews, whose Gettext locale
  the on_mount hook sets; for logged-in users that is their setting. A mail
  sent outside a request (none so far) would have to set the locale itself,
  e.g. `Gettext.with_locale(AkrasiaWeb.Gettext, user.locale || "en", fn -> ... end)`.
- **#83 Imprint and privacy** are legal texts, not in gettext: German versions
  are separate templates (`imprint_de.html.heex`, `privacy_de.html.heex`),
  chosen by `PageController`. Every change goes into both languages. The
  German text was translated by Claude from the English one; the user checks
  the legal wording (TKG update in #60).
- **#84 Dates and numbers:** German shows `04.12.2026` and `82,5`; English
  stays with ISO dates (`2026-12-04`) and `82.5`. Form inputs are left to the
  browser. The chart uses ECharts' German locale (month names) and the same
  formats in the tooltip, the BMI axis and the target line.
- **#85 Gettext domains:** only `default` and `errors` (pan's split by phase is
  too much for ~110 texts).
- **German style** as in pan: formal "Sie", colon form for person nouns
  ("Benutzer:innen", "Freund:innen").
- **#87 Terms:** weighing = "Wägung" (user's choice over "Messung"), my
  weighings = "Meine Wägungen", theme = "Farbschema", magic link =
  "Anmeldelink", target BMI = "Ziel-BMI", body fat = "Körperfett", abdominal
  girth = "Bauchumfang".

## Code map

- `AkrasiaWeb.Locale` (`lib/akrasia_web/locale.ex`): plug in the browser
  pipeline after `fetch_current_scope_for_user` (sets the Gettext locale,
  assigns `:locale`, puts "locale" into the session); `on_mount` `:default`
  (reads the session) in every non-admin live_session, `:english` in the
  admin live_session.
- `AkrasiaWeb.LocaleController` (`POST /locale`), `Accounts.update_user_locale/2`,
  `User.locale_changeset/2`; `User.registration_changeset/3` casts `:locale`
  (validated against `Locale.locales/0`).
- `Layouts.language_toggle/1` + `assets/js/language_toggle.js` (listens on the
  document, no inline script because of the CSP).
- `AkrasiaWeb.Format` (`date/1`, `number/1`): display formats by Gettext locale.
  `assets/js/bmi_chart.js` has `formatDate`/`formatNumber` with the same rules;
  the hook gets the locale from `data-locale`.
- `root.html.heex` sets `<html lang>` from the Gettext locale.
- Tests: `test/akrasia_web/locale_test.exs`, `format_test.exs`,
  `assets/js/language_toggle.test.js`, `bmi_chart.test.js`.

## Gotchas

- With every text change: `mix gettext.extract --merge`, then fill the new
  entries in `priv/gettext/de/LC_MESSAGES/*.po` and clear "fuzzy" flags in both
  `en` and `de` (they are wrong guesses). `mix gettext.extract
  --check-up-to-date` must exit 0; shifted line numbers alone make it fail.
- Our own validation messages need `dgettext_noop("errors", "...")` (see
  `User`), or they aren't extracted and stay English; `translate_error`
  translates them when shown.
- A test checking a mail must match it specifically: `user_fixture` sends its
  own (English) confirmation mail in the test process first.
- In tests `<html>` gets a `phx-r` attribute: match `lang` with a regex.
- ECharts' `echarts/i18n/langDE-obj.js` is the import to use: plain data
  (UMD, bundles fine), registered by us with `echarts.registerLocale("DE", ...)`.
  `langDE.js` registers itself through `require('echarts/lib/echarts')`
  (CommonJS next to our ESM `echarts/core` import), and `echarts/lib/i18n`
  isn't in the package's exports. The tooltip's date header is set through
  `xAxis.axisPointer.label.formatter`.
