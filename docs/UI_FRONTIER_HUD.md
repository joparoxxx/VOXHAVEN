# Frontier HUD — mobile UX pass (2026-12-01)

Source workflow: [team-ui](https://github.com/Donchitos/Claude-Code-Game-Studios/blob/main/.claude/skills/team-ui/SKILL.md), adapted to the repository's autonomous development policy. Single-agent review, not a Claude multi-agent execution. Base 9e9227f5ded12bb1a6a31c448f7b5ac25aa28122.

## Context and input audit
- Game concept: equivalent present in README and GAME_MASTER_PLAN; design/gdd/game-concept.md and design/game-brief.md absent.
- Player journey: design/player-journey.md absent; existing README gameplay loop is the working reference.
- UI requirements: present in README, master plan, gameplay-design skill and existing controls tests; design/ux/hud.md absent.
- Formal interaction-pattern library absent. Reuse existing actual code/gesture contract; document below.
- design/accessibility-requirements.md absent. Assume basic text labels, visible focus, redundant selected-state cues and 48 logical-pixel touch target; this is not an owner-committed tier.

## UX and visual specification
Top edge: title, optional diagnostics/debug, population and resource/work queue summary.
Middle: unobstructed world interaction; no full-screen input-catching Control.
Bottom edge: named active mode, primary Pan/Mine/Select/Place, Tools/Profile/Camera/Save, contextual depth and clear-preview, zoom/speed, feedback. Existing Frontier pixel atlas, cream/ink text and utility/primary button roles; no added textures, blur or per-frame layout work. Flow containers wrap as width allows. No new mechanics.

## Interaction patterns
- Mode buttons are toggles with visual selected state and a text mode label. Selecting gameplay tools exits pivot mode; Camera ON reserves taps for pivot, OFF permits work.
- One finger drag pans; two fingers orbit/pinch. Select: two corner taps, second Select press exits and clears preview only; desktop drag remains. Clear Preview never removes queued jobs.
- Depth group is shown in Mine/Select or when a preview exists (except camera pivot); material selector only in Place with camera off. Secondary actions remain in the existing menu. No new save fields.
- Non-interactive root ignores mouse; docked panels stop input. Existing dialogs and world gesture handlers remain authoritative.

## Review / acceptance
Source review: implementation follows the above layout and uses the existing CanvasLayer/Control/Theme. Automated regression assertions added to controls_test; exact revision pinned CI pending. Local Godot, visual screenshot, portrait/landscape and cutout/safe area, keyboard-only/gamepad-only, physical touch, contrast measurements and FPS: NOT RUN. Accessibility: NOT ASSESSED — no committed tier (design/accessibility-requirements.md absent). No localization system migration in this pass; existing English strings retained. Independent engine, UX and art review not executed. No complete-polish verdict until runtime/layout review. Next: inspect exact-commit CI and test 16:9, wide and narrow Android layouts, UI touch fallthrough, selection and Place on device; address failures before APK delivery.
