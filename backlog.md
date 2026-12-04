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

## 2. Small fixes

- **#73 A failed mail send is invisible** (finding 2026-12-04): the
  callers of `UserNotifier` ignore `Mailer.deliver`'s result, so the page
  says "you will receive instructions" and nothing is logged. Found when
  magic-link mails didn't arrive on prod (#74). How to make it visible
  (log, error mail, flash) is open. Bounce reports land in pan's mailbox
  (user, 2026-12-04): add a paragraph about them to the privacy page (both
  templates), like pan's in "Emails We Send".

- **#100 Users can delete their account** (user, 2026-12-04): today only an
  admin can (Backpex, the weighings go with it, #39), and the privacy page
  says "write us an email". How it should work is open. Update the privacy
  page's "Storage Periods" when it's built.
