# Dev tools (#52) and the Content-Security-Policy (#70)

Set up on 2026-12-04 (#17 step 3e), the same way as in pan.

## Tidewave

- `plug Tidewave` in the endpoint, dev only. `.mcp.json` (checked in) points
  Claude Code at `http://localhost:4000/tidewave/mcp`.
- pan's dev server uses port 4000 too, so only one of the two dev servers can
  run at a time with this URL (user's decision, #52a).
- MCP servers are loaded at session start: if the dev server wasn't running
  then, tidewave stays unavailable until a new Claude Code session.

## claude package and usage rules

- `.claude.exs` is a copy of pan's (#52b): hooks `compile` + `format` after
  tool use and on stop, `unused_deps` before git commits, the tidewave MCP
  server and the meta-agent subagent. `mix claude.install` generated
  `.claude/` from it (identical to pan's); run it again after changing
  `.claude.exs`. `.claude/settings.local.json` is personal, don't commit it.
- `mix claude.install` ends with an error: it calls `mix usage_rules.sync
  CLAUDE.md --all --link-to-folder deps`, which usage_rules 1.3 no longer
  accepts. Everything else is installed by then; run `mix usage_rules.sync`
  yourself.
- `mix usage_rules.sync` reads `usage_rules()` in `mix.exs` (#52c: igniter,
  claude, usage_rules, phoenix, sobelow, backpex) and writes links to
  `deps/*/usage-rules*.md` between the markers at the end of CLAUDE.md.

## Sobelow

- `.sobelow-conf` from pan: `ignore: ["Config.HTTPS"]` (TLS ends at nginx),
  `skip: true` (honours `.sobelow-skips`).
- `.sobelow-skips` holds one fingerprint: Config.CSP in the router's browser
  pipeline. Sobelow doesn't recognize our own CSP plug (same as in pan).
  The fingerprint can break when the router changes or sobelow is updated;
  then Config.CSP reappears. Check that the plug is still in the pipeline and
  re-mark it; don't blindly run `--mark-skip-all` over other findings.

## Content-Security-Policy

- `AkrasiaWeb.ContentSecurityPolicy` (browser pipeline) sets a policy with a
  per-request nonce in `conn.assigns.csp_nonce`, also given to LiveDashboard
  (`csp_nonce_assign_key`).
- Report-only in dev and test (Tidewave's toolbar loads scripts from
  tidewave.ai), enforced in prod by `config :akrasia, :csp_enforce, true` in
  `config/prod.exs` (as in pan). Revert: remove that line.
- No `'unsafe-eval'`, unlike pan (pan needs it for the Podlove player).
  `style-src 'unsafe-inline'` stays: LiveView, topbar, ECharts and Backpex
  set style attributes.
- New inline scripts need `nonce={@conn.assigns[:csp_nonce]}` or belong in
  `assets/js`. After a deploy, check the browser console on prod for CSP
  violations (diagram, admin, login by magic link).
