#!/usr/bin/env python3
"""Generate the marketplace files listing every plugin. Runs after the plugin scripts.

  plugins.json,                 ->  .claude-plugin/marketplace.json,
  plugins/<plugin>/plugin.json      .agents/plugins/marketplace.json

Each plugin's own script writes claude/<plugin>/ and codex/<plugin>/; this one checks they
exist. Run it through ../generate.sh.
"""
import pathlib, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from common import PLUGINS, ROOT, fail, load_plugin_json, repo, write_json

info = repo()
market = info["name"]   # install ids: <plugin>@<name>

# Every plugins/<name>/ directory is a plugin and needs a plugin.json.
plugins = []
for plugin_dir in sorted(d for d in PLUGINS.iterdir() if d.is_dir()):
    plugin = load_plugin_json(plugin_dir)
    name = plugin["name"]
    for out, manifest in (("claude", ".claude-plugin"), ("codex", ".codex-plugin")):
        if not (ROOT / out / name / manifest / "plugin.json").is_file():
            fail(f"{out}/{name}/ was not generated; add a build/NN-generate-{name}.py for it")
    plugins.append(plugin)
if not plugins:
    fail("no plugins/<plugin>/ directories found")

names = {p["name"] for p in plugins}
for out in ("claude", "codex"):
    for stale in sorted(d.name for d in (ROOT / out).iterdir() if d.is_dir()) if (ROOT / out).is_dir() else []:
        if stale not in names:
            print(f"warning: {out}/{stale}/ has no plugins/{stale}/; delete it", file=sys.stderr)

write_json(ROOT / ".claude-plugin" / "marketplace.json", {
    "name": market,
    "owner": {"name": info["owner"]},
    "description": info["description"],
    "plugins": [{
        "name": p["name"],
        "source": f"./claude/{p['name']}",
        "description": p["description"],
    } for p in plugins],
})
write_json(ROOT / ".agents" / "plugins" / "marketplace.json", {
    "name": market,
    "interface": {"displayName": market},
    "plugins": [{
        "name": p["name"],
        "source": {"source": "local", "path": f"./codex/{p['name']}"},
        "policy": {"installation": "AVAILABLE", "authentication": "ON_INSTALL"},
        "category": p["codexCategory"],
    } for p in plugins],
})

print(f"marketplaces: {len(plugins)} plugins: " + ", ".join(p["name"] for p in plugins))
