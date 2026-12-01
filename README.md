# ci-workflow
local CI followup workflows

## Claude PR review

`.github/workflows/claude-review.yml` is a reusable review workflow (callers: `tn8or/homelab`, `tn8or/judge-engine`, ...). Per ready PR push it:

- reacts 👀 while it runs and 👍 when the review finished with no findings;
- writes the whole diff to a file the review must read first, then has it read the repo's AGENTS.md/CLAUDE.md and `docs/` for the touched paths, the surrounding code and its callers;
- posts inline findings as P0 (security, data loss, prod break), P1 (break in normal use, broken repo rule) or P2 (realistic edge case or race, going against the repo's own knowledge or tool best practice with a concrete consequence). Rounds after `full_rounds` skip P2 best-practice notes;
- records what it read and did in a ledger comment and the job summary.
