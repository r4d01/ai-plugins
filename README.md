# ai-plugins

Plugins for [Claude Code](https://code.claude.com/docs/en/plugins) and
[Codex](https://developers.openai.com/codex/plugins/build/). This repo is the `r4d01`
marketplace for both.

## Plugins

### dev-team

A workflow for one person's local development that takes a project from an idea to tagged
releases, one feature per branch.

| Agent | Does | Writes | Model (Claude / Codex) |
|---|---|---|---|
| `product-manager` | Brainstorms the product, researches alternatives | `docs/VISION.md` | opus / sol |
| `architect` | Tech stack, architecture and testing scopes | `docs/ARCHITECTURE.md` | opus / sol |
| `planner` | Prioritized, decoupled features; verifies merged ones | `docs/PLAN.md` | opus / sol |
| `developer` | Builds one feature: code, tests, docs, self-review, commits | code, docs, `docs/plans/<plan-id>/` on `feature/<plan-id>` | sonnet / terra |
| `release-manager` | Releases verified features | `CHANGELOG.md`, tag `vX.Y` | sonnet / terra |
| `devils-advocate` | Challenges a document or idea, proposes changes | nothing | opus / sol |
| `rubber-duck` | Listens and asks questions while you think | nothing | sonnet / terra |
| `guide` | Explains how the workflow works | nothing | sonnet / terra |
| `navigator` | Recaps where your project stands and what to do next | nothing | sonnet / terra |

Each file has one writer; if it needs a change, ask its owner. You start every agent, approve
document and release commits, review and merge every branch, and push. The developer commits on
its own branch without asking. No agent starts another, merges or pushes.

New here? Ask the `guide`. Coming back to a project? Ask the `navigator`: it tells you your
branch, uncommitted changes, current phase and next step.

#### Workflow

```
idea ─▶ product-manager ─▶ docs/VISION.md
     ─▶ architect       ─▶ docs/ARCHITECTURE.md
     ─▶ planner         ─▶ docs/PLAN.md
     ─▶ developer (one per feature) ─▶ you review and merge
     ─▶ planner verifies on main
     ─▶ release-manager ─▶ CHANGELOG.md + tag vX.Y ─▶ you push
```

1. **Vision, architecture, plan.** Each agent asks questions, edits its document in the working
   tree and commits it when you approve. A change cascades down this chain, driven by you. Run
   the `devils-advocate` on any document before approving it.
2. **Features.** Features with the same priority (`P1`, `P2`, ...) share no files, so their
   developers can run in parallel, each in its own git worktree. `MEMORY.md` lets a new session
   resume; `DONE.md` reports the result. Never merge a failed feature: give its report to the
   planner.
3. **Verification.** After merging, run the planner: it tests `main` and marks features done.
4. **Release.** The `release-manager` writes the changelog and creates the tag. You push.

Diagrams: [`plugins/dev-team/docs/`](plugins/dev-team/docs/) (PlantUML).

#### Hand-offs

| When this agent finishes... | ...it points you to |
|---|---|
| product-manager changed `docs/VISION.md` | architect |
| architect changed `docs/ARCHITECTURE.md` | planner |
| architect stopped on a missing or unclear vision | product-manager |
| planner changed `docs/PLAN.md` | a developer for each feature ready to start |
| planner marked features done | release-manager (optional) |
| planner stopped on a problem in the architecture or vision | architect (or product-manager) |
| developer finished a feature | your review and merge, then planner |
| developer's feature failed | planner, with the `DONE.md` report |
| release-manager released | you: push `main` and the tag |
| release-manager found `main` not ready | planner |
| devils-advocate finished a review | the owner of the reviewed document |
| rubber-duck reached a conclusion | the agent whose document it changes |

## Claude Code

Install:

```
/plugin marketplace add r4d01/ai-plugins
/plugin install dev-team@r4d01
```

Agents appear in `/agents` as `dev-team:<name>`. Ask for one by name and Claude runs it as a
subagent:

```
Use the product-manager agent: I want a CLI that syncs my dotfiles.
Continue the product-manager with my answers: ...
Use the developer agent: implement 014-user-login
```

Update through the `r4d01` marketplace in `/plugin`. If you have old copies of these agents in
`~/.claude/agents/`, delete them: they override the plugin's.

## Codex

Install:

```sh
codex plugin marketplace add r4d01/ai-plugins
```

Then install `dev-team` from the plugins directory, or enable it in `.codex/config.toml`:

```toml
[plugins."dev-team@r4d01"]
enabled = true
```

Codex plugins can't ship subagents, so each agent is a **skill** that runs in the current
conversation:

```
$product-manager I want a CLI that syncs my dotfiles.
$developer implement 014-user-login
```

For real subagents (own context and model), clone the repo, link its TOML files and ask for
them by name:

```sh
git clone https://github.com/r4d01/ai-plugins.git ~/.local/share/ai-plugins
mkdir -p ~/.codex/agents
ln -s ~/.local/share/ai-plugins/codex/dev-team/agents/*.toml ~/.codex/agents/
```

The links follow the clone: run `git -C ~/.local/share/ai-plugins pull` to update them.

```
Use the developer agent: implement 014-user-login
```

## Development

```
plugins.json                    marketplace metadata and version
models.json                     pinned Codex model IDs by family
plugins/<plugin>/plugin.json    plugin description and Codex category
plugins/dev-team/<agent>.yaml   one agent: name, description, behavior, claude/codexOptions
plugins/dev-team/docs/*.puml    workflow diagrams, not shipped
plugins/dev-team/shared/talking-to-user.md   text the generator adds to every agent
build/NN-generate-*.py        one per plugin, run in name order; 99- writes the marketplaces
build/common.py               shared helpers, not run
claude/ codex/ .claude-plugin/ .agents/   generated, never edit
```

The generated folders **are committed**: Claude Code and Codex install from them.

### Building

Edit the sources and run `./generate.sh` for an offline build. Needs `python3` with
PyYAML. Generation does not fetch, change versions, stage files, or commit.

Run `./run.sh` to clean and prepare a release, or `./publish.sh` to prepare one without
cleaning first. Publishing fetches `origin` when configured, so it needs network access.
Neither command pushes; review the resulting commit and push yourself. Once the release commit
is merged into `main`, run `./tag-release.sh` on `main` and push the tag it names.

| Script | Does |
|---|---|
| `./clean.sh` | Deletes `claude/`, `codex/`, `.claude-plugin/`, and the entire `.agents/` directory; all are generated. |
| `./generate.sh` | Builds from local sources, the current version, and pinned models. |
| `./publish.sh` | Fetches, sets the release version, builds, and offers a selected-file commit. |
| `./tag-release.sh` | Tags the current `main` with the version from `plugins.json` (`vX.Y.Z`), once it matches `origin/main`. |
| `./run.sh` | Waits 3 seconds (Ctrl+C to stop), then runs `clean.sh` and `publish.sh`. |

Publishing sets the version in `plugins.json` to the remote default branch's version plus
one patch level. Repeating it before pushing keeps the same version. Without a remote
version, it keeps the local version. A failed fetch stops publishing.

`publish.sh` and `run.sh` require `fzf` and stop before making changes if it is missing. Before staging, it opens a searchable file checklist
with every changed file selected. Use Tab to toggle, Ctrl-A to select all, Ctrl-D to clear,
and Enter to accept. Esc or accepting an empty selection cancels without staging. A final confirmation
lists the selected files before staging and creating a **new commit**. Unselected files,
including already staged changes, stay out of that commit. Renames list both paths; select
both to commit the complete rename. Selection is by file and includes its current contents.
Without a terminal, publishing builds but does not stage or commit.

The commit message uses only the selected non-generated files (including `plugins/`),
compared against local `HEAD`, or an empty tree for the first commit. Generated output is
excluded. An `fzf` menu lets you choose **Generate with Claude**, **Generate with Codex**,
or **Enter manually**. A failed or empty generation returns to the menu. Manual entry
supports multiple lines; finish with a line containing only `.`. The version prefix is
added automatically. Esc cancels the commit; selected files remain staged.
Claude uses haiku by default. Override models with `CLAUDE_COMMIT_MODEL` /
`CODEX_COMMIT_MODEL`.

### Models

`claudeOptions.model` uses a Claude alias (`opus`, `sonnet`). `codexOptions.model` uses a
family (`sol`, `terra`), resolved through the checked-in `models.json`. Update that mapping
explicitly when adopting a model; rebuilding the same sources does not resolve newer models
from the network.

### Adding a plugin

1. Create `plugins/<name>/plugin.json` with `description` and `codexCategory`.
2. Add its sources next to it.
3. Add `build/NN-generate-<name>.py` (with `NN` below 99) that writes
   `claude/<name>/.claude-plugin/plugin.json` and `codex/<name>/.codex-plugin/plugin.json`
   plus their contents; `build/00-generate-dev-team.py` is the example.
4. Run `./run.sh`. The marketplace step fails if a plugin's output is missing.

## License

[MIT](LICENSE)
