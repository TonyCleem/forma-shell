#!/usr/bin/env python3
"""Generate references/type-reference.md and assets/quickshell-types.json
from the quickshell typegen output.

Usage:
    generate_type_reference.py <modules_data_dir> <out_reference_md> <out_combined_json>

<modules_data_dir> is the `data/modules` directory produced by quickshell's
typegen (e.g. built via `just typedocs` in quickshell-docs). Each subdirectory
is a module containing <Type>.json files plus an index.json.
"""
import json
import os
import sys

# --- Decode quickshell typegen link tokens -----------------------------------
# The typegen `TypeLinks` reformat pass encodes cross-references as opaque
# tokens that the docs site turns into links, e.g.
#   TYPE99MQS_Quickshell_Io99NProcess99TYPE                       -> `Quickshell.Io.Process`
#   TYPE99MQS_Quickshell_Io99NProcess99Vexec99Tfunc99TYPE         -> `Quickshell.Io.Process.exec()`
#   TYPE99MQT_qml_qml99NItem99TYPE                               -> `Qt.Item`
# We parse them with plain string ops (a regex with nested quantifiers here
# caused catastrophic backtracking).
_PREFIX = "TYPE99M"


def _render_link(module: str, name: str, member, mtype) -> str:
    label = f"{module}.{name}" if module and module != "Qt" else name
    if member:
        # func / signal / prop all render as member; signals/funcs get parens
        if mtype in ("func", "signal"):
            return f"`{label}.{member}()`"
        return f"`{label}.{member}`"
    return f"`{label}`"


def decode_links(text, cur=None):
    """Decode typegen link tokens.

    cur, if given, is a "Module.Name" string used to resolve member-only
    tokens (e.g. TYPE99Vwrite99Tfunc99TYPE) that refer to the current type.
    """
    if not text or "TYPE99" not in text:
        return text
    cur_mod = cur_name = None
    if cur and "." in cur:
        cur_mod, cur_name = cur.rsplit(".", 1)
    out = []
    i = 0
    while True:
        start = text.find("TYPE99", i)
        if start == -1:
            out.append(text[i:])
            break
        out.append(text[i:start])
        # Member-only form: TYPE99V<member>99T<mtype>99TYPE (current type)
        if text.startswith("TYPE99V", start):
            p = start + len("TYPE99V")
            t2 = text.find("99T", p)
            end = text.find("99TYPE", p)
            if t2 == -1 or end == -1 or t2 > end:
                out.append("TYPE"); i = start + 4; continue
            member = text[p:t2]
            mtype = text[t2 + 3:end]
            out.append(_render_link(cur_mod or "", cur_name or "", member, mtype))
            i = end + len("99TYPE")
            continue
        if not text.startswith(_PREFIX, start):
            # not a token we recognise; emit literally and move on
            out.append("TYPE")
            i = start + 4
            continue
        p = start + len(_PREFIX)  # points just after 'M'
        module = "Qt"
        if text.startswith("QS_", p):
            p += 3
            nidx = text.find("99N", p)
            if nidx == -1:
                out.append("TYPE"); i = start + 4; continue
            module = text[p:nidx].replace("_", ".")
            p = nidx + 3
        elif text.startswith("QT_qml", p):
            p += len("QT_qml")
            if text.startswith("_qml", p):
                p += 4
            nidx = text.find("99N", p)
            if nidx == -1:
                out.append("TYPE"); i = start + 4; continue
            p = nidx + 3
        else:
            out.append("TYPE"); i = start + 4; continue
        # name ends at the first of '99V' or '99TYPE'
        vidx = text.find("99V", p)
        tidx = text.find("99TYPE", p)
        cands = [x for x in (vidx, tidx) if x != -1]
        if not cands:
            out.append("TYPE"); i = start + 4; continue
        name_end = min(cands)
        name = text[p:name_end]
        member = mtype = None
        p = name_end
        if vidx != -1 and vidx == name_end:
            p += 3  # skip 99V
            t2 = text.find("99T", p)
            end = text.find("99TYPE", p)
            if t2 == -1 or end == -1 or t2 > end:
                out.append("TYPE"); i = start + 4; continue
            member = text[p:t2]
            mtype = text[t2 + 3:end]
            p = end
        if text.startswith("99TYPE", p):
            out.append(_render_link(module, name, member, mtype))
            i = p + len("99TYPE")
        else:
            out.append("TYPE"); i = start + 4
    return "".join(out)


def md_escape_inline(s):
    # keep simple; we intentionally keep backticks from _render_link
    return s


def type_name(t):
    if t is None:
        return ""
    if t.get("type") == "qt":
        return t.get("name", "")
    if t.get("type") == "unknown":
        return "unknown"
    mod = t.get("module", "")
    return f"{mod}.{t.get('name', '')}" if mod else t.get("name", "")


def type_md(t):
    """Render a type reference as inline markdown, including generics."""
    if t is None:
        return ""
    base = type_name(t)
    of = t.get("of")
    if of:
        base = f"{base}&lt;{type_md(of)}&gt;"
    return f"`{base}`"


def render_property(name, prop, cur=None):
    ty = prop["type"]
    flags = prop.get("flags", [])
    if "gadget" in ty:
        # group of sub-properties
        parts = []
        for sub_name, sub_t in ty["gadget"].items():
            parts.append(f"`{name}.{sub_name}`: {type_md(sub_t)}")
        line = "  \n".join(parts)
    else:
        line = f"`{name}`: {type_md(ty)}"
    flagstr = ""
    for f in ("default", "readonly", "writeonly"):
        if f in flags:
            flagstr += f" *[{f}]*"
    details = decode_links(prop.get("details") or "", cur)
    block = f"- {line}{flagstr}"
    if details.strip():
        block += "\n\n  " + "\n  ".join(details.strip().splitlines())
    return block


def render_fn(fn, kind, cur=None):
    name = fn["name"]
    params = fn.get("params", [])
    plist = ", ".join(f"`{p['name']}`: {type_md(p['type'])}" for p in params)
    sig = f"`{name}({plist})`"
    if kind == "func":
        ret = type_md(fn.get("ret"))
        sig = f"{ret} {sig}"
    details = decode_links(fn.get("details") or "", cur)
    block = f"- {sig}"
    if details.strip():
        block += "\n\n  " + "\n  ".join(details.strip().splitlines())
    return block


def render_type(name, d):
    lines = []
    dd = d
    cur = f"{d['module']}.{name}"
    flags = dd.get("flags", [])
    sup = dd.get("super")
    sup_md = f" : {type_md(sup)}" if isinstance(sup, dict) and sup.get("name") else ""
    flag_md = f" *[{', '.join(flags)}]*" if flags else ""
    lines.append(f"### `{name}`")
    lines.append(f"*import {d['module']}*{sup_md}{flag_md}")
    lines.append("")
    desc = decode_links(dd.get("description") or "", cur)
    if desc.strip():
        lines.append(desc.strip())
        lines.append("")
    props = dd.get("properties") or {}
    if props:
        lines.append("**Properties:**")
        for pname in props:
            lines.append(render_property(pname, props[pname], cur))
        lines.append("")
    sigs = dd.get("signals") or {}
    if sigs:
        lines.append("**Signals:**")
        for sname, s in sigs.items():
            lines.append(render_fn({**s, "name": sname}, "signal", cur))
        lines.append("")
    fns = dd.get("functions") or []
    if fns:
        lines.append("**Functions:**")
        for fn in fns:
            lines.append(render_fn(fn, "func", cur))
        lines.append("")
    variants = dd.get("variants") or {}
    if variants:
        lines.append("**Variants:**")
        for vname, v in variants.items():
            det = decode_links(v.get("details") or "", cur)
            line = f"- `{vname}`"
            if det.strip():
                line += " — " + det.strip().splitlines()[0]
            lines.append(line)
        lines.append("")
    details = decode_links(dd.get("details") or "", cur)
    if details.strip():
        lines.append("**Details:**")
        lines.append("")
        lines.append("```")
        lines.append(details.strip())
        lines.append("```")
        lines.append("")
    return "\n".join(lines)


def main():
    if len(sys.argv) != 4:
        print(__doc__)
        sys.exit(1)
    data_dir, out_ref, out_json = sys.argv[1], sys.argv[2], sys.argv[3]

    modules = {}
    combined = {}
    for mod in sorted(os.listdir(data_dir)):
        mpath = os.path.join(data_dir, mod)
        if not os.path.isdir(mpath):
            continue
        idx_path = os.path.join(mpath, "index.json")
        idx = json.load(open(idx_path)) if os.path.exists(idx_path) else {}
        modules[mod] = {"index": idx, "types": {}}
        for f in sorted(os.listdir(mpath)):
            if not f.endswith(".json") or f == "index.json":
                continue
            tname = f[:-5]
            d = json.load(open(os.path.join(mpath, f)))
            modules[mod]["types"][tname] = d
            combined[f"{mod}.{tname}"] = d

    # ---- combined JSON for the lookup script ----
    combined = {
        "modules": {
            m: {
                "description": v["index"].get("description", ""),
                "details": decode_links(v["index"].get("details") or ""),
                "types": sorted(v["types"].keys()),
            }
            for m, v in modules.items()
        },
        "types": combined,
    }
    json.dump(combined, open(out_json, "w"), indent=1)

    # ---- human readable reference ----
    out = []
    out.append("# Quickshell Type Reference\n")
    out.append(
        "Generated from the quickshell type data. Types are grouped by module. "
        "Each type lists its import line, supertype, flags (singleton / "
        "uncreatable / enum / default property), properties, signals, functions "
        "and enum variants.\n"
    )
    out.append(
        "Singletons are accessed by name without creating an instance "
        "(e.g. `Quickshell.screens`, `Pipewire.defaultAudioSink`). "
        "`uncreatable` types are instantiated only by quickshell and handed to "
        "you (e.g. `ShellScreen`, `DesktopEntry`); do not construct them in QML.\n"
    )
    out.append("## Module index\n")
    for mod, v in modules.items():
        desc = v["index"].get("description", "")
        out.append(f"- **{mod}** — {decode_links(desc)}")
    out.append("")

    for mod, v in modules.items():
        idx = v["index"]
        out.append("\n---\n")
        out.append(f"## {mod}\n")
        d = decode_links(idx.get("details") or "")
        if d.strip():
            out.append(d.strip())
            out.append("")
        for tname in sorted(v["types"]):
            out.append(render_type(tname, v["types"][tname]))

    open(out_ref, "w").write("\n".join(out))
    total = sum(len(v["types"]) for v in modules.values())
    print(f"Wrote {out_ref} ({len(modules)} modules, {total} types)")
    print(f"Wrote {out_json}")


if __name__ == "__main__":
    main()
