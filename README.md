# ai-plugins

Plugins for [Claude Code](https://code.claude.com/docs/en/plugins) and
[Codex](https://developers.openai.com/codex/plugins/build/). This repo is the `r4d01`
marketplace for both.

## Plugins

### dev-team

A dev team that takes a project from a messy idea to reviewed, tested, documented commits.

| Agent | Does | Writes | Model (Claude / Codex) |
|---|---|---|---|
| `product-manager` | Turns an idea into a vision, researches alternatives, guards scope | `docs/VISION.md` | opus / sol |
| `architect` | Turns the vision into a design, decisions and a step-by-step plan | `docs/ARCHITECTURE.md`, `docs/plans/NN-name.md` | opus / sol |
| `engineer` | Implements one plan step, fixes findings, commits the step | code, step log | sonnet / terra |
| `tester` | Writes and runs tests for the step, runs linters | tests, `docs/TESTING.md`, step log | sonnet / terra |
| `code-reviewer` | Reviews uncommitted changes: security, bugs, plan drift, complexity | nothing | opus / sol |
| `documenter` | Updates README, developer docs, CHANGELOG and the as-built design | docs, `docs/DESIGN.md`, step log | sonnet / terra |
| `devils-advocate` | Argues against the vision, the plan, or finished work | nothing | opus / sol |
| `rubber-duck` | Asks questions that help you decide whether a solution is kept simple (KISS) | `docs/notes/rubber-duck.md` | sonnet / terra |

The **step log**, `docs/plans/NN-name.log.md`, is the memory the agents on a step share. The
engineer creates it; the engineer, tester and documenter append a short entry after each run;
the code reviewer and the architect read it.

No agent pushes, and none commits without your approval unless you allow it.

#### Workflow

```
idea ─▶ product-manager ─▶ devils-advocate ─▶ docs/VISION.md
     ─▶ architect       ─▶ devils-advocate ─▶ docs/ARCHITECTURE.md + docs/plans/
     ─▶ for each step:  engineer ─▶ tester + code-reviewer ─▶ engineer fixes (repeat)
                        ─▶ documenter ─▶ engineer commits
     ─▶ devils-advocate ─▶ you push
```

1. **Vision.** Describe your idea to the `product-manager`. It asks questions in rounds;
   answer by continuing it. Check the draft with the `devils-advocate`, then approve.
2. **Plan.** The `architect` reads the vision and code, asks its own questions, and writes the
   architecture and one plan file per step. Check with the `devils-advocate`, then approve.
3. **Steps.** For each plan step: the `engineer` implements it; the `tester` and
   `code-reviewer` report findings; the `engineer` fixes them until both are clean; the
   `documenter` updates the docs; the `engineer` commits.
4. **Push.** Run the `devils-advocate` on the finished work, then push.

Not sure an idea, design or piece of code is as simple as it can be? Ask the `rubber-duck`. It
won't give a verdict: it asks questions until you can decide.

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
Use the code-reviewer agent on the uncommitted changes.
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
$code-reviewer review the uncommitted changes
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
Use the code-reviewer agent on the uncommitted changes.
```

## Development

```
plugins.json                    marketplace metadata and version
models.json                     pinned Codex model IDs by family
plugins/<plugin>/plugin.json    plugin description and Codex category
plugins/dev-team/<agent>.yaml   one agent: name, description, behavior, claude/codexOptions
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
Neither command pushes; review the resulting commit and push yourself.

| Script | Does |
|---|---|
| `./clean.sh` | Deletes `claude/`, `codex/`, `.claude-plugin/`, and the entire `.agents/` directory; all are generated. |
| `./generate.sh` | Builds from local sources, the current version, and pinned models. |
| `./publish.sh` | Fetches, sets the release version, builds, and offers a selected-file commit. |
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
