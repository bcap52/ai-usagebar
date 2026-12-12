#!/usr/bin/env python3
"""All-time TOKENS BY MODEL for the panel (local customization), from T3 Code's own scan caches.

T3 Code already scans Claude Code transcripts and Antigravity conversations (its own delegate
runs included) into two incremental caches. This reads them, so nothing here scans logs:
  ~/.t3/userdata/usage-scan-cache-v18.json        files.*.r rows: [ts, model#, _, uncached,
                                                  cached, cacheWrite, output, reasoning, id, ...]
  ~/.t3/userdata/usage-antigravity-cache-v1.json  databases.*.c rows: same token columns,
                                                  id at 8, model key at 9 (-> m -> strings)
Column meanings were matched against T3's own usage summary (contractVersion 6).
shortcut: T3's private cache format; if it changes, the list empties and nothing else breaks.

Runs every few minutes but exits at once unless T3 rewrote a cache. Writes the top 4 model
families to ~/.cache/ai-usagebar/model-tokens.json.
"""
import json
import os
import re
import sys

HOME = os.path.expanduser("~")
CLAUDE = os.path.join(HOME, ".t3/userdata/usage-scan-cache-v18.json")
AGY = os.path.join(HOME, ".t3/userdata/usage-antigravity-cache-v1.json")
OUT = os.path.join(HOME, ".cache/ai-usagebar/model-tokens.json")


def family(provider, model):
    """gemini-4-neon-h -> gemini-4-neon; Antigravity's own Claude/unknown models are dropped."""
    m = (model or "").lower()
    g = re.match(r"(gemini-[\d.]+-[a-z]+(?:-lite)?)", m)
    if g:
        return g.group(1)
    return re.sub(r"-\d{8}$", "", m) if provider == "claude" and m.startswith("claude-") else ""


def pretty(fam):
    out, version = [], []
    for w in fam.removeprefix("claude-").split("-"):
        if re.fullmatch(r"\d+(\.\d+)?", w):
            version.append(w)
            continue
        if version:
            out.append(".".join(version))
            version = []
        out.append(w.capitalize())
    if version:
        out.append(".".join(version))
    return " ".join(out)


def add(totals, fam, row):
    if not fam:
        return
    t = totals.setdefault(fam, [0, 0, 0, 0])  # input, output, cacheRead, cacheWrite
    t[0] += row[3] or 0
    t[1] += (row[6] or 0) + (row[7] or 0)
    t[2] += row[4] or 0
    t[3] += row[5] or 0


def collect(claude_doc, agy_doc):
    totals = {}
    if claude_doc:
        models = claude_doc.get("models", [])
        for f in claude_doc.get("files", {}).values():
            for r in f.get("r", []):
                i = r[1]
                add(totals, family("claude", models[i] if isinstance(i, int) and i < len(models) else ""), r)
    if agy_doc:
        strings, seen = agy_doc.get("strings", []), set()
        for db in agy_doc.get("databases", {}).values():
            keymap = {k: v for k, v in db.get("m", [])}
            for r in db.get("c", []):
                if r[8] in seen:  # the app and T3's delegate copy share conversations
                    continue
                seen.add(r[8])
                i = keymap.get(r[9])
                add(totals, family("antigravity", strings[i] if isinstance(i, int) and i < len(strings) else ""), r)
    rows = [{"name": pretty(f), "input": t[0], "output": t[1], "cacheRead": t[2], "cacheWrite": t[3],
             "total": sum(t)} for f, t in totals.items() if sum(t) > 0]
    rows.sort(key=lambda r: -r["total"])
    return rows[:4]


def load(path):
    try:
        with open(path) as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return None


def main():
    stamp = []
    for p in (CLAUDE, AGY):
        try:
            st = os.stat(p)
            stamp.append(f"{st.st_size}:{st.st_mtime_ns}")
        except OSError:
            stamp.append("-")
    stamp = "|".join(stamp)
    old = load(OUT)
    if old and old.get("stamp") == stamp:
        return  # T3 has not rescanned: nothing to do
    rows = collect(load(CLAUDE), load(AGY))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    tmp = f"{OUT}.{os.getpid()}.tmp"
    with open(tmp, "w") as fh:
        json.dump({"stamp": stamp, "rows": rows}, fh)
    os.replace(tmp, OUT)


if __name__ == "__main__":
    if sys.argv[1:] == ["--self-test"]:
        assert family("antigravity", "gemini-4-neon-h") == "gemini-4-neon"
        assert family("antigravity", "gemini-3.5-flash-lite") == "gemini-3.5-flash-lite"
        assert family("antigravity", "claude-opus-5-5-medium") == ""
        assert pretty("claude-opus-5-5") == "Opus 5.5" and pretty("gemini-4-neon") == "Gemini 4 Neon"
        row = [0, 0, 0, 1, 2, 3, 4, 5, "id", 7]
        claude = {"models": ["claude-opus-5-5"], "files": {"a": {"r": [row]}}}
        agy = {"strings": ["gemini-4-neon-h"], "databases": {"x": {"m": [[7, 0]], "c": [row]}, "y": {"m": [[7, 0]], "c": [row]}}}
        got = {r["name"]: r for r in collect(claude, agy)}
        assert got["Opus 5.5"]["total"] == 15 and got["Gemini 4 Neon"]["total"] == 15, got  # duplicate counted once
        print("ok")
    else:
        main()
