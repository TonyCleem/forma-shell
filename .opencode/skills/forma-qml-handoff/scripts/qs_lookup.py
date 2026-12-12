#!/usr/bin/env python3
"""Look up quickshell type information from the bundled type data.

Usage:
    qs_lookup.py <Type or Module.Type> [member]
    qs_lookup.py --list                  # list all modules + type counts
    qs_lookup.py --list <Module>         # list types in a module
    qs_lookup.py --search <term>         # search type names/descriptions

The type data lives at assets/quickshell-types.json next to this script.

Type names can be given short (e.g. "Process", "PanelWindow") or fully
qualified ("Quickshell.Io.Process"). When a short name is ambiguous the script
prints all matches.
"""
import json
import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(_HERE, "..", "assets", "quickshell-types.json")

# Reuse the link-token decoder from the generator so on-screen detail text is
# human readable (e.g. `Quickshell.Io.Process.exec()` instead of TYPE99...).
try:
    import importlib.util
    _spec = importlib.util.spec_from_file_location(
        "_qsgen", os.path.join(_HERE, "generate_type_reference.py"))
    _gen = importlib.util.module_from_spec(_spec)
    _spec.loader.exec_module(_gen)
    _decode = _gen.decode_links
except Exception:  # pragma: no cover - decoder is optional, never fatal
    def _decode(text, cur=None):
        return text


def dec(text, cur=None):
    return _decode(text or "", cur)


def load():
    with open(DATA) as f:
        return json.load(f)


def resolve(data, key):
    types = data["types"]
    if key in types:
        return key
    if "." in key and key.split(".")[-1] in types and key.startswith("Quickshell"):
        # fully qualified
        return key
    # short name match
    matches = [k for k in types if k.split(".")[-1] == key]
    if len(matches) == 1:
        return matches[0]
    if len(matches) > 1:
        print(f"Ambiguous type name '{key}', matches:")
        for m in matches:
            print(f"  {m}")
        sys.exit(1)
    # substring match
    matches = [k for k in types if key.lower() in k.lower()]
    if len(matches) == 1:
        return matches[0]
    if len(matches) > 1:
        print(f"Ambiguous type name '{key}', matches:")
        for m in matches:
            print(f"  {m}")
        sys.exit(1)
    print(f"Type '{key}' not found.", file=sys.stderr)
    sys.exit(2)


def type_md(t):
    if t is None:
        return ""
    if t.get("type") == "qt":
        return t.get("name", "")
    if t.get("type") == "unknown":
        return "unknown"
    return f"{t.get('module', '')}.{t.get('name', '')}"


def show_type(data, full, member=None):
    d = data["types"][full]
    mod = d["module"]
    cur = full
    flags = d.get("flags", [])
    sup = d.get("super")
    sup_md = f" : {type_md(sup)}" if isinstance(sup, dict) and sup.get("name") else ""
    print(f"# {full}")
    print(f"import {mod}{sup_md}  [{', '.join(flags) or '-'}]")
    if d.get("description"):
        print(dec(d["description"], cur).strip())
    print()

    def find_in(section_title, mapping, kind):
        if not mapping:
            return
        if member:
            ml = member.lower()
            hits = {k: v for k, v in mapping.items() if ml in k.lower()} if isinstance(mapping, dict) else \
                   {f["name"]: f for f in mapping if ml in f["name"].lower()}
            if not hits:
                return
            print(f"## {section_title} matching '{member}'")
            for k, v in hits.items():
                render_member(k, v, kind)
        else:
            print(f"## {section_title}")
            for k, v in (mapping.items() if isinstance(mapping, dict)
                         else [(f["name"], f) for f in mapping]):
                render_member(k, v, kind)
        print()

    def render_member(k, v, kind):
        if kind == "prop":
            ty = v["type"]
            fl = v.get("flags", [])
            if "gadget" in ty:
                sub = ", ".join(f"{s}: {type_md(t)}" for s, t in ty["gadget"].items())
                print(f"- {k}: {{ {sub} }} {' '.join('['+f+']' for f in fl)}".rstrip())
            else:
                print(f"- {k}: {type_md(ty)} {' '.join('['+f+']' for f in fl)}".rstrip())
        elif kind == "signal":
            params = ", ".join(f"{p['name']}: {type_md(p['type'])}" for p in v.get("params", []))
            print(f"- {k}({params})")
        elif kind == "func":
            params = ", ".join(f"{p['name']}: {type_md(p['type'])}" for p in v.get("params", []))
            print(f"- {type_md(v.get('ret'))} {k}({params})")
        det = v.get("details")
        if det and not member:
            for line in dec(det, cur).strip().splitlines()[:6]:
                print(f"    {line}")

    find_in("Properties", d.get("properties") or {}, "prop")
    if not member or "signals" in d:
        find_in("Signals", d.get("signals") or {}, "signal")
    if not member or "functions" in d:
        find_in("Functions", d.get("functions") or {}, "func")

    variants = d.get("variants") or {}
    if variants and not member:
        print("## Variants")
        for vn, vv in variants.items():
            det = (vv.get("details") or "").strip().splitlines()
            print(f"- {vn}" + (f" — {det[0]}" if det else ""))
        print()


def list_all(data):
    mods = data["modules"]
    for mod in sorted(mods):
        info = mods[mod]
        print(f"{mod}  ({len(info['types'])} types) — {info['description']}")


def list_module(data, module):
    for mod in sorted(data["modules"]):
        if mod.lower() == module.lower() or mod.split(".")[-1].lower() == module.lower():
            info = data["modules"][mod]
            print(f"# {mod} — {info['description']}")
            if info.get("details"):
                print(info["details"].strip())
            print()
            for t in info["types"]:
                full = f"{mod}.{t}" if not t.startswith(mod) else t
                full = f"{mod}.{t}"
                d = data["types"].get(full)
                desc = (d.get("description") or "").strip().splitlines()[0] if d else ""
                flags = ", ".join(d.get("flags", [])) if d else ""
                print(f"- {t}  [{flags}]  {desc}".rstrip())
            return
    print(f"Module '{module}' not found.", file=sys.stderr)
    sys.exit(2)


def search(data, term):
    term = term.lower()
    found = False
    for mod in sorted(data["modules"]):
        info = data["modules"][mod]
        if term in mod.lower() or term in info["description"].lower():
            print(f"[module] {mod} — {info['description']}")
            found = True
    for full, d in sorted(data["types"].items()):
        hay = (full + " " + (d.get("description") or "")).lower()
        if term in hay:
            desc = (d.get("description") or "").strip().splitlines()[0][:90]
            flags = ", ".join(d.get("flags", []))
            print(f"[type]   {full}  [{flags}]  {desc}".rstrip())
            found = True
    if not found:
        print(f"No matches for '{term}'.", file=sys.stderr)
        sys.exit(2)


def main():
    args = sys.argv[1:]
    data = load()
    if not args or args[0] in ("-h", "--help"):
        print(__doc__)
        return
    if args[0] == "--list":
        if len(args) > 1:
            list_module(data, args[1])
        else:
            list_all(data)
        return
    if args[0] == "--search":
        if len(args) < 2:
            print("usage: qs_lookup.py --search <term>", file=sys.stderr)
            sys.exit(2)
        search(data, args[1])
        return
    full = resolve(data, args[0])
    member = args[1] if len(args) > 1 else None
    show_type(data, full, member)


if __name__ == "__main__":
    main()
