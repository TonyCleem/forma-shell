---
name: forma-review
description: Critically review Forma QML changes for visual quality, geometry, interactions, accessibility, regressions, and evidence-backed verification.
---

# Forma Review

Review the implementation, not its author's confidence. Read the relevant principles, system tokens, architecture, approved references, current decisions, and the changed-file diff. Treat successful QML parsing or compilation as necessary evidence only—not proof of visual quality or correct behavior.

## Mandatory review for significant UI work

1. Launch the actual Forma shell or the real-component Design Lab appropriate to the change. Use the documented command and environment; do not substitute a hand-built mock. A browser mockup from `forma-web-design-develop/` may inform the review as preliminary exploration, but it never verifies QML behavior or visual correctness.
2. Capture screenshots whenever the environment permits. Store temporary/historical evidence by task and component under `docs/references/reviews/<task>/`; include before/after and important states where useful. Do not commit excessive or unrelated binary captures.
3. Compare with user-approved references in `docs/references/approved/` and the design system. If no approved reference exists, say so; exploratory/inspiration material is not an approved baseline.
   When owner-supplied inspiration images are present, review against their **transferable principles**, not pixel-for-pixel likeness. Distinguish photographed/rendered marketing concepts from OS controls; report if a mockup imports a dashboard's density, a mobile/VR target size, or copyrighted imagery into the desktop without justification. See `forma-web-design-develop/docs/AMBIENT_REFERENCES.md` for the current unapproved direction.
   If the brief explicitly requests a new concept, also verify that the reference's recognizable composition, hierarchy and component language survived adaptation. Compare silhouettes and the same task on a common background. Reject a wallpaper/transparency/palette-only change presented as a conceptual redesign. Do not confuse a requested visual direction with approval of the agent's particular solution.
4. Inspect the complete interface at target logical sizes/DPR, not only the edited crop. At native resolution first, assess optical alignment, perceived spacing, visual weight, figure-ground, semantic grouping, hierarchy, density, clipping/overflow, text/icon rendering, contrast, state geometry, and the balance of neighboring groups. Only then magnify for pixel-level diagnosis; magnification must not replace judgment at actual use size.
5. Exercise actual interactions for affected paths: pointer and keyboard focus/order, hover/pressed/selected/disabled states, Tab/Enter/Escape, touchpad/wheel where applicable, drag threshold/cancel/drop, and reduced motion. Check target acquisition, visible glyph vs hit-area size, neighboring target clearance, pointer path, spatial stability, clipping, and the chance of accidental activation.
6. Test functional behavior and likely regressions. For Niri/system integration, run in a real Niri session and observe actual IPC/events and service failure behavior. A static demo proves only its simulated/rendered state.
7. List concrete visual, interaction, accessibility, code-quality, and functional findings. Fix issues within scope, then repeat the relevant launch, screenshot inspection, and interaction checks.

For the workspace switcher, additionally verify:

- the closed capsule has exactly one dot per workspace, with the active dot larger/lighter, and updates after a Niri hotkey or external workspace change;
- the capsule keeps a fixed anchor when the window count changes; the window strip grows right and has its own capsule plus a visible external `+`; all capsules use the full panel height, share an 8 px gap rhythm, and the map sits 8 px below the panel; the active circle stays in its slot and icon centers keep an even 32 px step; with one window the capsule is exactly 32 px and the active circle touches its edge;
- the active window is a dark circular pad with a hairline border, not only an underline; occupied workspace dots are visibly stronger than free dots but weaker than the active dot; spacing inside the app capsule and the gap to the separate `+` match the reference at native size;
- the map's outer left edge aligns to the capsule and opens in the available direction (below the top bar in the current shell); the map surface is translucent (80% popup), its icon tiles and `+` are circles, and the active window has the blue-grey focus ring;
- active, hover, keyboard-focus, empty, overflow, and `+` states are distinct; the active card uses the approved grey-blue fill and border rather than competing with the active-window accent;
- empty workspaces show muted dots and no add action; `+` is a muted dot at rest and appears only when the dot itself is hovered/keyboard-focused, not when the rest of the card is hovered; it must work for any non-empty card with a free slot and must switch to that workspace before opening the launcher; the card number is centered over the first icon slot, the name follows and elides, and the text is vertically centered in the top band;
- clicking a card switches workspace by stable ID and closes the map; repeat capsule click, outside click, and Escape close it;
- window drag between workspaces and workspace reordering still work in the switcher map; do not accept a read-only replacement. The drag ghost and drop target must be circular, not rounded rectangles. The map may open Niri Overview only during drag, not on a simple open;
- the window strip, external `+`, and other widgets keep their geometry and behavior. Do not treat the `workspaceSwitcher` and the `workspaces` drag editor as the same surface in code, even though they share `SpatialOverview`.

Implementation paths, data flow, and test commands are in `forma-development` (section “Переключатель рабочих пространств”). Use the live shell for pointer/keyboard behavior and Design Lab only for rendering and synthetic state.

For simple nonvisual changes, keep the review proportionate: inspect the diff, run relevant checks, and record any unavailable integration test without launching the entire visual matrix.

For every UI change, make the perceptual assessment explicit rather than reducing review to pixel coordinates:

- **Optical alignment:** compare visible ink/shape centers, not just `x/y/width/height`. Check icon silhouette, stroke thickness, transparent source margins, internal negative space, text baseline, and perceived mass at native rendered size. Any optical offset must have a visual reason; don't “fix” it by blindly nudging the child.
- **Spacing and Gestalt:** use the semantic tokens and existing component geometry, then inspect whether proximity, similarity, common region, and whitespace communicate the intended groups. Equal numeric gaps need not look equal; unequal gaps need not be defects if they clarify hierarchy.
- **Balance and figure-ground:** verify the primary content remains dominant, whitespace is purposeful, and contrast/surface treatment separates foreground from background without excess decoration.
- **Contextual actions:** identify the action's owner. Compare at least two viable positions for nontrivial decisions and evaluate association, hit target vs glyph, clearance from neighbors, parent clipping, overlap, pointer path, discoverability, and accidental activation. A destructive secondary action must not compete with its primary object. Preserve approved placements unless the user explicitly reopens that decision; document the concern and ask rather than silently overriding it.
- **Native-size then magnified:** first judge the full interface at its actual logical resolution and DPR. Magnify only to diagnose stroke/edge/spacing details, then return to native scale to ensure the proposed fix improves the actual experience.

## Review lenses

- **Visual:** composition, semantic hierarchy, Gestalt grouping, optical alignment, perceived spacing, negative space, figure-ground, visual weight/balance, typography, icon clarity, contrast, information density, small-display fit, fractional-scale sharpness, state distinction, and stable geometry.
- **Interaction:** hit regions and target size, target clearance, pointer acquisition and origin distance, accidental activation risk, contextual-action ownership, pointer stability, input ownership, hover transitions, focus visibility/order, keyboard alternatives, touchpad and mouse paths, cancellation, errors, and reduced motion. For the workspace switcher, separately check capsule dots, card selection, outside/Escape/repeat close, hotkey reactivity, and empty/add states.
- **Accessibility:** legible text, non-color state cues, focus, understandable labels, predictable controls, and no essential action discoverable only by hover.
- **System/design compliance:** shared tokens, approved decisions, current architecture, no duplicate controls/surfaces, no reintroduction of removed features, and no unexplained deviation from references.
- **Code quality/regression:** root cause fixed, explicit state/data flow, typed QML properties, lifecycle and resource handling, event reactivity, bounded process/polling work, correct API version, and adjacent use cases still work.

## Evidence and reporting

Keep review records concise in `docs/references/reviews/<task>/review.md`: task/component, shell or lab mode, logical size and DPR/theme, captured states, commands, observed findings, fixes/recheck, and limitations. Capture automatically when tools/session allow. If screenshot capture or live interaction is unavailable, state that precisely; request user-provided visual evidence only when it is necessary to decide or complete the review.

Every report must distinguish:

- **Implemented** — code/configuration changed.
- **Visually verified** — screenshots or live UI were actually inspected, with context.
- **Functionally verified** — actual input/system behavior was observed.
- **Untested** — scenarios not performed and why.

Never claim screenshots, interactions, live Niri IPC, or unavailable tests were performed based only on source inspection, QML validation, a browser mockup, a demonstration mock, or an earlier project note. Do not mark an agent's own implementation as approved. Only explicit user approval can promote a capture to `docs/references/approved/`.

When the user identifies a visual defect, connect it to the root perceptual principle, fix and recheck the specific component, then add a scoped reusable lesson to `docs/references/calibration/` or the relevant design documentation. Generalize only when evidence supports reuse; do not create an inflexible global rule from a one-off correction.
