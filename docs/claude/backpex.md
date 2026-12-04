# Backpex admin (#46)

Backpex 0.24.1, set up on 2026-12-04 (#17 step 3d). Its usage rules are in
`deps/backpex/usage-rules.md`; read the upgrade guides before bumping it
(0.x minors break APIs).

## Setup and the installer

- `mix backpex.install` needs `igniter` and `igniter_js` (both dev/test deps).
- Without a TTY the installer answers every prompt with yes. It doesn't see
  our daisyUI (git dep, `@plugin "daisyui/packages/bundle/daisyui"`), so it
  would run `npm i -D daisyui@5` in the project root and add a second
  `@plugin "daisyui"` with the default themes. Run it in a terminal and
  answer No to that prompt (#62).
- igniter_js reprints all of `assets/js/app.js` (semicolons, 4 spaces,
  blank lines gone). Restore the file and add only the import, the hooks and
  `backpexParams` (the installer leaves out `backpexParams`).
- The installer adds the `/admin` scope with only `:browser`. Our scope adds
  `require_authenticated_user`, `require_admin_user` and
  `on_mount {UserAuth, :require_admin}` (#5).

## Pitfalls found

- `Backpex.Fields.Number` renders `<input type="number">` without `step`,
  so browsers reject decimals such as 80.5. Decimal columns use
  `AkrasiaWeb.Admin.DecimalField` (Number plus a `step` option).
- `Backpex.Fields.BelongsTo` without `prompt:` has no empty option: the
  browser preselects the first user, and a form without a chosen user saves
  the weighing for that user. `WeighingLive` sets a prompt.
- Without `error_translator_function`, Backpex's fallback interpolates every
  error option and crashes on `unsafe_validate_unique`'s `fields: [:email]`.
  `config :backpex` points both translators to `AkrasiaWeb.CoreComponents`
  (`translate_backpex/1`, gettext domain "backpex" without translations, so
  the admin stays English; `translate_error/1`).
- `User.email_changeset/3` adds "did not change" when the email is
  unchanged, so `User.admin_changeset/3` validates the email with
  `validate_unique: false` and checks uniqueness itself.

## Tests

`test/akrasia_web/live/admin_live_test.exs` uses `Backpex.Testing`
(`path/5`, `submit_form/2`, `click_item_action/3`). `submit_form` returns
the view, not the HTML; to check validation errors, call
`form("#resource-form", change: ...) |> render_submit(%{"save-type" => "save"})`.
`admin_user_fixture/1` is in `AccountsFixtures`.
