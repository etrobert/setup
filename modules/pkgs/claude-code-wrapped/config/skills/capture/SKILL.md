---
name: capture
description:
  Record items into Étienne's GTD (Getting Things Done) capture log on tower,
  and list or mark them processed. Use whenever he asks to capture something,
  add it to his inbox, or see or process captured items.
---

# Capture

The log is a SQLite database on tower, driven by `capture`:

- Add: `ssh tower capture add <<< 'text'`, one call per item.
- List unprocessed items: `ssh tower capture list`
- Mark processed: `ssh tower capture done <id>`

When adding:

- Write relative dates ("tonight", "tomorrow", "this week") with the absolute
  date in parentheses, so the item still reads right days later.
- Items often arrive dictated: ask about a garbled one rather than guess.

When asked to edit an item, change only that item, with `sqlite3` on
`~/.local/share/capture.db` on tower.
