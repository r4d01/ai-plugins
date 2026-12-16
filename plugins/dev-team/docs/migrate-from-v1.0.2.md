# Migrate a project from dev-team v1.0.2

Finish or merge the features you are still building first, if you can: the old branches use the
same `feature/` prefix as the new ones. If you park one, delete or rename its branch after the
migration.

Then paste this prompt into a normal Claude Code session in the project, not into a dev-team
agent: each of those may only write its own files. Everything happens on `feature/migrate-docs`.

```
Migrate this project's docs from the old dev-team workflow (v1.0.2) to the new one.

Rules
- Ask or show one thing at a time, about 15 lines at most. Never print whole files.
- Check facts against the code. Don't invent anything; ask if unsure.
- Change only documentation. Never push, merge, or delete branches or worktrees.

1. Check first
- The working tree must be clean and on main. If not, stop and tell me.
- List unmerged feature/* branches and their worktrees, with the state from
  docs/plans/<plan-id>/MEMORY.md or DONE.md on each branch. For each one, ask me:
  finish and merge it first, or park it as an idea. If I want to finish any, stop here.
- Then create the branch feature/migrate-docs.

2. Collect, before deleting anything
- From docs/PLAN.md: open features, done features, and decisions still in force.
- From docs/plans/*/DONE.md: follow-ups, and the changelog notes of features that are
  not in a release yet (compare with CHANGELOG.md and the latest v* tag).

3. Write the new docs, one at a time. Show me a short summary of what you keep, move
and cut, and write the file after my OK.
- docs/VISION.md: Problem, Users, Goals, Non-goals, Decisions.
  Aim for 40 lines, never over 80.
- docs/ARCHITECTURE.md: Overview, Tech stack, Components (one line each),
  Test commands (exact commands), Decisions. Aim for 80 lines, never over 160.
- docs/IDEAS.md: a flat list, one line per idea, most interesting first. Include open
  features, follow-ups, open questions and parked branches. Skip what is already built.
- CHANGELOG.md: put unreleased changes under "## Unreleased" at the top, in words users
  understand. Start breaking changes with "Breaking:". Keep earlier entries as they are.
- README.md: add or update "## What works today", one line per feature that really works
  in the code. Fix outdated install or usage text and links to the old docs. Keep the rest.

Each fact belongs in one document only. Decisions: only those still in force, one line
each with the reason, about 10 per file. Leave out what the code already shows.

4. Clean up
- Show me anything from the old docs that has no new home, and ask what to do with it.
- After my OK, git rm docs/PLAN.md and docs/plans/. Git history keeps them.
- Search the repository for references to the removed files and fix them in the docs.
  If code or scripts use them, only tell me.

5. Finish
- Show me the line count of each document before and after, and git diff --stat.
- After my OK, commit as "docs: migrate to the new dev-team workflow".
- Tell me how to review and merge the branch into main.
```
