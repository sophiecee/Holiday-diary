# Holiday Diary

A small shared planner for school holidays. Two parents, two children, and one question: who is looking after whom, every half hour from 8:30 to 6, on every working day of the holidays?

It is a single HTML file, hosted on GitHub Pages, with a Supabase database behind it. Both parents use it from their own phones and see the same plan.

## What it does

**Plan**
- One card per holiday weekday, with a column for each child and a work row for each parent.
- Uncovered time shows in red. Days that are fully covered fold down to one line.
- Shows an amber warning when a parent is minding a child while down as working, or when one parent is on a nursery or camp run but the child is down as being with the other.
- Optional notes on each child's block, for the fun things.
- "Repeat on" copies a block to other days in the same week.
- A small "Recent changes" list shows who added, changed or removed what. It can be hidden on each phone.

**Glance**
- The whole holiday in one table, which can be saved as a PDF.

**Leave**
- For each week, which working hours each parent is spending on childcare, and whether that has been sorted.
- Planned hours against paid hours, including leave, bank holidays and evening or weekend work.

**Settings**
- Names, usual working days and hours, paid hours, and a change of working pattern from a future date.
- INSET days, days that aren't needed, and holiday periods.
- Export to a calendar file (.ics) for Google Calendar.

## Good to know

- **Usual hours** are worked out live and never saved onto a day. Entering anything other than a run on a day replaces them for that day.
- **Runs** are recognised by the words "run", "drop" or "pick up". "Nursery" means the second child and "camp" or "club" means the first. Both words, or neither, means both children.
- **Offline:** changes are kept on the phone and uploaded later. The label at the top right says "synced" when everything is saved.
- **If both parents edit the same block at once,** the last save wins.
- **Calendar export** is a one-off copy. Importing again should update existing events, but anything deleted here has to be deleted in the calendar by hand.

## Security

- The Supabase URL and publishable key in `index.html` are meant to be public. They don't give access to the data by themselves.
- Row level security is on for every table. Only signed-in users listed in `hol_members` can read or change anything.
- Never put the Supabase **secret** or **service_role** key in this repository.
- Never commit a copy of the SQL with real email addresses in it.

## Setting it up from scratch

1. In `holiday-diary-setup.sql`, replace the two placeholder emails with the parents' login emails. Both need to have accounts in Supabase already.
2. Run it in the Supabase SQL editor.
3. Put the project's URL and publishable key near the top of the script in `index.html`.
4. Upload `index.html` to a repository and turn on GitHub Pages (Settings > Pages > Deploy from a branch > main).
5. For email sign-in links, add the site's address in Supabase under Authentication > URL Configuration > Redirect URLs.
6. Open the site on each phone and choose "Add to Home screen".
7. Fill in Settings.

The setup file is only for a new database. An existing one is brought up to date with the numbered update files.

## Updating

1. Run any new SQL first.
2. Replace `index.html`.
3. Reload with a new number on the end of the address, such as `?v=12`, to avoid an old cached copy.
4. Check the version at the bottom of the page.

## Yearly jobs

- Add the new holiday periods in Settings. The built-in ones are for Essex, 2026-27, and summer stops at 31 August 2027.
- Add INSET days, which each school sets for itself.
- Add new bank holidays to `BANK_HOLS` in `index.html`. The list currently ends in August 2027.

## Database tables

| Table | Holds |
| --- | --- |
| `hol_members` | Who is allowed in |
| `hol_blocks` | Every block: children's cover and parents' work |
| `hol_days` | INSET days, and days marked as not needed |
| `hol_settings` | Names, working patterns and holiday periods |
| `hol_leave` | "Sorted" ticks and evening or weekend hours |
| `hol_log` | Recent changes, kept for 60 days |
