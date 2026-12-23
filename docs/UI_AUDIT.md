# UI audit workflow

The initial report is in `test-results/ui-audit/review-2026-11-02.md`.

## Skills

Installed locally: better-interface, better-accessibility, better-layout, better-writing, better-typography, better-colors, better-ui, break and interface-review. These are developer tools under ~/.codex/skills, not application dependencies. New Codex sessions discover them automatically; this audit read their instructions explicitly.

- Use better-interface for a complete screen/flow review and one ranked report.
- Use break for one real component with synthetic fixtures; keep only scenarios accepted by its props. Do not fabricate loading/error/disabled states.
- Invoke interface-review explicitly for a release branch, PR or uncommitted-change review. It is not an automatic replacement for a complete flow audit.

## Run the existing stress page

```sh
EXPO_OFFLINE=1 npx expo start --web --port 8093
```

Open http://localhost:8093/ui-stress in one tab. Expo SQLite web has exclusive database ownership; close another same-origin app tab before reloading. The route redirects home in a production build. The page imports ReminderCard unchanged and never fetches or edits records. Keep the page until its review is complete.

The 11 cases cover 240/320/640px containers, typical and long text, an unbroken token, absent description/due metadata, Arabic/mixed direction, diacritics/emoji, overdue/completed props, large numeric values and optional Log action. Quantity is excluded because the component is a single card. Loading/error/disabled states are excluded because it has no such props. Empty titles are excluded from this run because normal reminder creation requires a title. Switch the application's real theme/language to review environment variations; do not simulate tokens in the harness. Tab through the controls to assess focus.

## Before a device release

Use a disposable simulator or test installation. Record OS, build, locale, appearance and font scale for each run.

1. Settings → custom currency: focus Symbol then Code, use Next/Done, scroll with keyboard open, cancel and reopen. Repeat for advance notice and notification time.
2. Lock/PIN recovery: verify visible inputs with keyboard open, cancel safely, reject mismatched/short PIN, handle failed/cancelled OS authentication and test a successful reset manually.
3. Backup: create plain/encrypted files, cancel every confirmation step, restore synthetic data by merge and replace, verify safety backup and inspect resulting record counts. Test wrong passwords and missing/corrupt files. Delete only disposable test files.
4. Expense/service: zero-cost defaults, long names/notes, validation, duplicate submit prevention, reminder log completion and error recovery.
5. Repeat critical screens in light/dark, English/Arabic, 320px width and enlarged text. Check safe areas, focused input visibility, actions, accessible names/states and measured contrast.

Run `npm run typecheck`, relevant Jest suites and release checks. Unit tests support the audit; they do not prove native keyboard, assistive technology or OS-auth behavior. Record each unexecuted case as Not verified rather than passed.
