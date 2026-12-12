---
name: quickshell-skill
description: Build, edit, and debug quickshell desktop shells. Quickshell is a QtQuick-based, user-customizable desktop shell configured in QML. Use this skill whenever working with quickshell — writing shell.qml files, PanelWindow/PopupWindow/FloatingWindow configs, Process/Io, services (Pipewire, Mpris, Notifications, SystemTray, Hyprland, etc.), or running/debugging a shell with `qs`.
---

# Quickshell development

Quickshell is a fully user-customizable desktop shell based on **QtQuick**, configured
in the **QML** language. A "shell" is a tree of QML objects rooted at a single
`ShellRoot`. This skill teaches the quickshell-specific concepts, types, idioms and
tooling needed to build one.

## How to use this skill

You already have enough in this file for most tasks. Read reference files **on demand**:

| When you need… | Read |
| --- | --- |
| A type's properties/signals/functions | Run `scripts/qs_lookup.py <Type>` (fast, always do this first) |
| Full, browsable API of all 18 modules / 148 types | `references/type-reference.md` (search it; large) |
| QML language essentials (properties, signals, bindings, scopes, components) | `references/qml-quickstart.md` |
| QML document rules: structure, pragmas, object attributes, scope, URLs/network | `references/qml-documents.md` |
| Property bindings & the signal/handler system (incl. `connect()` lifetime, shadow/override) | `references/qml-binding-signals.md` |
| The QML type system (value/sequence/enum types, singletons, attached types) | `references/qml-typesystem.md` |
| JavaScript in QML (what's available, restrictions, dynamic creation, `.js` resources, XHR) | `references/qml-javascript.md` |
| QML modules & imports (module/dir/JS imports, qualified namespaces, qmldir) | `references/qml-modules.md` |
| Copy-paste recipes (bar, clock, popup, tray, service bindings, lockscreen…) | `references/patterns.md` |
| Running, manifest, IPC, logs, live-reload, QML debugger | `references/cli-debugging.md` |

All paths are relative to this skill directory. The type data is bundled in
`assets/quickshell-types.json` (regenerable via `scripts/generate_type_reference.py`).

> **Always look up types before guessing.** Quickshell has 148 types across 18 modules.
> Run `./scripts/qs_lookup.py <Type>` or `./scripts/qs_lookup.py --search <term>` rather
> than inventing property names.

## Mental model

1. **One config = one `ShellRoot`.** Loaded from `~/.config/quickshell/shell.qml` by
   default, or via `qs -p <path>` / `qs -c <name>`. Only one shell root per config.
2. **Windows are children of the root.** Use `PanelWindow` for bars/widgets (anchored to
   screen edges, reserves space), `FloatingWindow` for normal app windows,
   `PopupWindow` for menus/tooltips anchored to an item, `WlrLayershell` (Wayland) when
   you need explicit layer control.
3. **Per-monitor windows use `Variants`.** `Variants` instantiates a `Component` once per
   item in a model. The standard pattern makes one window per screen.
4. **Everything is reactive.** Property bindings re-evaluate when their dependencies
   change. Drive UI from data properties, not the other way around.
5. **State lives in properties, scoped correctly.** IDs are file-local and *cannot* cross
   `Component`/singleton instance boundaries — lift shared state into properties on the
   root or a singleton. (This is the #1 source of bugs — see Pitfalls.)
6. **System integration comes from service singletons.** `Pipewire`, `Mpris`, `Networking`,
   `Bluetooth`, `UPower`, `SystemTray`, `Hyprland`, `DesktopEntries`, etc. are accessed by
   name without constructing them.

## Project layout

```
myshell/
├── shell.qml          # ShellRoot { ... }  (entry point; lowercase = not a type)
├── Bar.qml            # any Uppercase file is an implicit type, usable by neighbors
├── ClockWidget.qml
├── widgets/           # subfolder → `import "widgets" as W` (dir) or it's auto-imported if relative
└── manifest.conf      # optional: name = path  lines (# comments)
```

- Default base path: `~/.config/quickshell/` (`QS_BASE_PATH` env overrides).
- `~/.config/quickshell/shell.qml` → the `default` config (run with bare `qs`).
- `~/.config/quickshell/<name>/shell.qml` → run with `qs -c <name>`.
- A folder or arbitrary file works with `qs -p <path>`.
- `manifest.conf` maps `name = path` (relative or absolute); selected with `-c`/`-m`.
- Run `qs --current` to print the active path/config/manifest and what set them.

## Essential imports

```qml
import Quickshell                       // ShellRoot, PanelWindow, Variants, Quickshell, Scope, Singleton, Region…
import Quickshell.Io                    // Process, SplitParser, StdioCollector, FileView, Socket, IpcHandler
import Quickshell.Wayland               // WlrLayershell, WlSessionLock, ToplevelManager, IdleMonitor…
import Quickshell.Hyprland              // Hyprland IPC, GlobalShortcut, HyprlandFocusGrab
import Quickshell.Widgets               // IconImage, ClippingRectangle, WrapperRectangle…
import Quickshell.Services.Pipewire     // Pipewire singleton, PwNode…
import Quickshell.Services.Mpris        // Mpris singleton, MprisPlayer
import Quickshell.Services.Notifications// NotificationServer, Notification
import Quickshell.Services.SystemTray   // SystemTray singleton, SystemTrayItem
import QtQuick                          // Item, Rectangle, Text, Image… (the visual primitives)
import QtQuick.Layouts                  // RowLayout, ColumnLayout, GridLayout (nonzero spacing by default)
import QtQuick.Controls                 // Button, TextField, Slider… (use a style/theme or it looks native)
```

Module/namespace names must start uppercase. Prefer pinning quickshell module versions
(`import Quickshell.Io`) since quickshell's API changes more than Qt's.

## Minimal working bar

```qml
import Quickshell
import QtQuick

ShellRoot {
  Variants {
    model: Quickshell.screens            // one window per monitor
    PanelWindow {                        // delegate is Variants' default property
      property var modelData
      screen: modelData
      anchors { top: true; left: true; right: true }
      height: 30
      Text { anchors.centerIn: parent; text: "hello" }
    }
  }
}
```

Run with `qs -p .` (live-reloads on save). For a fixed single monitor you can drop
`Variants` and just put a `PanelWindow` under `ShellRoot`, but the `Variants` form is
preferred so the bar survives monitor hotplug.

## The core types you use constantly

- **`ShellRoot`** *(Quickshell)* — optional root. Its default property collects all your
  windows/objects. Has a readonly `settings` (QuickshellSettings).
- **`Scope`** *(Quickshell)* — non-visual container that propagates reloads to children in
  order. Use it as the root of a component file when you don't want a window, or to group
  objects that should reload together. Its default property is `children`.
- **`Singleton`** *(Quickshell)* — root for a `pragma Singleton` file. One instance, name
  accessible everywhere. Always pair `pragma Singleton` with a `Singleton { }` root.
- **`Quickshell`** *(Quickshell, singleton)* — global handle. Key members: `screens`
  (list<ShellScreen>, reactive), `env(name)`, `iconPath(name)/iconPath(name,size)`,
  `clipboardText`, `shellDir`/`dataDir`/`stateDir`/`cacheDir`/`configDir`, `reload()`,
  `watchFiles`, signals `reloadCompleted`/`reloadFailed`/`lastWindowClosed`.
- **`PanelWindow`** *(Quickshell)* — anchored bar/widget. Properties: `anchors`
  `{top,right,bottom,left: bool}`, `margins` `{top,right,bottom,left: int}`,
  `exclusiveZone: int`, `exclusionMode: ExclusionMode` (Auto/Normal/Ignore),
  `color`, `screen`, `mask` (Region), `focusable`, `aboveWindows`. Superclass `QsWindow`
  adds `width/height`, `implicitWidth/implicitHeight`, `visible`, `color`, `contentItem`,
  `devicePixelRatio`.
- **`FloatingWindow`** *(Quickshell)* — normal toplevel window: `title`, `minimized`,
  `maximized`, `fullscreen`, `minimumSize`/`maximumSize`, `parentWindow`,
  `startSystemMove()`/`startSystemResize()`.
- **`PopupWindow`** *(Quickshell)* — positioned via `anchor` (PopupAnchor): set
  `anchor.item` (or `anchor.window`) + `anchor.edges` + `anchor.gravity`; use
  `anchor.adjustment` (PopupAdjustment, e.g. `PopupAdjustment.All`) to keep it on screen.
  `grabFocus`, `visible`.
- **`Variants`** *(Quickshell)* — `model: list`, `delegate` (default property, a
  Component), injects each model item into the delegate's `modelData`. `instances`
  (readonly) lists current ones.
- **`LazyLoader`** *(Quickshell)* — async load: `active`/`activeAsync`, `loading`, `item`,
  `source` (URL) or `component` (Component, default property).
- **`Region`** *(Quickshell)* — composable click mask. `item` (geometry from an Item),
  `x/y/width/height`, `shape: RegionShape.Rect|Ellipse`, corner radii, `regions` (default
  list, additive), `intersection: Intersection.Combine|Subtract|Intersect|Xor`.
- **`ShellScreen`** *(Quickshell, uncreatable)* — `name`, `width`, `height`, `x`, `y`,
  `devicePixelRatio`, `logicalPixelDensity`, `model`, `serialNumber`, `primaryOrientation`.
- **`DesktopEntries`** *(Quickshell, singleton)* — `applications` (ObjectModel of
  DesktopEntry), `byId(id)`, `heuristicLookup(name)`. `DesktopEntry` has `name`, `icon`,
  `command` (list), `execute()`, `comment`, `genericName`, `categories`.

## Running commands & reading output (Quickshell.Io)

```qml
Process {
  id: dateProc
  command: ["date"]            // list of strings, NOT a shell line
  running: true
  stdout: SplitParser {        // emits `read` per chunk (default delimiter "\n")
    onRead: data => clock.text = data
  }
}
```

- `command` is a **list of arguments**. To use a shell: `["sh", "-c", "echo $PWD"]`.
  Never `["echo hello"]` (that's one arg).
- Drive periodic work with a `Timer` setting `proc.running = true` (re-runs if stopped),
  or call `proc.exec()`, `proc.startDetached()`, `proc.write(data)`, `proc.signal(n)`.
- Signals: `started`, `exited(exitCode: int, exitStatus: ...)`.
- `StdioCollector` buffers everything; read `text`/`data` (optionally `waitForEnd: true`).
- `FileView` reads/writes small files: `path`, `text`/`data`, `setText()`, watch via
  `watchChanges`. `JsonAdapter` parses JSON; `FileView`'s default property is `adapter`.
- `Socket` / `SocketServer` for unix sockets (e.g. Hyprland/i3 IPC). `IpcHandler` exposes
  functions to other quickshell instances (see `qs ipc`).

## Widgets & visuals

Quickshell reuses QtQuick primitives (`Item`, `Rectangle`, `Text`, `Image`,
`ColumnLayout`/`RowLayout`). Plus bundled `Quickshell.Widgets`:

- **`IconImage`** — themed icon image: `source: Quickshell.iconPath("audio-volume-high")`,
  `implicitSize`.
- **`ClippingRectangle`** / **`ClippingWrapperRectangle`** — Rectangle that clips children
  to its (rounded) border.
- **`WrapperRectangle`** / **`WrapperItem`** / **`WrapperManager`** — size/position a single
  visual child with margins.

Themed icons: `Quickshell.iconPath("name")` → a file path; or use an `image://icon/<name>`
URL in any `Image`/`IconImage`. `Quickshell.hasThemeIcon(name)` checks availability.

## Services (accessed via singletons)

Most system features are singletons you read/reactively bind to:

- **Pipewire** (`Quickshell.Services.Pipewire`): `Pipewire.defaultAudioSink`,
  `defaultAudioSource`, `nodes`, `links`. A `PwNode` has `.audio` (`volume`, `muted`).
  Use `PwObjectTracker { objects: [...] }` to bind a node so its props update.
- **Mpris** (`Quickshell.Services.Mpris`): `Mpris.players` (list<MprisPlayer>); each has
  `title`, `artist`, `playbackState`, `loopState`, `shuffle`, `position`, `play()`,
  `pause()`, `next()`, `previous()`.
- **Notifications** (`Quickshell.Services.Notifications`): create a `NotificationServer`
  to receive `Notification` objects (a daemon, not a reader).
- **SystemTray** (`Quickshell.Services.SystemTray`): `SystemTray.items`; each
  `SystemTrayItem` has `icon`, `title`, `tooltip`, a `menu` (DBusMenuHandle → QsMenu),
  `activated`/`clicked` signals.
- **Networking** / **Bluetooth** / **UPower** / **PowerProfiles**: devices/lists via their
  singletons (`Networking`, `Bluetooth`, `UPower`, `PowerProfiles`).
- **Hyprland** / **I3**: IPC singletons + event types (`Hyprland`, `I3`,
  `HyprlandWorkspace`, `I3Workspace`, …) and `GlobalShortcut`, focus grabs.
- **Polkit** / **Pam** / **Greetd**: `PolkitAgent`, `PamContext`, `Greetd`.

For exact members, look them up: `./scripts/qs_lookup.py Pipewire` etc.

## Wayland specifics (`Quickshell.Wayland`)

- **`WlrLayershell`** (subclass of `PanelWindow`) — adds `layer: WlrLayer` (Background,
  Bottom, Top, Overlay) and `keyboardFocus: WlrKeyboardFocus`. Use when you must render
  above fullscreen windows (`WlrLayer.Overlay`) or control input.
- **`WlSessionLock`** + **`WlSessionLockSurface`** — implement a lockscreen. Lock by
  setting `locked: true`; render a surface. Always unlock (`locked = false`) before
  `Qt.quit()` or the compositor shows an un-interactable fallback.
- **`ToplevelManager`** (singleton) — list of other apps' windows (`Toplevel`).
- **`ScreencopyView`** — show a live stream of another window/monitor.
- **`IdleMonitor`** / **`IdleInhibitor`** / **`ShortcutInhibitor`** / **`BackgroundEffect`**.

## Common pitfalls (read these)

1. **IDs don't cross `Component` instances.** `Variants`/`Repeater`/`LazyLoader` create
   components 0..N times; an `id` inside one is not reachable outside. **Symptom:**
   `ReferenceError: foo is not defined`. This is QML's dynamic-scoping rule — `id`s are
   **document-local**. **Fix:** lift the value into a property on the root/singleton and bind
   to it. Optionally add `pragma ComponentBehavior: Bound` so outer `id`s are guaranteed
   valid — but then delegates must take model data via `required property` (e.g.
   `required property var modelData`) rather than implicit injection. See
   `references/qml-documents.md`.
   ```qml
   ShellRoot {
     property string time          // shared, reachable everywhere
     Variants { model: Quickshell.screens
       PanelWindow { Text { text: time } }   // bind, don't reference an inner id
     }
     Process { /* ... */ stdout: SplitParser { onRead: d => time = d } }
   }
   ```
2. **`foo: foo` binds a property to itself.** Inside a component, an unqualified name
   resolves to the root; write `foo: root.foo` (or rely on root scope) to pass a value in.
3. **`required property` must be set** by the creator, or instantiation fails.
4. **Windows with no size render at 0×0.** Set `implicitWidth`/`implicitHeight` (preferred,
   respects layouts) or `width`/`height`, or anchor opposite edges to fill.
5. **`exclusiveZone` needs 1 or 3 anchors** to take effect; setting it forces
   `exclusionMode: ExclusionMode.Normal`.
6. **`Process.command` is an arg list.** `command: ["ls", "-la"]`, not `["ls -la"]`. For
   shell features use `["sh","-c", expr]`.
7. **Click-through / non-blocking window:** set `mask: Region {}` (empty region).
   Transparent background: `color: "transparent"`.
8. **Layouts have nonzero default spacing.** Set `spacing: 0` if you didn't expect gaps.
9. **Component sizes:** use `implicitWidth`/`implicitHeight` (base size for layouts), not
   `width`/`height`, unless the item will never be in a layout.
10. **Singletons:** add `pragma Singleton` *and* use `Singleton { }` as the root. Connect to
    singleton signals with a `Connections { target: TheSingleton; function onFoo() {...} }`.
11. **Reloads recreate objects.** Things you want to survive a reload belong in
    `PersistentProperties`, or be stored in `stateDir`/`dataDir`/`cacheDir`/`configDir`.
12. **Wayland vs X11:** `PanelWindow` works on both; some service modules are
    backend-specific (Hyprland/I3 IPC, WlSessionLock). Don't assume a feature exists —
    check the type.

See `references/patterns.md` for worked examples of each pitfall's fix.

## Running & debugging

- **Run:** `qs` (default config) · `qs -c <name>` · `qs -p <path>` · `qs -d` (daemonize) ·
  `qs -n` (quit if another instance of this config is already running).
- **Live reload** is automatic on file save (rebind via `Quickshell.watchFiles`). On a
  reload error you get `Quickshell.reloadFailed`; use `Quickshell.inhibitReloadPopup()`
  and the reload-popup example pattern for graceful handling.
- **Logs:** `qs log -f` (follow) · `qs log -t 100` (tail) · `-v`/`-vv` for INFO/DEBUG ·
  `--log-rules "category=true"`. Errors like `ReferenceError`/`TypeError` print with the
  QML file:line — read them.
- **Instances:** `qs list` (· `--json`) · `qs kill` (oldest by default; `-n` newest) ·
  `--pid <pid>` / `-i <id-prefix>`.
- **IPC:** define `IpcHandler { target: "foo"; function bar(...) {...} }`, then
  `qs ipc show`, `qs ipc call <target> <fn> [args…]`, `qs ipc wait/listen`, `qs ipc prop get`.
- **QML debugger:** `qs --debug <port> [--waitfordebug]`, attach Qt Creator / gamma-ray.

Full details: `references/cli-debugging.md`.

## Workflow checklist for a new feature

1. **Identify the type.** `./scripts/qs_lookup.py --search <concept>` → read its
   properties/signals.
2. **Pick the host.** New window → `PanelWindow`/`FloatingWindow`/`PopupWindow`. Per-screen
   → wrap in `Variants { model: Quickshell.screens }`. Async → `LazyLoader`. Shared state
   → a `Scope`/`Singleton` property.
3. **Wire data reactively.** Bind UI properties to source-of-truth properties; mutate the
   source in signal handlers / `Process`/`Timer` callbacks. Never reach across component
   boundaries with an id.
4. **Size it.** `implicitWidth`/`implicitHeight`, or anchors/fill.
5. **Run & iterate.** `qs -p .`, watch `qs log -f`, fix the `ReferenceError`s.

## Generating / refreshing the type data

The bundled API reflects a specific quickshell version. To regenerate from newer
quickshell source (requires the `quickshell-docs` typegen built against the source):

```bash
# in quickshell-docs: just typedocs   →  produces data/modules/
./scripts/generate_type_reference.py <data/modules> references/type-reference.md assets/quickshell-types.json
```
