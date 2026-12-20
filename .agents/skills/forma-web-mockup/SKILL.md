---
name: forma-web-mockup
description: Build and review browser-based UX/UI mockups of Forma desktop shell surfaces in forma-web-design-develop, then hand approved decisions to QML.
---

# Forma Web Mockup

Use this skill when the owner wants to explore a Forma interface as a browser mockup before changing QML, or when an agent needs to propose a complex desktop-shell composition that can be inspected and corrected quickly.

The mockup is an **exploration artifact**, not a working shell and not a source of truth. `shell/` QML/Quickshell remains the only production implementation.

## Required context

Read, in order:

1. `AGENTS.md` and `docs/PROJECT_STATE.md`
2. `docs/DESIGN_PRINCIPLES.md`
3. the relevant `docs/DESIGN_SYSTEM.md` sections
4. `docs/DECISIONS.md`
5. `forma-web-design-develop/AGENTS.md`
6. `forma-web-design-develop/docs/UX_UI_PRINCIPLES.md`
7. `forma-web-design-develop/docs/MOCKUP_SPEC.md`
8. `forma-web-design-develop/docs/REVIEW_CHECKLIST.md`
9. `forma-web-design-develop/docs/PROMPT_TEMPLATE.md`
10. the current QML component and its neighbors that the mockup represents

Do not design in a vacuum. The mockup must reflect Forma's actual geometry, tokens, hierarchy, and surrounding shell.

## Working directory

All browser mockup work happens in `forma-web-design-develop/`.

```bash
./forma-web-design-develop/scripts/serve.sh
```

Open `http://127.0.0.1:4173/`. For a clean scene without lab controls use `http://127.0.0.1:4173/?stage=1`.

Capture native-size evidence:

```bash
./forma-web-design-develop/scripts/screenshot.sh <name> 1536 864
```

## Non-negotiable rules

- Static HTML/CSS/JS only. Do not add Node, npm, React, Tailwind, a bundler, or a CDN unless the owner explicitly approves a dependency.
- Use `tokens.css`; do not invent a parallel palette, radius scale, or type scale. If a token is missing, explain why and propose a design-system change.
- Show the target surface in its real context, with realistic neighboring content.
- Build complex, realistic scenes: full shell, real data density, multiple states, overflow, error, loading, empty, keyboard focus, and drag/drop when relevant.
- Simulate behavior so the owner can test the scenario, not only look at a picture.
- Mark demonstration data and simulated actions honestly. Never present a JS toggle as a real Niri, Throne, NetworkManager, PipeWire, systemd, or VPN integration.
- Keep the scene stable at 1280×720, 1536×864, and 1920×1080; check dark/light and Compact/Comfort.
- Never move a mockup screenshot into `docs/references/approved/` without explicit owner approval.
- Never copy HTML/CSS into `shell/`. The final implementation is QML.
- For an image-led direction, document what transfers from each reference and what does not. Use locally owned or already included imagery; do not hotlink/copy Behance screenshots or assume permission to reuse a reference wallpaper. If proposing new palette roles, scope them to named **exploratory variants** and document how they differ from `tokens.css`/`PanelStyle.qml`; do not silently promote them to the production design system.
- For atmospheric/translucent studies, review the *whole desktop*: wallpaper focal point, windows, top panel, cards and popovers must remain separable and legible together. Check the same composition over detailed and bright wallpaper regions, with blur unsupported, and in dark/light modes. Glass is a material treatment, not a reason to fade text, shrink targets or decorate every nested surface.
- For an explicitly requested conceptual redesign, treat existing tokens/geometry as the baseline, not a reason to erase the reference's style. Use isolated named scenes for proposals that change the layout and component language; document deviations and do not overwrite the baseline. A palette-only overlay does not satisfy this brief. Include a same-task comparison and an option to remove wallpaper as a confounding variable. The Field/Studio correction is recorded in `docs/CONCEPTS_V2.md` in the sandbox.

## Design bar

Act as a senior OS-level UX/UI designer and frontend developer. The result must read as part of a desktop shell, not a landing page or SaaS dashboard.

Before building a nontrivial composition:

1. State the user's task, the primary object, and the primary action.
2. Inspect the current component, its neighbors, and existing decisions.
3. Propose 2–3 viable compositions or placements with tradeoffs.
4. Choose one and explain the reasoning in perceptual terms: hierarchy, grouping, proximity, optical alignment, target size, pointer path, accidental activation, and motion.
5. Build and verify states at native size first, then magnify only for diagnosis.

Do not reduce quality to save effort. A simpler mockup is acceptable only when the task is genuinely simple; otherwise build the full surrounding scene and stress it with real states.

## Process

1. Read context and current QML.
2. Define the scenario and the states to demonstrate.
3. Propose alternatives when the composition or action placement is nontrivial.
4. Build in `forma-web-design-develop/` using the existing `index.html`, `styles.css`, `app.js`, `tokens.css`, fonts, and icons. Add a scene file only when the existing page would become unmanageable.
5. Run the local server.
6. Verify in Firefox at the required sizes and themes; capture screenshots.
7. Review with `docs/REVIEW_CHECKLIST.md` and report:
   - what was designed and why;
   - alternatives considered;
   - where the mockup is;
   - which states and sizes were checked;
   - what is demonstration vs. real;
   - open questions for the owner.
8. After owner approval, hand the composition to QML via `forma-development`; verify the real shell via `forma-review`.

## Relationship to other skills

- `forma-design` owns the design judgment and Forma principles.
- `forma-review` owns evidence-based review. A browser mockup is preliminary evidence, not visual verification of QML.
- `forma-development` owns QML/Quickshell implementation. The current workspace switcher is implemented by `WorkspaceSwitcher.qml` plus `SpatialOverview.qml`/`MinimapWorkspace.qml` in `switcherMode`; read that section before proposing a replacement, and do not treat a browser scene as its source of truth.
- This skill owns the browser exploration workflow and the `forma-web-design-develop/` sandbox.

If the owner asks for a production change, do not stop at the mockup. Implement it in QML after approval.
