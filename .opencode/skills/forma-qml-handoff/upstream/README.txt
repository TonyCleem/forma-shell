# quickshell-skill

An [Agent Skill](https://agentskills.io/) that teaches coding agents how to build
[quickshell](https://quickshell.outfoxxed.me) desktop shells.

Quickshell is a fully user-customizable desktop shell based on **QtQuick**, configured in
**QML**. This skill bundles:

- a **type reference** for all 18 quickshell modules / 148 types (regenerated from the
  quickshell source via its typegen),
- a focused **QML primer** for the language features quickshell relies on,
- a **patterns** file of idiomatic, working recipes (bars, popups, IPC, services, lockscreen…),
- a **CLI & debugging** reference for running/reloading/logging/IPC,
- a **starter shell template**, and
- a `qs_lookup.py` script to query the type API quickly.

## Installation

### Pi

```bash
pi install git:github.com/dabstractor/quickshell-skill
```

…or from a local checkout:

```bash
pi install /path/to/quickshell-skill
```

### Other Agent Skills-compatible clients

Drop this directory into your client's skill discovery path (e.g. `~/.agents/skills/`).

## Use

In Pi, the skill auto-loads when a task matches its description, or invoke it directly:

```
/skill:quickshell-skill
```

The agent looks up types with the bundled script:

```bash
./scripts/qs_lookup.py PanelWindow          # show a type's API
./scripts/qs_lookup.py Quickshell.Io.Process stdout
./scripts/qs_lookup.py --list Quickshell.Io # list a module
./scripts/qs_lookup.py --search volume      # find types by keyword
```

## Layout

```
quickshell-skill/
├── SKILL.md                         # always-loaded interface + the essential knowledge
├── references/
│   ├── type-reference.md            # full API of all modules/types (generated)
│   ├── qml-quickstart.md            # QML language primer (read first)
│   ├── qml-documents.md             # documents: structure, pragmas, attributes, scope, URLs
│   ├── qml-binding-signals.md       # property bindings, signals, shadow/override
│   ├── qml-typesystem.md            # value/sequence/enum types, singletons, attached types
│   ├── qml-javascript.md            # JS in QML: available APIs, restrictions, dynamic creation
│   ├── qml-modules.md               # modules & imports: module/dir/JS imports, qmldir
│   ├── patterns.md                  # idiomatic recipes
│   └── cli-debugging.md            # running / reloading / IPC / debugging
├── assets/
│   ├── quickshell-types.json        # bundled type data (for qs_lookup.py)
│   └── shell-template/              # starter config to copy
└── scripts/
    ├── qs_lookup.py                 # query the type API
    └── generate_type_reference.py   # regenerate references/type-reference.md + JSON
```

## Refreshing the type data

The bundled API reflects a specific quickshell version. To regenerate from newer source,
build the docs typegen against the quickshell source, then:

```bash
# from quickshell-docs:  just typedocs   ->  data/modules/
./scripts/generate_type_reference.py <data/modules> references/type-reference.md assets/quickshell-types.json
```

## License

Same as upstream quickshell: GNU LGPL-3.0. The type data is derived from quickshell's
documented source headers. The `references/qml-*.md` files adapt Qt 6 documentation
(© The Qt Company Ltd), licensed under the
[GNU Free Documentation License 1.3](https://www.gnu.org/licenses/fdl-1.3.html).
