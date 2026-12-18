# Procedure: general step (setup, release, Flynn's own steps)

- Do the numbered items in the step file in order.
- Inside this repo, act without asking (commit, push, PR, merge after CI, delete project files and branches; see `CLAUDE.md`). An item that changes something outside the repo (config files, other folders, accounts, the live site, TestFlight) or spends money needs Flynn's yes for that action. If the yes is not recorded in the step file or in `docs/sessions/STATE.md`, ask and end the step as blocked.
- Steps Flynn does himself (sign ins, accounts, purchases, device checks): coach one step per turn. Give where it runs (Terminal on the Mac, a website, the phone), the single command or click path, what he should see, and "reply with the output" (or "reply done" when the output shows private details). Never take keys, codes or passwords through the chat.
- Then `/end-step`.

## Release steps (ids ending in `-RL`)

1. On the phase branch with a clean tree: run the core tests, and the app tests too if code changed since the last full run in STATE. Check that the commits to be pushed hold no secrets, private emails, art drafts, video frames or anything under `build/` (the repo is public).
2. `git push -u origin <branch>`, then `gh pr create --base main` with a short summary, the test counts, what was not verified, and the pull request line the harness gives.
3. Wait for CI in the foreground: `gh pr checks <number> --watch` (Bash timeout 600000; run it again if it times out). Right after the PR opens it can say no checks are reported; wait a few seconds and run it again. Never end your turn while waiting: an unattended session ends with its turn. If CI fails, fix the cause on the branch and push again; never merge on red.
4. `gh pr merge <number> --merge --subject "<subject>"` (a merge commit, never a squash or rebase).
5. `git switch main && git pull --ff-only`, then delete the branch: `git branch -d <branch>` and `git push origin --delete <branch>`.
6. Run `/end-step` on `main`, after the merge: the log, ROADMAP and STATE commit is made on `main`, with `Branch: main` and `Last work commit:` set to the merge commit. This commit must come after the merge, because the launcher stops when the newest commit does not include STATE. Push it (`git push origin main`; `main` is not protected) and check that `main` equals `origin/main`.
