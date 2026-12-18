# Code folder check — 9 Dec 2026

Checked every folder in `Akvega clients/Code`. "Done" = its work is merged into `main` (feature shipped).

## IronDost worktrees

| Folder | Branch | Status | Action |
|---|---|---|---|
| irondost-g14 | gemini/home-refresh | ✅ Done — shipped in PR #57 (customer 2.4.2) | 🧹 Removed |
| irondost-g15 | gemini/two-step-booking | ✅ Done — PR #57 | 🧹 Removed |
| irondost-g26 | feat/pad-g26 | ✅ Done — PR #58 (pay after delivery) | 🧹 Removed |
| irondost-g27 | feat/pad-g27 | ✅ Done — PR #58 | 🧹 Removed |
| irondost-g28 | feat/pad-api-g28 | ✅ Done — PR #58 | 🧹 Removed |
| irondost-g29 | feat/pad-g29 | ✅ Done — PR #58 | 🧹 Removed |
| Irondost/.claude/worktrees/release-2.2 (5.4 GB) | release/2.2 | ✅ Done — merged; only a Podfile.lock change left | 🧹 Removed |
| irondost-g11 | gemini/swagger-parser-2 | ⏳ Draft PR #55, "merge after 2.4.0 is live" | Keep |
| irondost-deps | deps/customer-majors | ⏳ 2 files changed, not committed, no PR | Keep — decide: finish or drop |
| Irondost (main checkout) | chore/fresh-start-orders-script | ⏳ 1 commit not pushed/PR'd | Keep |

Local branches already merged into main: ~50 (claude/wp*, fix/*, gemini/* done, worktree-agent-*, release/*) — 🧹 deleted (60 branches incl. squash-merged PR #57/#58 ones).
Untracked in repo root: `reports/`, `research_notes/`, `supabase/` — keep (decide whether to commit).

## PDF Academy worktrees

| Folder | Branch | Status | Action |
|---|---|---|---|
| ai-api, ai-worker, appfix, fix-ios-offers, g20, g21b, g23, g24, m10, m10-w0…w4, p1ui, uiaudit (16 folders, ~30 GB) | all merged into main | ✅ Done | 🧹 Removed 14 (g21b had only test-failure images, ai-api a local stand-in migration) |
| bf-worker | wave8/bf-worker | ⏳ 6 commits not in main | Keep |
| book-factory | wave8/book-factory | ⏳ 11 commits not in main | Keep |

## Other projects (not touched)

Vaishora, akvega, aura, cits-global, gemini-dashboard, kalyan-portfolio, kinzo, kryda — separate projects, own
checkouts. aura (8), kalyan-portfolio (17), kryda (2), Vaishora (2), kinzo (1) have uncommitted files.

## Result (9 Dec 2026)

- Removed 7 IronDost and 14 PDF Academy worktrees, 60 IronDost + 17 PDF Academy merged branches. ~11 GB freed.
- Kept, still done-but-in-use: **pdf-academy-m10-w2** and **pdf-academy-uiaudit** (merged, but dev servers were running in them — remove after stopping them).
- Kept, not finished: irondost-g11 (PR #55), irondost-deps, pdf-academy-bf-worker, pdf-academy-book-factory.
