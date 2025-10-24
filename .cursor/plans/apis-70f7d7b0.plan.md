<!-- 70f7d7b0-ac46-42b6-b4fe-5a1343f95617 4028caf7-b72f-4a54-ab80-ca062166c7aa -->
# Apis MVP Playability — Surgical Edits

## Scope

Enable a minimal but satisfying Apis loop: place comb next to anchors, build Storage/Resin from the palette, see cap/upkeep on HUD, start with a small honey buffer, show claimed anchors visually, and slightly speed up early economy.

## Changes by file

### 1) Build Palette: add Storage/Resin buttons

- File: `scenes/ui/BuildPalette.tscn`
- Add two `Button` nodes under `Margin/VBox`:
  - `Storage` with text "Storage"
  - `Resin` with text "Resin"
- Script `src/ui/BuildPalette.gd` already wires optional nodes `Margin/VBox/Storage` and `Margin/VBox/Resin` and tooltips. No script change needed.

### 2) Enforce comb adjacency and anchor rule (Apis)

- File: `src/sim/BuildSystem.gd`
- Add a private validator `_can_place_comb_adjacent_or_anchor(hex: Vector2i) -> bool`:
  - If `placed.size() == 0`: return true only if `Hex._hex_distance(hex, a) <= 1` for any `a` in `world_node.map_data.anchors`.
  - Else: return true only if any neighbor of `hex` is contained in `placed`.
- In `place_comb(hex)`, call the validator and abort if invalid.

### 3) HUD: show Cap and Waggle upkeep

- File: `scenes/ui/HUD.tscn`
- Add two `Label` nodes under `Margin/VBox`:
  - `Cap` (initial text "Cap: 0")
  - `Upkeep` (initial text "Waggle upkeep: 0/min")
- Script `src/ui/Hud.gd` already updates these labels when present; no script change needed.

### 4) Start with a small honey buffer

- File: `src/sim/ResourceSystem.gd`
- Set `@export var honey: float = 50.0` (was 0.0) for immediate buildability.

### 5) Visual feedback for claimed anchors

- File: `src/world/World.gd`
- After `_recompute_claimed_anchors()`, push claimed anchors to hex map:
  - `hex_map.set("**claimed_anchors**", claimed_anchors)
  - `hex_map.queue_redraw()`
- File: `src/world/HexMap.gd`
- Add `var __claimed_anchors__: Dictionary = {}`
- In `_draw()`, after drawing anchors, draw a subtle ring around those with `true` in `__claimed_anchors__` (e.g., golden circle slightly larger than anchor dot).

### 6) Early economy nudge (tiny, reversible)

- File: `src/factions/apis/WorkerBee.gd`
- Increase carry caps: `carry_cap_nectar` 10.0 → 12.0; `carry_cap_pollen` 6.0 → 8.0.
- File: `src/world/FlowerField.gd`
- Slightly increase `nectar_regen_per_min` (20.0 → 24.0) to shorten the first trips.

### 7) Help text: placement rule and new buttons

- File: `scenes/ui/HUD.tscn`
- Update `HelpPanel/VBox/Body.text` to include:
  - “First comb must be next to an anchor; later comb must touch existing comb.”
  - “Use Storage and Resin buttons in the Build Palette.”

## Acceptance

- Build palette shows Comb / Storage / Resin with tooltips; clicks set build mode.
- First comb places only within 1 hex of an anchor; subsequent comb only adjacent to existing comb.
- HUD shows Honey Cap and Waggle upkeep by default.
- Claimed anchors get a visible ring after nearby comb placement.
- New game starts with ~50 Honey; at least one comb and one storage can be placed immediately (given current costs).
- Early loop feels faster (~20–40s sooner to first enclosure) via small carry/regen buffs.
- Help text reflects adjacency rule and buttons.

### To-dos

- [ ] Add Storage and Resin buttons to BuildPalette.tscn
- [ ] Enforce comb adjacency and anchor rule in BuildSystem.gd
- [ ] Add Cap and Upkeep labels to HUD.tscn
- [ ] Set initial honey to 50 in ResourceSystem.gd
- [ ] Push and render claimed anchors ring in HexMap
- [ ] Increase worker carry and flower nectar regen slightly
- [ ] Update HUD help text for adjacency and new buttons