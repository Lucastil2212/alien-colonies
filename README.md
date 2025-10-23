# Alien Colonies (Godot 4, GDScript)

A fast, readable colony strategy prototype where Apis (bees) harvest nectar/pollen, build hex-comb, and contend with creeping mycelium.

## Requirements
- Godot 4.x (tested on 4.5)
- Linux desktop (tested on Ubuntu)

## Run
```bash
godot4 --path /home/lucas/alien-colonies
```
Or open the project in the Godot editor and press F5.

## Controls
- Camera: WASD/arrow keys
- Zoom: Q/E
- Heatmap cycle: H (Biome → Waggle placeholder → Moisture placeholder → Spore)
- Waggle corridor: R (pick start) → right-click to end
- Build comb: open Build Palette → Build Comb, then click hex (or hold B + left-click)
- Undo last build: Build Palette → Undo

## Gameplay (MVP)
- Bees auto-harvest from flower anchors (nectar→honey, pollen→brood)
- Build hex-comb; closed areas increase honey cap
- Waggle corridors speed flyers; cost small upkeep (honey/min)
- Mycelium spreads toward moisture, emits spore fields (slow + DoT)
- Win: reach Colony Score target (honey + brood + claimed anchors)
- Lose: Queen lost (short defeat timer)

## Seed & Replay
HUD includes a seed input with New Seed and Restart Seed to regenerate or replay the current seed deterministically.

## Performance Notes
- Field updates and overlays are throttled (5 Hz) to avoid CPU spikes
- Enclosure recompute is debounced and bounded to local area after each build

## Project Structure
- `scenes/` entry + world + UI
- `src/core/` hex math, noise, RNG
- `src/world/` worldgen, vector/spore fields
- `src/sim/` resources, building
- `src/factions/apis/` units
- `src/ai/` mycelium

## License
MIT
