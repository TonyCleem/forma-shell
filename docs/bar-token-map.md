# Bar token map

Crosswalk from the supplied visual reference and the subsequent corrections to the canonical tokens in `theme/`. The HTML/CSS column is intentionally `—`: no approved HTML prototype exists; the QML theme is the single source of truth.

| Reference / requirement | Semantic role | Canonical token | CSS | QML / conversion | Status |
| --- | --- | --- | --- | --- | --- |
| no shared bar; separate islands | surface variant | `Theme.surfaceVariant` | — | `#A61C2425` dark, `#B8FFFFFF` light | mapped |
| tooltip floating surface | surface | `Theme.surface` | — | `#CC192021` dark, `#EFFFFFFF` light | mapped |
| hover on Ambient window tiles | interaction | `Theme.surfaceHover` | — | 12% white dark, 8% black light | mapped |
| pressed button | interaction | `Theme.surfacePressed` | — | 18% white dark, 14% black light | mapped |
| time/date/icons | foreground | `Theme.foreground` | — | opaque | mapped |
| date/weather/disabled | secondary text | `Theme.foregroundMuted` | — | opaque | mapped |
| media cover ring | accent | `Theme.primary` | — | opaque | mapped |
| temperature, brightness | warm accent | `Theme.secondary` | — | opaque | mapped |
| fallback cover | cool accent | `Theme.accent` | — | opaque | mapped |
| island border | outline | `Theme.outline` | — | 10% white dark, 12% black light | mapped |
| ring track, separators | separator | `Theme.separator` | — | 8% white dark, 8% black light | mapped |
| battery healthy | success | `Theme.success` | — | opaque | mapped |
| battery low | warning | `Theme.warning` | — | opaque | mapped |
| battery critical | error | `Theme.error` | — | opaque | mapped |
| `01:20` | display type | `Typography.displaySize` (16) / semibold | — | QML font pixelSize 16 | mapped |
| `Sun 13`, `−5°` | body type | `Typography.bodySize` (11) / medium | — | QML font pixelSize 11 | mapped |
| media title | title type | `Typography.titleSize` (12) / medium | — | QML font pixelSize 12 | mapped |
| notification count, battery | label | `Typography.labelSize` (10) / semibold | — | QML font pixelSize 10 | mapped |
| island height | island | `Metrics.islandHeight` (32) | — | logical px | compact correction |
| edge inset | screen margin | `Metrics.screenMargin` (6) | — | logical px | compact correction |
| inner inset | content padding | `Metrics.panelPadding` (4) | — | logical px | compact correction |
| within-area spacing | item gap | `Metrics.itemGap` (6) | — | logical px | compact correction |
| between areas | group gap | `Metrics.groupGap` (24 min) | — | flexible spacers | mapped |
| island radius | radius | `Metrics.controlRadius` (16) / height ÷ 2 | — | logical px | mapped |
| interface icons | icon set | `Icon` 24-grid, line 2.0 | — | Canvas | mapped |
| real app icons | Ambient windows | `IconResolver` + `Metrics.ambientWindowIcon` (18) | — | one tile per real window | new requirement |
| Ambient outer capsule | surface | `Metrics.ambientHeight` (32), `Metrics.outerPadding` (10), radius 16 | — | `Theme.surfaceVariant` + `outline` | new correction |
| active capsule contour inset | layout | `Metrics.capsuleContourInset` (3) | — | active window capsule at an edge; vertical gap matches | pure halo |
| Ambient dot | workspace state | `Metrics.dotSize` (8) | — | empty `opacityWorkspaceEmpty` 0.10 / occupied `opacityWorkspaceOccupied` 0.30 / hover `opacityHover` 0.90 / active empty 1.0 `foreground`; all dots 8 px | pure halo |
| Ambient slot gap | layout | `Metrics.workspaceSpacing` (10) | — | logical px | new correction |
| Pure Halo disc | active empty workspace | `Metrics.ambientHaloSize` (16) | `Theme.surfacePressed` | solid compact circle centered on dot 8; slot stays 8 | pure halo |
| active empty slot | layout | `Metrics.dotSize` (8) | — | same width as every dot; halo is overlay | pure halo |
| nested window capsule | layout | `Metrics.capsuleHeight` (26), `ambientNestedPadding` (1) | `Theme.surfaceHover` | radius `min(width,height)/2`, edge inset 11 | pure halo |
| window cell / active backing | focus | `Metrics.ambientWindowCell` (22 cell) / `Metrics.ambientActiveBackingSize` (26 highlight) | `Theme.surfacePressed` | neutral translucent circle under the untouched icon | pure halo |
| window gap | layout | `Metrics.ambientWindowGap` (5) | — | logical px | new correction |
| overflow edge zones | interaction | `ambientOverflowZone` (16) | — | reserved on both sides only when maxWidth is exhausted | hover reveal |
| overflow chevrons | interaction | `ambientOverflowChevron` (10), `ambientOverflowStroke` (1.5), `ambientOverflowHitHeight` (24) | `Theme.foreground` | overlay chevrons, round caps/joins, no surface/border/shadow | hover reveal |
| overflow edge mask | presentation | `ambientOverflowFade` (14) | alpha-only gradient | MultiEffect on viewport content only; never blurs or covers the surface | hover reveal |
| overflow navigation | interaction | inner wheel/touchpad + hover chevrons | — | chevron scrolls one position without focus change; wheel keeps stepWindow; event consumed | hover reveal |
| max visible windows | responsive | `AmbientLayout.layout()` | — | fills all available width; overflow reserves two 16 px edge zones | hover reveal |
| window order | layout | `lastIpcObject.at` x → y → address | — | compositor-spatial, not launch order | new correction |
| focus identity | state | normalized Hyprland window address | — | activewindowv2 / initial activewindow | new correction |
| workspace scroll | interaction | `MouseArea.onWheel` + `angleDelta`/`pixelDelta` | — | outer capsule; one step per gesture | new correction |
| window scroll | interaction | inner `MouseArea.onWheel` + `ambientFocus` | — | cycles windows, consumes event, auto-reveals | new correction |
| cursor-stable focus | interaction | `cursor:no_warps` around focus dispatcher | — | applies to window and workspace focus | new correction |
| adaptive center anchor | layout | actual `leftSection.x + width`, `rightSection.x` | — | central calculation in CenterGroup | new correction |
| center safe gap | layout | `Metrics.centerSafeGap` (8) | — | logical px | new correction |
| center movement | layout | group x follows actual width each frame | — | no lag/overshoot during capsule expansion | new correction |
| ambient width adaptation | layout | `target ambient width` + Search | — | Search follows actual width | new correction |
| workspace hover | interaction | color only on inactive dot | — | contrast changes; diameter stays 8, no layout change | pure halo |
| workspace hover timing | motion | `Motion.workspaceHoverIn` 140 / `Out` 160, OutCubic | — | color only | pure halo |
| workspace hit target | interaction | whole Ambient capsule → nearest slot | — | includes gaps and padding | new correction |
| Pure Halo fade | motion | `Motion.ambientFade` 180 ms, OutCubic | — | halo opacity only; dot size stays 8 | pure halo |
| Ambient expansion | motion | `Motion.ambientExpand` 280 ms, OutCubic | — | slot/nested width | new correction |
| Ambient focus | motion | `Motion.ambientFocus` 260 ms, OutCubic | — | active window backing / window strip | pure halo |
| Ambient fade | motion | `Motion.ambientFade` 180 ms | — | halo, dots, icons, shell, content reveal | pure halo |
| media compact | responsive | `Metrics.mediaCompactWidth` (132) | — | title shortened at tiny | new correction |
| media buttons closer | media | `Metrics.mediaControl` (17), spacing 2 | — | logical px | new correction |
| cover circle | media | `Metrics.mediaCover` (26) | — | logical px | compact correction |
| motion | hover | `Motion.fast` (120 ms) | — | QML animation | mapped |
| blur | layer rule | Hyprland `blur=true`, `ignore_alpha=0.1` | — | compositor-native | implemented |

## Unmatched / deliberate deviations

- `#AARRGGBB` is used instead of CSS `#RRGGBBAA`; conversion is explicit in the palette.
- Island height is 32 instead of 44 from the reference board; this is the explicit 14″ compact correction.
- The outer bar surface from the mockup is not implemented: the correction requires independent islands.
- The Ambient capsule deliberately shows running windows instead of fixed sample entries; multiple windows of one application are separate tiles.
- Real app icons are resolved from installed icon files first; the Qt icon provider is a fallback because it returned a generic texture for some hicolor icons.
- Weather values, media metadata and window lists are live data, not tokens.
- Tooltips are not part of the reference; they reuse `Theme.surface`, `Theme.outline` and the tooltip metrics.

## Collision checks

- `primary` covers the media cover ring and accent emphasis. Ambient active backing and Pure Halo are neutral `surfacePressed`, so app icons keep their own colors.
- `secondary` and `warning` share an amber hue in dark mode but remain distinct roles.
- No widget defines a color outside `theme/`; `transparent` is used only for window/effect transparency.
