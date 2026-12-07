# ci-workflow
local CI followup workflows

## Claude PR review

`.github/workflows/claude-review.yml` is a reusable review workflow (callers: `tn8or/homelab`, `tn8or/judge-engine`, ...). It runs on the Claude subscription only: callers pass `CLAUDE_CODE_OAUTH_TOKEN` (from `claude setup-token`). `ANTHROPIC_API_KEY` is still accepted but ignored, because API credits can't pay for Claude Code (HOME-260). Per ready PR push it:

- reacts 👀 while it runs and 👍 only when the review finished with no findings and nothing in scope was left unchecked;
- reviews only files the PR itself changes (a follow-up round after merging `main` into the branch does not review what `main` brought in);
- puts the diff in the prompt (up to 60 KB) or splits a larger one into part files of at most 1,500 lines / 60 KB that one Read returns whole, then has it read the repo's AGENTS.md/CLAUDE.md and `docs/` for the touched paths, the surrounding code and its callers;
- reviews docs (README, `docs/`, other `*.md`) instead of ignoring them: changed docs are checked against the code and for contradictions with themselves, other docs and AGENTS.md/CLAUDE.md, and code changes are checked for doc lines they make wrong (documentation drift);
- posts findings inline as P0 (security, data loss, prod break), P1 (break in normal use, broken repo rule) or P2 (realistic edge case or race, going against the repo's own knowledge or tool best practice with a concrete consequence). Rounds after `full_rounds` skip P2 best-practice notes. A fix that replaces the commented lines comes as a GitHub suggestion block. A finding on a line outside the PR diff, or one the inline comment API refuses, goes into one PR comment instead, with the lines it is about quoted, and still counts in the verdict;
- resolves its own earlier threads once the code fixes them. That needs `contents: write`, which callers don't grant to a job that reads untrusted PR content, so it usually replies "Fixed in `<sha>`" in the thread instead, once, for a human to resolve;
- records what it read and did in a ledger comment and the job summary (the job log lists every tool call, paths only), including what it skipped: files dropped by `ignore_regex`, files whose diff it did not read, hitting the turn limit, anything the review itself says it could not check, and P2 best-practice notes in follow-up rounds. "Nothing skipped." is said out loud, so a quiet review can't pass for a complete one.
