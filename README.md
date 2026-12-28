# Exam Planning

This is a public study tracker. The shared tracker data is stored in Supabase, not in GitHub or in the HTML file. The database is configured for public reads and authenticated, allow-listed edits, so anyone can view its subjects, progress, notes, and planner. Click a chapter name to expand or collapse its subchapters. Subchapters have the same progress and custom columns; chapter and subject completion includes the proportion of completed subchapters. The planner covers December 19, 2026 through January 26, 2027, shows five days at a time, and supports daily and range progress, Today navigation, task priorities, and filters. The stopwatch history remains local to each browser.

## Set up shared access

1. In the Supabase SQL Editor, run `supabase-setup.sql`.
2. In that SQL Editor, add the two editor email addresses (lowercase) to the allow-list:

   ```sql
   insert into public.shared_tracker_members (email)
   values ('your-email@example.com'), ('your-girlfriend@example.com')
   on conflict (email) do nothing;
   ```

3. Keep the Supabase project on its Free plan. In Authentication → URL Configuration, set the Site URL to `https://shijankhanal-spec.github.io/exam-planning/` and add that same URL to the redirect URLs.
4. Publish this repository with GitHub Pages from the `main` branch and `/ (root)`.
5. Open the published page, enter an allow-listed email, and request a sign-in link. Both editors use their own email link; nobody needs the database password.
6. Once signed in, choose **Import** and select your `exam-tracker-backup-2026-12-13.json` backup to seed the shared tracker.

The Supabase publishable key in `index.html` is intended for browser use. The database password and any Supabase secret/service-role key must never be added to this repository.
