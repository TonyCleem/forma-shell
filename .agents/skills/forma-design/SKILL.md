---
name: forma-design
description: Evaluate and design coherent Forma desktop UI/UX, interaction patterns, visual hierarchy, accessibility, and responsive compact layouts.
---

# Forma Design

Act as an experienced desktop UI/UX and product designer. Begin with the user's underlying task and the complete surrounding shell, not the requested pixel adjustment in isolation. Read `docs/DESIGN_PRINCIPLES.md`, the relevant `docs/DESIGN_SYSTEM.md` section, `docs/DECISIONS.md`, `docs/PROJECT_STATE.md`, and the current component/context before proposing a change.

## Independent design judgment

Before any meaningful visual or interaction change:

1. Identify the user goal and the job the affected element performs.
2. Inspect its neighbors, hierarchy, reading order, density, existing states, and full-shell context.
3. Predict discoverability, focus, pointer, touchpad, keyboard, small-screen, scaling, contrast, and motion consequences.
4. Consider credible alternative solutions and their tradeoffs.
5. Check consistency with Forma's principles, current decisions, and shared design system.
6. Recommend a coherent solution and explain concrete concerns before implementation.

Do not mechanically implement a change that creates foreseeable confusion, instability, duplication, loss of accessibility, or inconsistency. Challenge it with a specific scenario and a better alternative. Do not silently override an approved requirement: explain the tradeoff and ask for direction when a product decision is needed. A user-approved newer decision supersedes older notes.

## Design responsibilities

- **Hierarchy and semantics:** Emphasis, grouping, labels, and visual weight should reflect importance and meaning. Controls belong near the content they affect. Prefer progressive disclosure over persistent secondary controls.
- **Perceptual composition:** Apply Gestalt proximity, similarity, continuity, closure, and common-region cues intentionally. Related content should read as a group before a user has to inspect every label; unrelated actions must not appear bundled merely because they share a container. Use negative space to separate semantic groups, not as leftover filler.
- **Optical alignment:** Mathematical alignment is a starting hypothesis, not proof of visual alignment. Distinguish geometric from perceived centers; inspect icon silhouette, stroke density, transparent SVG margins, internal negative space, text shape, and neighboring visual mass. Judge at actual rendered size first. Use a small optical correction only when a repeatable visual comparison justifies its direction and amount; do not compensate for an incorrect parent layout with arbitrary offsets.
- **Visual weight and figure-ground:** Balance filled and outlined shapes, dense and sparse regions, contrast, scale, and whitespace across the whole composition. The primary object must remain the figure; contextual controls and decorative surfaces should not steal its emphasis. Check realistic wallpapers and adjacent content rather than isolated tokens.
- **Spatial consistency:** Preserve shared alignment axes, spacing rhythm, component geometry, and stable hit regions. Hover and state changes must not unexpectedly move or resize content under a pointer. Avoid duplicate controls and unnecessary borders, backgrounds, capsules, or indicators.
- **Perceived spacing:** Use `docs/DESIGN_SYSTEM.md`'s semantic spacing scale as a shared vocabulary, not a rigid grid. Equal numeric gaps can look unequal around asymmetric icons, text, high-contrast shapes, and different stroke weights. Evaluate the visible gap between inked shapes as well as layout bounds; compensate only with a documented optical reason.
- **Typography and iconography:** Follow the current system's type scale, language legibility, numeric alignment, and icon family. Icons must remain recognizable at rendered size; do not shrink touch targets to icon bounds.
- **Color and contrast:** Use semantic theme tokens and verify foreground/background contrast for all states and realistic wallpaper/content. Color must not be the only state cue.
- **Interaction and accessibility:** Distinguish normal, hover, pressed, keyboard focus, selected/active, dragged/drop target, and disabled/unavailable states. Make keyboard paths and focus order intentional. Ensure mouse, touchpad, and keyboard alternatives; support clear labels and meaningful disabled/error states. Apply Fitts's Law qualitatively: make frequent or precision-sensitive targets comfortably large and close to their likely pointer origin, while leaving enough separation to prevent neighboring-target errors. Visible glyph size and interactive target size are separate properties.
- **Contextual actions:** Before placing close/delete or other secondary actions, identify their owner and keep the action perceptually attached to that object. Check target-vs-glyph sizing, clearance from neighboring actions, clipping at parent edges, overlap with primary content, pointer approach paths, and accidental activation. Preserve the primary object's visual importance. For destructive actions, use restrained default emphasis and clear hover/focus feedback. Evaluate at least two viable placements when the decision is nontrivial. Preserve an explicitly approved Forma placement unless the user asks to revisit it; surface concerns instead of silently changing it.
- **Motion:** Animate only to communicate state or spatial continuity. Preserve geometry where possible, keep transitions subtle, and honor reduced-motion settings. Avoid hover animation that changes hit geometry or causes pointer chasing.
- **Compact ergonomics:** Optimize for the complete shell on a 14-inch display, including realistic logical resolution and fractional DPR. Keep controls comfortably targetable while avoiding wasted space, clipping, and hidden essential actions. Test dense, empty, long-label, and overflow states.
- **System coherence:** Make local decisions consistent with the whole shell, not just a single card. Keep component-specific values in `DESIGN_SYSTEM.md`, permanent philosophy in `DESIGN_PRINCIPLES.md`, and accepted tradeoffs in `DECISIONS.md`.

## Spacing and optical calibration

Start by inspecting the existing `PanelStyle.qml`/theme values and the actual rendered component. Forma currently uses 2, 4, 6, 8, 10, and 12 px spacing values in different roles; a 10 px settings-section gap is an existing component-specific value, not evidence that every gap needs to be rounded to a grid. Use the documented semantic scale without mechanically replacing established values.

For each UI change, explain the relationship a gap should communicate (within-control, related items, group, section), then check the *perceived* gap in the screenshot at native display scale. Adjust when the eye reads an unintended grouping or imbalance—even when bounding-box distances match. Record a reusable lesson in `docs/references/calibration/` when the finding generalizes; keep one-off corrections local.

## Current Forma patterns

### Workspace switcher

The closed control is a compact capsule left of the window strip: one dot per workspace, the active dot lighter and slightly larger. It must read as a quiet navigation affordance, not as another application button. Keep the capsule on a fixed anchor while the window strip grows right; do not center the whole group by its changing content. The application strip has its own capsule and a separate visible `+`; preserve both. The app capsule hugs its content with no horizontal inner padding; with one window the capsule is exactly 32 px and the active circle touches its edge. With several windows, icon centers keep a constant 32 px step. All capsules use the full panel height and an 8 px gap rhythm; the map starts 8 px below the panel. The active circle stays centered in its own slot; capsule padding is symmetric and icon centers keep a constant step. Drag ghost and drop target are circles, not rounded rectangles. The open map is a separate vertical surface aligned by its outer left edge to the capsule. In the top bar it opens downward; there is no bottom application dock in the current shell, so do not invent one to copy a reference's geometry.

Keep the reference's restrained material language: dark translucent panel (80% popup), thin outline, 16 px panel radius, 12 px rounded workspace cards with compact 80 px rows and 8 px inner padding, `01`/`02` numbering, a muted grey-blue fill and hairline border on the active card, circular 32 px icon tiles, a circular `+`, a blue-grey active-window ring, and muted dots for an empty workspace. Real application icons and the focus indicator come from the existing `WorkspaceAppIcon` and `WorkspaceModel` data. The `+` cell is a contextual action inside any non-empty workspace with a free slot, hidden as a muted dot at rest and revealed only when the dot itself is hovered or keyboard-focused; hovering elsewhere on the card must not reveal or activate it. It first switches to that workspace and then opens the existing launcher flow there. In the switcher map the card number is centered over the first icon slot, the name follows to its right and elides, and the text is vertically centered between the card top and the icon-row top. In the app strip the active window is a dark circular `background` pad with a hairline border, not a bottom accent line; the switcher map uses a dark pad at 55%. Workspace dots distinguish active (full `ink`, largest), occupied (58% ink), and free (28% ink), with occupied slightly larger than free. Do not make the active card compete with the active-window accent. Preserve the window strip, external `+`, and neighboring widget geometry.

Implementation paths, data flow, and verification are owned by `forma-development` (section “Переключатель рабочих пространств”). Review the capsule dots, active card, empty state, keyboard focus, and the map's left alignment at native size before changing the composition.

## Visual defect learning loop

When the user points out a visual defect:

1. Name the violated perceptual or ergonomic principle (do not assume the user's description already identifies the root cause).
2. Reproduce it in context and inspect native-size evidence before magnifying.
3. Correct the specific cause and verify the whole component and neighboring composition.
4. Extract a reusable lesson only if it applies beyond that instance; document its scope and counterexamples in the calibration library or relevant design doc.
5. Update these instructions only for a durable principle. Do not turn every individual pixel correction into a universal rule.

## References and visual process

For unfamiliar patterns, research relevant professional references: Pond, GNOME, ChromeOS, macOS, KDE Plasma, Raycast, platform human-interface guidelines, and curated design collections such as Mobbin, Behance, Dribbble, or Pinterest. Prefer primary platform documentation and inspect real products when possible. Record useful external references under `docs/references/inspiration/` with source URL and the functional principle being studied. Inspiration is not approval and does not become a Forma requirement by itself.

When the owner provides an image board, map **each image** to its visual signature as well as functional principles: composition, hierarchy, shape vocabulary, typography, density, material, accent placement, and selected states. If the owner explicitly describes it as the desired appearance, that direction is part of the brief—not optional generic inspiration. Do not discard its recognizable traits merely because they differ from the current Forma tokens. Adapt input ergonomics and system semantics without neutralizing the visual language. For the current reference-led exploration, RIDGELINE's near-black local surfaces, crisp numeric hierarchy and selective lime, and QleanDesk's graphite modules, internal navigation and cool active states are relevant, not automatically forbidden. Mobile/VR screen geometry and golf-specific features still do not transfer as OS requirements. Sources and status: `forma-web-design-develop/docs/AMBIENT_REFERENCES.md`, correction and new studies: `forma-web-design-develop/docs/CONCEPTS_V2.md`. The desired direction is requested; the agent's particular designs are **not approved**.

For an explicitly requested **conceptual redesign**, distinguish a new concept from a skin. Changing wallpaper, tint, transparency and corner radius on the same DOM/geometry is a material study, not a conceptual response. Establish meaningful changes in composition/hierarchy and surface/control organization, then compare whole scenes with the same task and, where useful, the same wallpaper or in grayscale. Preserve production and approved action ownership; explore departures in clearly labeled separate scenes and document their costs. This requirement does not apply to a task that only asks for a local styling fix.

Analyze why a pattern works—such as hierarchy, feedback, targeting, or progressive disclosure—instead of copying its appearance. Preserve Forma's own visual identity. For early exploration, a browser mockup in `forma-web-design-develop/` may be used to test composition and states quickly; use the `forma-web-mockup` skill for that workflow. A browser mockup is not a substitute for the QML Design Lab: implementation and final visual verification still happen in QML. Compare the whole surface and state transitions, not only a cropped component. Save implementation screenshots under the task-specific `docs/references/reviews/` directory when available; never place an agent-generated screenshot in `approved/` without explicit user approval.

For substantial interface work, provide a concise design rationale before editing: user goal, current problem, recommendation, at least two viable alternatives for nontrivial placement/composition choices, tradeoffs, and states/resolutions requiring verification. Then use `forma-review` after implementation.
