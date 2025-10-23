<!-- c8e0ba53-6c89-43dc-92bf-c9015cca78ed 658bbbb9-2984-44a9-9216-4f9c9722800d -->
# Colony Score + Unit Health & Spore DoT (MVP)

## Overview

Implement a Colony Score win condition combining honey, brood, and controlled anchors; add simple health to units and apply spore DoT/slow. Update HUD to display score and replace the survive-N-minutes win check.

## Scope of Changes

- World systems: score calculation, anchor control detection, updated win check
- UI: HUD shows current score and target
- Units: add HP to Worker/Guard/Drone/Queen, apply spore DoT and slow consistently

## Implementation Steps

### 1) Colony Score system

- Add to `src/world/World.gd`:
  - `@export var score_target: int = 400` (tunable)
  - `@export var score_w_honey: float = 1.0`, `score_w_brood: float = 1.0`, `score_w_anchor: float = 100.0`
  - Track `claimed_anchors: Dictionary` keyed by `Vector2i -> bool`
  - A throttled method (e.g., every 1s) to detect claimed anchors: an anchor is claimed if any comb tile is within radius 1 of the anchor hex (`BuildSystem.placed.keys()`).
  - `compute_colony_score()` returns weighted sum: `honey*wh + brood*wb + num_claimed*wa`.
  - In `_process`, recompute score periodically and send to HUD. In `_check_win_lose`, replace victory check with `if score >= score_target`.

### 2) HUD updates

- `scenes/ui/HUD.tscn`: add a `Label` named `Score` under the existing VBox.
- `src/ui/Hud.gd`:
  - Add `@onready var score_label: Label = $Margin/VBox/Score`
  - Add `func set_score(score: int, target: int) -> void` to display `Score: X / Target`.
  - `World.gd` calls `hud.set_score(current_score, score_target)` on updates.

### 3) Unit health + spore DoT

- Minimal inline health per unit (keeps dependencies small now, can refactor to `Health.gd` later):
  - `WorkerBee.gd`: `@export var max_hp: int = 40`, `var hp: float = max_hp`.
  - `GuardBee.gd`: `max_hp = 65`; `DroneBee.gd`: `max_hp = 80`; `QueenBee.gd`: `max_hp = 300`.
  - Shared helper in each: `func apply_damage(d: float): hp = max(0, hp - d); if hp == 0: queue_free()`.
- Spore DoT application:
  - Workers: in `_move_towards`, replace honey drain with `apply_damage(spore_dot_per_sec * delta)`. Keep `spore_slow_factor` for slow.
  - Guards/Drone: add slow + DoT check in `_process` using the same hex lookup logic as Worker; if in spore field, apply damage and slow movement (Guard patrol circle radius speed adjusted, Drone bob speed or simply ignore movement slow if trivial).
  - Queen: in `_process`, if current hex has spore intensity, apply DoT; when dead, existing world defeat check triggers.

### 4) Victory/defeat

- `World.gd` `_check_win_lose()`:
  - Victory: `if compute_colony_score() >= score_target: _end_game(true)`
  - Defeat: unchanged (queen missing triggers defeat timer).
- Optional: keep `survive_minutes` but ignore if `score_target > 0` to make Colony Score primary.

### 5) Balancing knobs

- Expose in Inspector for quick tuning: `score_target`, weights, spore DoT per unit (default 1 DPS), slow factor (default 0.6).

## Notes & Snippets

- Anchor claim check (radius 1):
```gdscript
func _is_anchor_claimed(a: Vector2i) -> bool:
  for h in build_system.placed.keys():
    if Hex._hex_distance(a, h) <= 1:
      return true
  return false
```

- Score computation:
```gdscript
func compute_colony_score() -> int:
  var rs = resource_system
  var honey: float = rs.get("honey") if rs.has_method("get") else float(rs.get("honey"))
  var brood: float = rs.get("brood") if rs.has_method("get") else float(rs.get("brood"))
  var anchors_claimed := 0
  for a in map_data.anchors:
    if claimed_anchors.get(a, false): anchors_claimed += 1
  return int(honey * score_w_honey + brood * score_w_brood + anchors_claimed * score_w_anchor)
```


## Out of scope (later)

- Guard combat, Drone pulse interactions, Storage/Brood cell buildings, polished enclosure bonuses.
- Faction switch and Formica systems.

### To-dos

- [ ] Add score weights/target and compute score in World.gd
- [ ] Detect and track claimed anchors near comb tiles (radius 1)
- [ ] Add Score label to HUD and update via set_score
- [ ] Add HP and spore DoT to WorkerBee.gd
- [ ] Add HP and spore DoT to GuardBee, DroneBee, QueenBee
- [ ] Replace survive-minutes with Colony Score win check
- [ ] Expose weights, target, DoT, slow factors as exports
- [ ] Update README to reflect Colony Score win condition