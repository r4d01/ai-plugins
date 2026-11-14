"""Shared by the generator scripts in build/: repo metadata and plugin helpers.

  plugins.json                  the marketplace: name, owner, description, version (set by
                                generate.sh), repository, license; every plugin gets them
  plugins/<name>/plugin.json    one plugin: description, codexCategory
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
PLUGINS = ROOT / "plugins"


def fail(msg):
    sys.exit(f"{pathlib.Path(sys.argv[0]).name}: {msg}")


def one_line(text):
    """Descriptions are written wrapped; the outputs need them on one line."""
    return " ".join(text.split())


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


def write_json(path, data):
    write(path, json.dumps(data, indent=2, ensure_ascii=False) + "\n")


# ---- JSON sources ---------------------------------------------------------------

def load_json(path, keys):
    """A JSON object with exactly these keys, each a non-empty string."""
    src = path.relative_to(ROOT).as_posix()
    try:
        data = json.loads(path.read_text())
    except FileNotFoundError:
        fail(f"{src}: missing")
    except ValueError as e:
        fail(f"{src}: invalid JSON: {e}")
    if not isinstance(data, dict):
        fail(f"{src}: expected an object")
    if unknown := set(data) - set(keys):
        fail(f"{src}: unknown keys {sorted(unknown)}; allowed: {sorted(keys)}")
    for key in sorted(keys):
        if not isinstance(data.get(key), str) or not data[key].strip():
            fail(f"{src}: '{key}' is required and must be a non-empty string")
    return data


REPO_KEYS = {"name", "owner", "description", "version", "repository", "license"}


def repo():
    """plugins.json at the repo root."""
    data = load_json(ROOT / "plugins.json", REPO_KEYS)
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", data["version"]):
        fail(f"plugins.json: version '{data['version']}' must be <major>.<minor>.<patch>")
    return {**data, "description": one_line(data["description"])}


# ---- plugins/<name>/plugin.json -------------------------------------------------

PLUGIN_JSON_KEYS = {"description", "codexCategory"}


def load_plugin_json(plugin_dir):
    """plugins/<name>/plugin.json: {"description": ..., "codexCategory": ...}."""
    data = load_json(plugin_dir / "plugin.json", PLUGIN_JSON_KEYS)
    return {"name": plugin_dir.name, **data, "description": one_line(data["description"])}
