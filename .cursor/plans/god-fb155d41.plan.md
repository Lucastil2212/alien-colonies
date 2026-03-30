---
name: Alien Colonies — Godot 4 + GDScript (Apis MVP) Implementation Plan
overview: ""
todos:
  - id: 44b57582-72d9-46c2-9f94-7ede57273e10
    content: Initialize Godot 4 project, Main.tscn, input map, camera controls
    status: pending
  - id: 4b29c449-f141-4bdd-ab42-962d345ce98d
    content: Implement axial hex math, renderer, grid picking
    status: pending
  - id: 3000f22d-18e0-4ef9-913f-4a8eef6f8e86
    content: Noise-based height/moisture, biome tagging, anchors placement
    status: pending
  - id: 0e234c20-0a9a-4ca8-a2b0-3715596b73fa
    content: Implement Nectar/Pollen nodes with regen; Honey/Brood conversion
    status: pending
  - id: 58adb766-8ec9-4b43-801d-3589caf738e0
    content: Create Worker/Guard/Drone/Queen scenes and state machines
    status: pending
  - id: 6e56956e-4d86-43b9-b29f-19240e3ed928
    content: VectorField + A→B corridor placement, decay/upkeep, movement boost
    status: pending
  - id: 8c1bd0b8-4482-43d3-8532-05f04f5ac5ce
    content: Comb tile placement, enclosure detection, bonuses, costs
    status: pending
  - id: 0cff36c4-a280-4944-a15c-223d7b384b95
    content: HUD bars for Honey/Pollen/Brood; messages; timer
    status: pending
  - id: c0acf1c4-4457-49aa-9780-a32cf591bb3b
    content: Build menu, ghost previews, validation, undo window
    status: pending
  - id: a91d0c4a-8630-42dc-ae8e-1922db975f3f
    content: "Overlays: waggle vectors, moisture, spore; toggle cycle"
    status: pending
  - id: 1b835b3d-360b-46db-94a3-89c5b920b396
    content: Space-colonization growth, spore towers, DoT/slow field
    status: pending
  - id: 5192f991-c586-4452-8ac1-3bbb11700c74
    content: Colony score calc, survive N minutes, queen death defeat
    status: pending
  - id: 5e39fde5-9370-4361-8569-86015c96cfac
    content: Optimize update cadence, pooling, field resolution, LOD
    status: pending
  - id: 87958910-5768-4f83-aad0-dafd71db1a4d
    content: Deterministic RNG wrapper and replay seed UI
    status: pending
isProject: false
---

# Alien Colonies — Godot 4 + GDScript (Apis MVP) Implementation Plan

## Scope (First Playable)

- One small procedurally generated map (height + moisture + 1–2 biomes + 3–5 anchors)
- Playable Apis loop: harvest (nectar/pollen) → convert (honey/brood) → build (comb/enclosures) → defend (guards/drones minimal)
- Waggle corridors as a vector field for flyers
- Simple Mycelium AI (slow creep + spore tower hazard)
- Minimal UI: resource bars, build palette, heatmap toggles
- Win/Lose: reach colony score OR survive N minutes

## Project Structure

- project root
  - `project.godot`
  - `scenes/`
    - `Main.tscn` (entry)
    - `World.tscn` (tilemap/hex renderer + systems)
    - `ui/HUD.tscn`, `ui/BuildPalette.tscn`
    - `apis/` (unit + building scenes)
      - `WorkerBee.tscn`, `GuardBee.tscn`, `DroneBee.tscn`, `QueenBee.tscn`
      - `CombTile.tscn`, `StorageCell.tscn`, `BroodCell.tscn`, `GuardPerch.tscn`, `ResinBurner.tscn`, `CoolingComb.tscn`
    - `mycelium/SporeTower.tscn`, `mycelium/HyphaLink.tscn`, `mycelium/FruitingBody.tscn`
  - `src/`
    - `core/Hex.gd` (axial coords, neighbors, rings, line)
    - `core/SeededRng.gd` (deterministic RNG wrapper)
    - `core/Noise.gd` (height/moisture helpers)
    - `world/MapGen.gd` (noise-based map + anchors)
    - `world/Heatmap.gd` (scalar fields: moisture/spore)
    - `world/VectorField.gd` (waggle corridors)
    - `sim/ResourceSystem.gd` (nectar/pollen/honey)
    - `sim/BuildSystem.gd` (hex comb placement, enclosure detection, costs)
    - `sim/UnitController.gd` (simple steering/tasking for flyers)
    - `sim/ScoreSystem.gd` (colony score, win/lose)
    - `factions/apis/ApisFaction.gd` (state machine, unit spawns, upgrades stub)
    - `factions/apis/WaggleSystem.gd` (A→B waypoint corridors → vector field)
    - `ai/MyceliumAI.gd` (space-colonization growth + spore towers)
    - `ui/Hud.gd` (bars, timers, messages), `ui/BuildPalette.gd` (buttons, ghost previews)
  - `data/`
    - `units/apis/*.tres` (Resource-based unit definitions)
    - `buildings/apis/*.tres` (costs, HP, effects)
    - `config/balance.tres` (knobs per GDD 12.x)

## Key Systems & Notes

- Hex grid: axial (q,r) with `Hex.gd` utilities; overlays for heatmaps (pheromone later).
- MapGen: Perlin/Simplex height + moisture → biome tagging; place anchors (flower fields) and hazard seeds.
- Resources: flowers have Nectar/Pollen pools with regen; workers carry Caps; returning converts Nectar→Honey and Pollen→Brood.
- Building: place hex tiles; detect closed enclosures; apply enclosure bonuses; spend Honey.
- Waggle corridors: temporary VectorField along segments A→B; decay unless upkeep.
- Units: simple state machine (Idle→Navigate→Harvest→Return→Deposit); Guards/Drones for local defense.
- Mycelium AI: slow hyphal growth biased to moisture; place Spore Towers at degree≥k; apply DoT/slow in radius.
- UI: HUD bars (Honey, Pollen, Nectar in network), brood meter; build palette; heatmap toggle (waggle vectors, moisture, spore).
- Win/Lose: target Colony Score or survive N minutes; Queen death triggers defeat timer.

## Essential Interfaces (concise)

- Hex axial helpers (`src/core/Hex.gd`):
```gdscript
class_name Hex
static func neighbors(q:int, r:int) -> PackedVector2Array:
    return PackedVector2Array([
        Vector2(q+1,r), Vector2(q+1,r-1), Vector2(q,r-1),
        Vector2(q-1,r), Vector2(q-1,r+1), Vector2(q,r+1)
    ])
```

- Waggle corridor imprint (`src/world/VectorField.gd`):
```gdscript
func imprint_segment(a:Vector2, b:Vector2, radius:float, alpha:float) -> void:
    var dir := (b - a).normalized()
    for cell in rasterize_line_hex(a, b):
        for p in cells_in_radius(cell, radius):
            field[p] = field.get(p, Vector2.ZERO).lerp(dir, alpha)
```

- Mycelium step (`src/ai/MyceliumAI.gd`):
```gdscript
func grow_step():
    for h in hubs:
        var attractors := sample_moisture(h, R)
        var dir := weighted_dir(h, attractors)
        if dir.length() > theta:
            spawn_hypha(h + step * dir)
```


## Milestones (mapping to GDD 13: M0–M3)

- M0 (Day 1–2): Godot project, camera, hex grid & renderer, map gen+anchors, deterministic seeds.
- M1 (Day 3–5): Apis loop: workers harvest/return, honey/pollen conversion, comb building with enclosure logic, waggle corridors, minimal HUD & palette.
- M2 (Day 6–8): Mycelium AI growth + spore hazard, win/lose, heatmap overlays, basic effects.
- M3 (Day 9–10): Polish FP, performance pass, small balance tune, seed replay.

## Acceptance Criteria

- New seed → play Apis loop → survive/score → end screen.
- Heatmap toggles: waggle vectors, moisture, spore.
- 60 FPS on mid-range Linux; deterministic seed replay of growth/routes.