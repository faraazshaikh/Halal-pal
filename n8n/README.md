# Halal Pal - reports (n8n workflow)

The app sends crash reports and anonymous usage counts to this workflow on Halal Pal's own server. `halalpal-report.workflow.json` is a copy of the published workflow, and `code/` holds the code of its three Code nodes, so that changes can be read and tested.

| Part | What it does |
|---|---|
| Crash emails | Sends each crash report by email, at most 20 an hour |
| Usage counts | Adds the reports of a day to one row of the table, at most 300 different things |
| Weekly summary | Every Monday at 9, an email about the seven days before. No reports, no email |
| Delete counts older than 90 days | Runs with the weekly summary |

The numbers are in the data table `halalpal_counts`:

- `key` (text): `usage 2026-12-25` for a day, `crash 2026-12-25T07` for the crash emails of an hour (UTC)
- `total` (number): events of the day, or emails of the hour
- `counts` (text): JSON with one number for each thing counted

The row `before the table` holds the counts from before 25 December 2026.

Nothing else is stored: n8n keeps no copy of the reports, and the reports hold no name, account, location or barcode.

## To change it

1. Change the workflow in n8n, on a copy with another webhook path. Pin the two email nodes, so that a test sends nothing.
2. Try it with a normal report, a crash report, and the Monday trigger.
3. Make the same change in the real workflow and publish it.
4. Put the new code and the exported workflow in this folder, and run `node --test n8n/test_code.js`.

The app's address and key are in `packages/smooth_app/lib/helpers/halal_reporting.dart`. The key is public, it only keeps random traffic out. `ci/check_report_server.sh` asks before every build whether the server still answers.
