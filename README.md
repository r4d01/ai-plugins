# ai-plugins

Plugins for [Claude Code](https://code.claude.com/docs/en/plugins) and
[Codex](https://developers.openai.com/codex/plugins/build/). This repo is the `r4d01`
marketplace for both.

## Plugins

### dev-team

A workflow for one person's local development: small features, short documents, and nothing on
`main` until a feature is finished.

| Agent | Does | Model (Claude / Codex) |
|---|---|---|
| `dev-lead` | Plans one feature as 2-5 tasks, parks other ideas, finishes the feature | opus / sol |
| `developer` | Builds one task, merges it into the feature branch after your OK | sonnet / terra |
| `product-manager` | Brainstorms the product's vision, to start a project or change its direction | opus / sol |
| `architect` | Decides the tech stack, components and test commands for the whole project | opus / sol |
| `release-manager` | Turns finished features into a version and a local tag | sonnet / terra |
| `devils-advocate` | Challenges a document or an idea, blockers first | opus / sol |
| `rubber-duck` | Listens and asks questions while you think | sonnet / terra |
| `workflow-guide` | Tells you where you are and what to run next, explains the workflow | sonnet / terra |

You start every agent, approve documents section by section, approve every task before it is
merged, merge features into `main`, and push. Developers commit on their own task branch without
asking. Not sure what to do next? Ask the `workflow-guide`.

#### Workflow

```
main
 └─ feature/login                 docs/feature-login/PLAN.md, 2-5 tasks
     ├─ task/login/01-form        developer, own worktree
     └─ task/login/02-session     developer, in parallel
```

1. **Plan.** The `dev-lead` creates the feature branch and writes a short plan. A new project
   starts with the `product-manager` and the `architect` on the same branch; later you need them
   only to change the project's direction.
2. **Build.** A `developer` builds each task on its own branch. Independent tasks can run in
   parallel.
3. **Merge.** You review each task. After your OK its developer merges it into the feature
   branch, one task at a time, and reruns the tests on top of the previous one.
4. **Finish.** The `dev-lead` updates the README and the changelog, moves lasting facts to the
   project documents, and deletes the plan. You review the feature and merge it into `main`.
5. **Release**, if you want one. The `release-manager` sets the version and tags it. You push.

A task that fails is not merged: the `dev-lead` replaces it. Each agent tells you the next step.

Diagrams: [`plugins/dev-team/docs/`](plugins/dev-team/docs/) (PlantUML).

Coming from v1.0.2? [Migrate your project's docs](plugins/dev-team/docs/migrate-from-v1.0.2.md).

#### Documents

Each fact has one home. Past the soft limit an agent suggests cuts; at the hard limit it must cut
before adding.

| File | Holds | Written by | Lines (soft / hard) |
|---|---|---|---|
| `docs/VISION.md` | why, and for whom | product-manager | 40 / 80 |
| `docs/ARCHITECTURE.md` | how the project is built | architect | 80 / 160 |
| `docs/feature-<name>/PLAN.md` | the current feature; deleted when it is finished | dev-lead | 60 / 120 |
| `docs/feature-<name>/memory-<task-id>.md` | notes to resume a task; deleted when it is merged | developer | - |
| `docs/IDEAS.md` | parked ideas, one line each | dev-lead; others add lines | - |
| `README.md`, *What works today* | what the product does now | dev-lead, when finishing | - |
| `CHANGELOG.md` | unreleased changes and releases | dev-lead, release-manager | - |

Two exceptions: the dev-lead may add a line or two to the vision or the architecture when it
finishes a feature, and a developer sets its task's status in `PLAN.md` when merging.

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
Use the dev-lead agent: plan a login feature
Use the developer agent: implement 01-form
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
$developer implement 01-form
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
Use the developer agent: implement 01-form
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
