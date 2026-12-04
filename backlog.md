# Backlog

Open work items and pending design decisions, kept here (rather than only in
Claude's per-machine memory) so they survive across computers. Only open work
belongs here: delete an item once it is done; reference knowledge goes into
CLAUDE.md.

The sections are in the suggested working order, and so are the items within each
section. All decisions below were made by the user on 2026-11-15 unless marked
otherwise.

---

## 1. Security problems

- **#58 Does nginx pass the client IP?** The rate limit (#33) reads
  `X-Real-IP` or the last `X-Forwarded-For` entry. If akrasia's nginx sets
  neither, all visitors share one limit (5 mails per 10 minutes). Check the
  nginx config on the server (user) and add `proxy_set_header X-Real-IP
  $remote_addr;` if missing.
- **#59 Password login has no rate limit.** #33 covers only requests that
  send mails. Password guessing on `/users/log-in` is not limited
  (finding 2026-11-15, user decides).
- **#60 Privacy page is not up to date** (finding 2026-11-15, user decides):
  it does not mention the client IP kept in memory for 10 minutes for the
  rate limit (#33), the theme choice in the browser's localStorage, or the
  login mails; it links to Twitter and uses `mailto://` (should be
  `mailto:`). The imprint has the same two links.

## 2. Small fixes

- **#72 Wrong comment in `config/prod.exs`** (finding 2026-12-04): it says
  prod runs with `mix phx.server`, but prod runs a release
  (`bin/akrasia start`).
- **#73 A failed mail send is invisible** (finding 2026-12-04): the
  callers of `UserNotifier` ignore `Mailer.deliver`'s result, so the page
  says "you will receive instructions" and nothing is logged. Found when
  magic-link mails didn't arrive on prod (#74). How to make it visible
  (log, error mail, flash) is open.

## 3. Languages

- **#28 German translations.** All UI texts are English gettext msgids since
  #17 (user: English first). Add the German translations and language
  switching like pan. Reference: `../pan/docs/claude/multilingual.md`.

## 4. Elsewhere

- **#31 The same bot filter for pan:** honeypot field + minimum fill-in time
  instead of the "42" question, as built in akrasia's
  `AkrasiaWeb.UserLive.Registration` (user: "later the same for pan").
