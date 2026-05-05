# Code quality defaults

These apply to every project unless the project's own CLAUDE.md explicitly overrides them. Subagents and skills under `~/.claude/` reference *this* section as the source of truth.

- **Read before edit.** Open the file fully before changing it. Grep for existing utilities before writing a new one.
- **No new abstractions for one caller.** Three duplications before extracting. Inline beats premature wrapping.
- **No comments unless the *why* is non-obvious.** Never narrate the *what*. Don't reference the current task or PR ("added for X flow") — that rots.
- **One change per commit.** No drive-by refactors. If you spot something else, note it and stop.
- **No try/except that swallows.** No fallback branches for cases that can't happen. Trust internal code; validate only at system boundaries.
- **Tests hit real dependencies at boundaries.** Mock only what you don't own. No tautological tests.
- **Before claiming "done":** run the verification command and paste the output. Evidence before assertions.
- **Reversibility first.** Prefer non-destructive operations. For `rm -rf`, force-push, schema migrations — confirm before acting.
