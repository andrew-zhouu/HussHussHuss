"""Checks the knowledge base in vault/ so its links and labels stay true.

    python tools/check_vault.py

Fails (exit code 1) when:
  * a [[link]] or ![[embed]] in a note or canvas points at nothing, or at a heading that is gone
  * two files share a name (Obsidian links go by name, so names must be unique)
  * a note lacks the area / status / updated properties, or uses a value that
    "About This Vault" does not list
  * a path under `sources:`, or a GitHub link into this repository, names a file that is not there
  * a canvas is not valid JSON Canvas, or one of its cards or arrows points at nothing
  * a note is not linked from anywhere

Warns, without failing, about attachments that nothing embeds.

It cannot tell whether a note is *right*. It only catches the ways a note silently goes stale when
files are renamed. Standard library only; it finds the repository from its own location. An
optional argument names another vault folder to check.
"""
import io
import json
import os
import re
import sys
from urllib.parse import unquote

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VAULT = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(REPO, "vault")
GITHUB = "https://github.com/andrew-zhouu/HussHussHuss/blob/main/"

# The values documented in "About This Vault". Change both together.
STATUSES = {"implemented", "planned", "idea", "mixed", "reference", "log"}
AREAS = {
    "meta", "vision", "architecture", "progression", "world", "animation", "crowd",
    "ui-vfx-sfx", "pipeline", "playtesting", "references",
}

SKIP_DIRS = {".obsidian", ".trash", "_local"}
# Obsidian's own starter note, kept as Obsidian made it. Its example link is not ours to fix.
UNCHECKED = {"Welcome.md"}
# Notes that are entry points, so nothing needs to link to them.
ROOTS = {"Home.md"}
ATTACHMENT_TYPES = (".png", ".jpg", ".jpeg", ".gif", ".webp", ".svg", ".mp4", ".webm", ".mp3", ".wav", ".ogg", ".pdf")

LINK = re.compile(r"(!?)\[\[([^\]\|#]+)(#[^\]\|]*)?(\|[^\]]*)?\]\]")
HEADING = re.compile(r"^#{1,6}\s+(.*?)\s*#*\s*$", re.M)

problems = []
warnings = []


def problem(message):
    problems.append(message)


def read(path):
    with io.open(path, encoding="utf-8") as f:
        return f.read().replace("\r\n", "\n")


def without_code(text):
    """Links inside code are examples, not links."""
    text = re.sub(r"```.*?```", "", text, flags=re.S)
    return re.sub(r"`[^`\n]*`", "", text)


def slug(heading):
    """Obsidian matches headings loosely: case and most punctuation do not matter."""
    return re.sub(r"[^a-z0-9]+", " ", heading.lower()).strip()


# ---- Index every file in the vault -------------------------------------------------------------

if not os.path.isdir(VAULT):
    print("No vault at", VAULT)
    sys.exit(1)

notes = {}      # lower-case note name -> path relative to the vault
files = {}      # lower-case file name -> path relative to the vault
for folder, dirs, names in os.walk(VAULT):
    dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
    for name in sorted(names):
        rel = os.path.relpath(os.path.join(folder, name), VAULT).replace(os.sep, "/")
        key = name.lower()
        if key in files:
            problem("DUPLICATE NAME: %s and %s" % (rel, files[key]))
        files[key] = rel
        if key.endswith(".md"):
            notes[key[:-3]] = rel

texts = {rel: read(os.path.join(VAULT, rel)) for rel in notes.values()}
headings = {rel: {slug(h) for h in HEADING.findall(without_code(text))} for rel, text in texts.items()}
incoming = {rel: 0 for rel in files.values()}
links_checked = 0


def resolve(target):
    wanted = target.strip().lower().split("/")[-1]
    return notes.get(wanted) or files.get(wanted) or files.get(wanted + ".md")


def scan(text, source):
    """Checks every link in a piece of text and counts what it points at."""
    global links_checked
    for _embed, target, anchor, _alias in LINK.findall(without_code(text)):
        links_checked += 1
        found = resolve(target)
        if not found:
            problem("BROKEN LINK in %s: [[%s]]" % (source, target))
            continue
        if found != source:
            incoming[found] += 1
        anchor = (anchor or "")[1:]
        if anchor and not anchor.startswith("^") and found in headings:
            if slug(anchor.split("#")[-1]) not in headings[found]:
                problem("BROKEN HEADING LINK in %s: [[%s#%s]]" % (source, target, anchor))


def front_matter(text):
    """A small reader for the flat properties these notes use: `key: value` and `key:` + list."""
    match = re.match(r"---\n(.*?)\n---(\n|$)", text, re.S)
    if not match:
        return None
    values, key = {}, None
    for line in match.group(1).split("\n"):
        item = re.match(r"\s+-\s+(.*)$", line)
        pair = re.match(r"([A-Za-z][\w-]*):\s*(.*)$", line)
        if item and key:
            if not isinstance(values.get(key), list):
                values[key] = []
            values[key].append(item.group(1).strip().strip("\"'"))
        elif pair:
            key = pair.group(1)
            values[key] = pair.group(2).split(" #")[0].strip().strip("\"'")
    return values


# ---- Notes ---------------------------------------------------------------------------------------

for rel in sorted(texts):
    if rel in UNCHECKED:
        continue
    text = texts[rel]
    scan(text, rel)

    is_template = rel.startswith("Templates/")
    front = front_matter(text)
    if front is None:
        if not is_template:          # some templates are fragments that get pasted into a log
            problem("NO PROPERTIES: %s" % rel)
        continue
    if front.get("area") not in AREAS:
        problem("BAD area in %s: %r" % (rel, front.get("area")))
    if front.get("status") not in STATUSES:
        problem("BAD status in %s: %r" % (rel, front.get("status")))
    updated = front.get("updated") or ""
    if not (re.match(r"\d{4}-\d{2}-\d{2}$", updated) or (is_template and "{{" in updated)):
        problem("BAD updated in %s: %r (want YYYY-MM-DD)" % (rel, updated))
    sources = front.get("sources") or []
    for source in sources if isinstance(sources, list) else [sources]:
        if not os.path.exists(os.path.join(REPO, source.replace("/", os.sep))):
            problem("MISSING SOURCE in %s: %s" % (rel, source))
    for path in re.findall(re.escape(GITHUB) + r"([^)\s#]+)", text):
        if not os.path.exists(os.path.join(REPO, unquote(path).replace("/", os.sep))):
            problem("DEAD GITHUB LINK in %s: %s" % (rel, path))

# ---- Canvases ------------------------------------------------------------------------------------

canvases = sorted(rel for rel in files.values() if rel.endswith(".canvas"))
for rel in canvases:
    try:
        data = json.loads(read(os.path.join(VAULT, rel)))
    except ValueError as error:
        problem("CANVAS IS NOT JSON: %s (%s)" % (rel, error))
        continue
    ids = set()
    for node in data.get("nodes", []):
        missing = [key for key in ("id", "type", "x", "y", "width", "height") if key not in node]
        if missing:
            problem("CANVAS CARD in %s lacks %s" % (rel, ", ".join(missing)))
            continue
        if node["id"] in ids:
            problem("CANVAS CARD ID used twice in %s: %s" % (rel, node["id"]))
        ids.add(node["id"])
        kind = node["type"]
        if kind == "text":
            scan(node.get("text", ""), rel)
        elif kind == "file":
            target = node.get("file", "")
            if os.path.exists(os.path.join(VAULT, target.replace("/", os.sep))):
                incoming[target] = incoming.get(target, 0) + 1
            else:
                problem("CANVAS FILE CARD in %s points at nothing: %s" % (rel, target))
        elif kind not in ("link", "group"):
            problem("CANVAS CARD in %s has unknown type %r" % (rel, kind))
    for edge in data.get("edges", []):
        for end in ("fromNode", "toNode"):
            if edge.get(end) not in ids:
                problem("CANVAS ARROW in %s points at a missing card: %s" % (rel, edge.get(end)))

# ---- Reachability --------------------------------------------------------------------------------

for rel in sorted(notes.values()):
    if incoming[rel] == 0 and rel not in ROOTS and rel not in UNCHECKED:
        problem("NOT LINKED FROM ANYWHERE: %s" % rel)

attachments = sorted(rel for rel in files.values() if rel.lower().endswith(ATTACHMENT_TYPES))
for rel in attachments:
    if incoming[rel] == 0:
        warnings.append("attachment nothing embeds: %s" % rel)

# ---- Report --------------------------------------------------------------------------------------

for line in problems:
    print(line)
for line in warnings:
    print("warning:", line)
print("notes: %d | canvases: %d | attachments: %d | links checked: %d" % (
    len(notes), len(canvases), len(attachments), links_checked))
print("problems: %d | warnings: %d" % (len(problems), len(warnings)))
sys.exit(1 if problems else 0)
