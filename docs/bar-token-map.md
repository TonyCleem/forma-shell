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
| battery critical / telemetry critical | error | `Theme.error` | — | opaque; also critical gauge accent, icon and value | mapped |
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
| Content Peek width | layout | `AmbientLayout.peekLayout()` | — | natural width up to maxWidth; no fixed icon count | content peek |
| Content Peek edge | presentation | `gap + cell/2` at a hidden edge | — | half of the next/previous icon; no reserved zone | content peek |
| Content Peek clip | presentation | MultiEffect alpha mask | rounded inner capsule | clips only viewport content; no fade/stroke/indicator | content peek |
| window auto-reveal | interaction | `peekLayout.scrollOffset` + `Motion.ambientFocus` | — | focused icon fully visible; centred where possible | content peek |
| max visible windows | responsive | `AmbientLayout.peekLayout()` | — | fills available width; Content Peek handles the boundary | content peek |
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
| telemetry capsule | layout | `Metrics.gaugeSize` (24), `gaugeInset` (4), `gaugeIconSize` (12), `Metrics.islandHeight` (32) | — | concentric left ring: capsule R16 = ring outer R11 + inset 5 (border 1 + visible gap 4); visible ring 22, stroke 2.0, full circle from 12 o'clock, round caps | new correction |
| telemetry metric value | layout | `Metrics.gaugeValueGap` (4), `gaugeMetricGap` (4), `gaugeTextInset` (8) | — | fixed slots CPU 28 / RAM 42 / Temp 22; value right of each gauge; 4 px between metrics | new correction |
| telemetry value typography | typography | `Typography.bodySize` (11) / medium / `tnum` | — | `Theme.foreground`; unavailable `Theme.foregroundMuted` | new correction |
| telemetry critical thresholds | state | `TelemetryService.cpuCriticalThreshold` 0.90, `ramCriticalThreshold` 0.90, `temperatureCriticalThreshold` 90 °C | — | ready sensors only; red accent + breathing halo | new correction |
| telemetry critical halo | glow | `Theme.opacityTelemetryCritical` (0.40), `Metrics.telemetryCriticalGlowRadius` (15), `SoftHalo` hollow | — | 30 × 30 overlay centered on the gauge, inner R 11 → outer R 15, inside the 32 px capsule | new correction |
| telemetry critical motion | motion | `Motion.telemetryCriticalCycle` 2800 ms, `Motion.telemetryCriticalFade` 600 ms | — | shared cosine breath; `reduceMotion` steady halo | new correction |
| media compact | responsive | `Metrics.mediaCompactWidth` (132) | — | title shortened at tiny | new correction |
| media buttons closer | media | `Metrics.mediaControl` (16), `mediaControlGap` (0), `mediaControlBacking` (18), `mediaControlIcon` (16) | — | three 16 × 32 hit cells, 18 px hover disc, 16 px filled macOS-proportioned glyphs (2/3 grid; cap 8.7 px) | media correction |
| media control interaction | media | `Metrics.mediaControlHoverScale` (0.80), `mediaControlPressedScale` (0.88), `Motion.fast` (120 ms) | — | hover disc opacity/scale + `surfaceHover`, glyph → `primary`, pressed `surfacePressed` + 0.88; disabled `foregroundMuted × opacityDisabled` | media correction |
| media control glyphs | icons | `Icon.qml` `play`/`pause`/`previous`/`next` | — | 24-grid × 2/3; height 13 units (8.7 px); play ≈7.8 px wide, pause bars ≈2.5 px + gap ≈1.5 px, prev/next mirror ≈9.8 px; rounded corners 1.4–2.0 units; tooltips `Previous track`/`Play`/`Pause`/`Next track` | media correction |
| cover circle + frame | media | `Metrics.mediaCover` (20), `mediaCoverRadius` (10), `mediaRingSize` (26), `mediaRingRadius` (13), `mediaRingStroke` (2) | — | circular cover inside concentric circular progress ring; 13 = 10 + 3; capsule R16 − ring R13 = 3 | media correction |
| media progress ring | media | `MediaService.trackPosition` / `trackLength` / `progress` | `Theme.primary` on `foreground × opacityTrack` | circular track + 12 o'clock clockwise fill, round caps; 250 ms local tick while playing | media correction |
| media title slot | layout | `Metrics.mediaTitleGap` (8), `mediaTitleWidth` (78), `mediaTitleCompactWidth` (42), `mediaTitleControlGap` (2) | — | sum 2*3 + 26 + 8 + 78 + 2 + 48 = 168; compact 132; truncated title centered in slot | media correction |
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
