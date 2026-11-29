# EduMoon Team Portal - Handoff

Read this first in any new chat about the portal. It explains what the portal is, how it is built, the rules for working on it, and where things stand. Last updated 29 November 2026, version v12.

## 1. What it is

A members-only website where Vikas Kapuganti (EduMoon co-founder and CEO) tracks:

- **The paid team:** Sruthi (Instagram), Hardik (video editor) and Spandana (college outreach and shoots). They get tasks and do daily check-ins.
- **The Student Leads** (campus ambassadors). They log the events they host, earn points and appear on a leaderboard.
- **Aparna**, who co-manages with Vikas.

**Links**

- Live site: https://edumoonprojects.github.io/team/
- Code: GitHub repo `edumoonprojects/team`. Vikas's personal account `vikaskapuganti` is a collaborator.
- Database and logins: Supabase project "edumoon-team", URL https://ssqegncvjascfcdjylin.supabase.co

## 2. Rules for working on it

These are Vikas's standing rules:

1. **Plan first.** Discuss and agree the plan, and write no code until Vikas says "build".
2. **Every update ships as two zips:**
   - a small update zip with only the changed files, which he uploads to GitHub;
   - a full backup zip, which he keeps on his laptop.
3. **No emojis** anywhere in the portal.
4. **SQL files must contain no quote marks at all.** Mac copy and paste broke quotes once, so use `$q$text$q$` dollar quoting.
5. **SQL that edits events must pause the `events_guard` trigger.** Wrap the edit in `begin; alter table public.events disable trigger events_guard; ... enable ...; commit;`. Without that, the SQL Editor fails with "Not signed in".
6. **Do not touch the Chapters website** (`edumoonprojects/chapters`) from portal work. It is a separate project and is updated manually.
7. **Keep people's email addresses out of GitHub** and out of this file.
8. **Explain steps simply.** Vikas is a beginner coder.

## 3. How it is built

- **Front end:** a plain HTML, CSS and JavaScript single-page app with no build step. It is hosted on GitHub Pages and uses hash routes such as `#/home`, `#/person/<id>` and `#/events`.
  - `index.html` loads the files with a cache number, `?v=12`. Bump this number on every update so phones get the new files.
  - `assets/app.js` is the whole app (about 2,500 lines).
  - `assets/style.css` is the theme.
  - `assets/config.js` holds the Supabase URL and publishable key. That key is meant to be public.
  - `assets/photos/*.jpg` are 320px square profile photos. `app.js` loads them with `?v=2`; bump this when a photo is replaced.
  - `assets/logo.png` is the EduMoon logo.
- **Supabase:**
  - Logins use email and password. There is no signup.
  - On login, `claim_profile()` links the account to the row in `profiles` with the same email, but only if that row is not already linked (`user_id` is null).
  - Row level security and guard triggers decide who can see and change what.
- **Look:** a Gen Z neo-brutalist style.
  - Font: Space Grotesk.
  - Colours: violet #6C47FF, lime #C4F23A, pink #FF7AC6, peach and sky.
  - Thick ink borders with hard shadows.

### SQL files (in `setup/`, already run in this order)

1. `setup.sql`: people, tasks, comments, check-ins, off days, rules, and 15 people seeded.
2. `upgrade-2.sql`: point rules, events, recruits, plans, ideas, short names.
3. `import-events-nov-v2.sql`: 14 past events imported. The older `import-events-nov.sql` is the broken first try; ignore it.
4. `upgrade-3.sql`: photo column, photos, and the December plans.
5. `upgrade-4.sql`: lets admins edit any check-in, and removes the streak rule.
6. `upgrade-5.sql`: renames Sultana's event to "Copycat".
7. `upgrade-6.sql`: photos for Sruthi and Spandana.
8. `upgrade-7.sql`: content calendar tables and rules, and lets the paid team give tasks to Aparna.
9. `upgrade-8.sql`: removes approval from the content calendar. Anyone of the five can add, edit, mark posted or delete.

The next database change should be `upgrade-9.sql`.

## 4. People and who sees what

Roles are flags on `profiles`: `is_admin`, `is_team`, `is_student_lead`, `is_sl_head`, `is_private` and `active`, plus `short_name` and `photo`.

| Person | Role | Visibility |
|---|---|---|
| Vikas | Admin, private | Nobody sees his page. |
| Aparna | Admin, not team | Only Vikas sees and approves her work. |
| Sruthi, Hardik, Spandana | Paid team | They see each other's tasks. Admins approve their work. |
| Srivalli | Student Lead Head | Sees and verifies Student Leads' check-ins. Cannot approve events. |
| Student Leads | Student Leads | Each sees only their own work, plus the leaderboard and events. |

Student Leads include Pothula Harshita, Raga Harshitha, Sultana, Sofiya, Sundar, Maheswari, Venkat, Hasini and Chetana.

- **Events** are approved by admins only, meaning Vikas or Aparna.
- **Assigning tasks:** Sruthi, Hardik and Spandana can give tasks to each other and to Aparna, from Home or the Team page. They can follow the tasks they gave Aparna ("Tasks you gave" on Home), but cannot open her page.
- **Content calendar:** only Vikas, Aparna, Sruthi, Hardik and Spandana can see or edit it (`am_content()` in SQL, `amContent()` in app.js). Srivalli and the Student Leads cannot see it.
- **Adding a person:**
  1. Create them on the Admin page, or in `profiles`, with their email.
  2. In Supabase, go to Authentication, then Users, then Add user. Enter the same email and a password, and tick Auto Confirm.
  3. Send them the site link and their password on WhatsApp.
- **Forgotten password:** in Supabase, open Authentication, then Users, then the person, and set a new password. People cannot change passwords themselves; that was removed on purpose in v10.
- **"Your account isn't added yet":** the email in `profiles` does not match the login email, or the profile is still linked to an old login. Fix it with:

  ```sql
  update public.profiles set email = $q$new@email$q$, user_id = null where name ilike $q$%Name%$q$;
  ```

  Then the person signs in again.
- **Still missing login emails:** Hasini and Chetana. Spandana, Hardik and Sruthi were sent in the private `add-emails-2.sql` (29 November). Check that their login accounts were created in Authentication > Users. Delete the old Aparna login (her previous Gmail) if it is still there.

## 5. Points

| Activity | Points |
|---|---|
| In-person event (EduMoon Circle) | 40 |
| EduMoon Poll | 30 |
| Virtual event | 25 |
| WhatsApp group activity | 10 |

- Collab events give full points to every Student Lead in the collab.
- Points are saved at approval time.
- Admins can edit the point values on the Admin page.
- Streaks were removed.

## 6. What the portal does (as of v10)

- **Home:** shows an urgency greeting with today's to-dos and your tasks, with a one-tap Done button.
  - **New for you:** alerts with a red number on Home for tasks given, approvals and items sent back. "Mark as seen" is saved per device.
  - Upcoming EduMoon plans, the top Student Leads and recent wins.
  - **Admins also see:**
    - **This week:** events, days worked, tasks done, overdue tasks, the most active people, and a "Not yet started" list of anyone with no activity for 5 or more days.
    - **Pending from the team:** filters for All, Overdue and Assigned by me. The Remind button opens WhatsApp with a prefilled message, or copies it.
- **My page / person page:** a colourful calendar of days worked, events and days off, plus tasks with comments.
- **Check-in:** a daily "what I did" entry, verified by an admin or by Srivalli for Student Leads. Admins can edit any check-in.
- **Approvals:** check-ins, tasks and events waiting for review. The menu shows a count.
- **Events:** Student Leads log events with type, title, link, college, attendees and collab partners.
  - Approved events have a **Share card** button.
  - Cards come in Story (1080x1920) or Square (1080x1080) size, with Share or Download.
  - Each card shows "Successfully hosted", the photo, the name, the college, the event, the number of students who joined and small points.
- **Leaderboard:**
  - This month or all time, with a podium.
  - "Top 3 of last month" with rank share cards.
  - Rankings show only leads with points; leads with 0 points appear under "Not yet started this month".
- **Calendar:** a whole-team calendar, for Vikas and Aparna only.
- **Team:** the people list.
- **Admin:**
  - people, with photo and short name
  - point rules
  - off days
  - Export for Chapters, which produces text to update the Chapters site by hand
- **Content:** the EduMoon content calendar, a shared planner for the five people above. There is no approval (removed in v12, at Vikas's request).
  - Month view with back and forward arrows. Each day box shows a tag per post, coloured by format, with the initials of who it is assigned to.
  - Tapping a day opens a pop-up with every post for that day: format, title, description, assigned to, added by, and one-tap Mark posted or Not suitable for Instagram, LinkedIn and YouTube. Empty days show "Assign now".
  - A "This week" list (Monday to Sunday) sits under the calendar, and the whole month can be shown as a list.
  - A tracker at the top shows posts fully posted per format against monthly targets (set by admins with Set targets) and counts per platform. A post counts as posted when no platform is waiting to upload.
  - Each post has date, format (reel, post, carousel, story, short, long video), title, description and script, files link and assigned to. It shows Added by, Last edited by, a full history (`content_history`, written by a database trigger) and comments. Duplicate copies a post one week later. "Share month wrap-up" makes a share card.
  - Home shows "Today's content" with the same one-tap buttons, plus tomorrow's posts.
  - The content calendar does NOT affect anyone's work calendar. Worked days come only from daily check-ins (and approved tasks, plus events for Student Leads). The old `status`, `approved_by` and related columns in `content_posts` are unused since v12.
- **Ideas board and plans:** suggestions with votes and replies, and EduMoon plans such as Innovation Challenge Season 4, Vibe Hackathon (December 2026) and Tech leads cohort (December 2026).
- **Removed on purpose:** Recruit (code fully removed in v11), streaks, the duplicate "Hosted an event" option on check-in, and password change.
- **v11 fixes:** the Team page "days this month" now counts approved check-ins, events, finished tasks and content; share cards prepare the picture before the tap so iPhone sharing works; Remind no longer says "copied" when WhatsApp opens; the idea upvote highlight on Home works for Student Leads.

## 7. Ideas not built yet

- Automatic sync of points and events to the Chapters website. This is on hold; Chapters stays manual for now.
- Vikas's personal life tracker (habits, fitness, coding), a separate app planned for later.

## 8. How to start a new chat

Attach the latest full backup zip, for example `edumoon-team-full-v10.zip`, together with this file. Then write something like:

> This is my EduMoon Team Portal. Read HANDOFF.md first and follow its rules. Here is what I want to change: ...
