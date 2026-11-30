# EduMoon Team Portal

Members-only portal for EduMoon (owner: Vikas Kapuganti). Live at https://edumoonprojects.github.io/team/ from the GitHub repo `edumoonprojects/team`. Database and logins are on Supabase (project "edumoon-team").

Read `HANDOFF.md` for the full picture: who sees what, points, features, and the SQL history.

## Rules (always follow)

1. **Plan first. Never write or change code until Vikas says "build".** Until then, discuss and write the plan in plain words.
2. Vikas is a beginner coder. Explain steps simply, one at a time, and say exactly what to click or paste.
3. **No emojis** anywhere in the portal.
4. **SQL files must contain no quote marks at all.** Use `$q$text$q$` dollar quoting, and `$f$ ... $f$` for function bodies. Mac copy and paste breaks quotes.
5. SQL that edits `events` must pause the `events_guard` trigger inside `begin; ... commit;`.
6. Vikas runs all SQL himself in the Supabase SQL Editor. Never try to connect to the database. Never ask for or store the Supabase secret key or database password; only the public publishable key in `assets/config.js` belongs in the repo.
7. **Do not touch the Chapters website** (`edumoonprojects/chapters`). It is a separate project.
8. **Keep people's email addresses out of the repo.** Private email SQL files stay outside this folder.
9. After every change to `assets/app.js` or `assets/style.css`, bump the `?v=` number in `index.html` so phones load the new files. Bump the `?v=` on photo links in `app.js` when a photo is replaced.
10. Number new SQL files in order in `setup/` (the next one is `upgrade-9.sql`) and tell Vikas to run it before the code goes live.
11. Check work before saying it is done: `node --check assets/app.js` at least.
12. When a change is finished and Vikas approves, commit with a short clear message and push to `main`. GitHub Pages updates the live site in about a minute.
13. Keep `HANDOFF.md` up to date when features change.

## How the code is laid out

- `index.html`: loads the theme, Supabase, `assets/config.js` and `assets/app.js`.
- `assets/app.js`: the whole app (plain JavaScript, hash routes like `#/home`, `#/content`). No build step.
- `assets/style.css`: Gen Z neo-brutalist theme (Space Grotesk; violet, lime, pink, peach, sky; thick ink borders).
- `assets/photos/`: 320px square profile photos.
- `setup/`: SQL files, already run in order up to `upgrade-8.sql`.
