# ci-workflow
local CI followup workflows

## Claude PR review

`.github/workflows/claude-review.yml` is a reusable review workflow (callers: `tn8or/homelab`, `tn8or/judge-engine`, ...). It runs on the Claude subscription only: callers pass `CLAUDE_CODE_OAUTH_TOKEN` (from `claude setup-token`). `ANTHROPIC_API_KEY` is still accepted but ignored, because API credits can't pay for Claude Code (HOME-260). It runs on `ubuntu-latest` unless the caller passes `runner` (e.g. `${{ vars.FALCON_RUNNER }}` for self-hosted runners); with `container` (e.g. `debian:trixie`) the job runs in that image, installs `gh`, `jq`, `git` and friends from the distro, and hands the workspace back to the runner user at the end, so nothing is installed on the runner host. Per ready PR push it:

- reacts 👀 while it runs and 👍 only when the review finished with no findings and nothing in scope was left unchecked;
- reviews only files the PR itself changes (a follow-up round after merging `main` into the branch does not review what `main` brought in), and leaves out files whose whole change it already reviewed in other PRs, open or merged, as when PRs build on each other. After a rebase or another force push it compares with the base again, and leaves out files whose change in the PR is the same as when it was last reviewed. Those are named in the job summary;
- puts the diff in the prompt (up to 60 KB) or splits a larger one into part files of at most 1,000 lines / 30 KB that one Read returns whole (a part counts as read only when its last line was), then has it read the repo's AGENTS.md/CLAUDE.md and `docs/` for the touched paths, the surrounding code and its callers. It also gets the list of other open PRs, so it can look there before it calls something missing;
- reviews docs (README, `docs/`, other `*.md`) instead of ignoring them: changed docs are checked against the code and for contradictions with themselves, other docs and AGENTS.md/CLAUDE.md, and code changes are checked for doc lines they make wrong (documentation drift);
- has it write short notes per file in scope (what it opened, which cases it worked through: fresh host, re-run, two runs at once, failure halfway, ordering, upgrade). A file with no notes counts as not checked, so the review is reported as incomplete and gets no 👍. The notes are in the job summary, not on the PR;
- runs a second, independent pass in the first `second_pass_rounds` rounds (default 1), and in any full round over `small_lines` changed lines (default 40) where the first pass made fewer than `min_lookups` lookups (default 6: files opened, greps, `git log`/`show`/`grep`/`blame`). It gets the first pass's notes and findings and looks for what they missed (HOME-273, after a 16-second round on falconansible #635);
- posts findings inline as P0 (security, data loss, prod break), P1 (break in normal use, broken repo rule) or P2 (realistic edge case, ordering or race, changed behaviour with no test where the repo already tests that code, going against the repo's own knowledge or tool best practice with a concrete consequence). Rounds after `full_rounds` skip P2 best-practice notes. A fix that replaces the commented lines comes as a GitHub suggestion block. A finding on a line outside the PR diff, or one the inline comment API refuses, goes into one PR comment instead, with the lines it is about quoted, and still counts in the verdict;
- resolves its own earlier threads once the code fixes them. That needs `contents: write`, which callers don't grant to a job that reads untrusted PR content, so it usually replies "Fixed in `<sha>`" in the thread instead, once, for a human to resolve;
- records what it read and did (passes, lookups, turns) in a ledger comment (a new one per round, the old one is deleted, so it stands after the commits it covers) and the job summary (the job log lists every tool call, paths only), including what it skipped: files dropped by `ignore_regex` (images, fonts, lock files, Xcode asset catalogs), files already reviewed in other PRs or before a rebase, files whose diff it did not read, hitting the turn limit, anything the review itself says it could not check (not that it can't run tests, which is CI's job), and P2 best-practice notes in follow-up rounds. "Nothing skipped." is said out loud, so a quiet review can't pass for a complete one.

## Checks and versions

`check.yml` runs actionlint (with shellcheck) on every PR and on `main`, and releases from `main`.

Releases are tags: `vX.Y.Z` stays put, `v1` moves to the newest one. A caller picks what it follows:

- `@v1`: gets a change when it is released.
- `@<commit> # vX.Y.Z`: gets it when Renovate's PR is merged (needed where actions must be pinned, as in `WeAreFalcon/agent-kit`).
- `@main`: gets every merge at once, before any check has run.

Releases happen by themselves: when a merge to `main` changes `claude-review.yml` and actionlint passes, `scripts/release.sh` tags the next patch version and moves `v1`. For a minor or major version, push that tag (e.g. `v1.1.0`) on `main` by hand and re-run the `release` job, which moves the major tag.
