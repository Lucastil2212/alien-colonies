# Alien Colonies — Concept & GDD v0.1

> Draft owner: Lucas Tilford  
> Platform: Linux desktop (Steam)  
> Visual style: Abstract, geometry-forward 2D (with optional 2.5D later)  
> IDE: Cursor  
> Engine candidates: Godot 4 (GDScript/C#) or Bevy (Rust)  
> Build focus: Singleplayer & 2–3 player skirmish (local/online)

---

## 1) High-level pitch
A geometry-driven colony strategy/simulation where players command alien eusocial species inspired by **bees** and **ants**. Each species expresses its real-world strengths through gameable systems: flight & pollination (bees), pheromone pathfinding & vertical construction (ants). A third force (fungal network / viral swarm / environmental AI) provides pressure, area control, and dynamic hazards. Win by growing, adapting, and outmaneuvering rivals across a procedurally generated world.

**Game pillars**
1. **Biology as rules** — simple, legible systems derived from real behaviors.
2. **Geometry as play** — hex hives vs circular mounds vs spreading networks.
3. **Living world** — climate, seasons, disasters, and competition shape the map.
4. **Short readable loops → deep mastery** — micro-decisions add up to macro strategy.

---

## 2) Factions (working names)

### 2.1 Apis (Bee-like, flying & pollinating)
- **Core fantasy**: Aerial foragers building **hex-comb** superstructures around a **Queen**.
- **Primary resources**: **Nectar** → **Honey** (energy/store), **Pollen** (brood/upgrades).
- **Economy loop**: scout flowers → collect nectar/pollen → return to hive → craft honey → expand hex-comb tiles → unlock caste upgrades.
- **Build geometry**: **Hex grid**; comb expansion buffs adjacency (e.g., +efficiency per enclosed hex cell, capillary bonuses for storage runs).
- **Units / castes** (evolution tiers):
  - **Workers** (T1–T3): carry capacity, flight endurance, waggle-signal range.
  - **Drones** (T2–T3): limited combat/escort; stabilize air-corridors.
  - **Guards** (T2–T3): melee/poison burst; interceptors near hive.
  - **Queen**: production focus, lays brood; risk = lose → collapse.
- **Unique mechanics**: **Waggle paths** (soft, temporary air “lanes” increasing speed), **Pollination multipliers** (improve flower yields and biome prosperity), **Honey-comb synergies** (closed hexes grant storage & defense bonuses).

### 2.2 Formica (Ant-like, ground-bound & vertical)
- **Core fantasy**: Ground logistics, **pheromone pathing**, and **circular/stacked** mounds.
- **Primary resources**: **Forage** (protein/sugar mix), **Soil** (construction), **Chitin** (upgrades/armor).
- **Economy loop**: explore → lay pheromone trails → haul resources → excavate/build rings → specialize castes.
- **Build geometry**: **Circle packing** at ground level; **vertical rings** in layers (2.5D column). Rings provide area auras; central shafts accelerate flow.
- **Units / castes**:
  - **Workers** (T1–T3): pheromone emission radius, haul weight.
  - **Soldiers** (T2–T3): tanky melee, tunnel control.
  - **Engineers** (T2–T3): speed-build rings/ramps; set one-way gates.
  - **Queen**: brood rate, tunnel expansion modifier.
- **Unique mechanics**: **Pheromone fields** (diffuse/decay vectors that guide agents), **Overland caravans** (convoys with formation buffs), **Burrow networks** (fast travel; vulnerable to floods/quakes).

### 2.3 Third force options (pick one or rotate by map)
1) **Mycelium Network (fungal)** — emergent control & area denial.
   - **Geometry**: branching filaments, **Voronoi/Delaunay**-like mesh.
   - **Behavior**: spreads toward moisture/nutrients; builds **spore towers** (DoT clouds), **hyphal bridges** (slow enemy movement), **fruiting bodies** (burst resource nodes on harvest or explode on damage).
   - **Tension**: creeping encroachment, supply line pressure, map chokepoints.
   - **Counterplay**: fire, controlled burns, antifungal resin (bees), acidic bite (ants).

2) **Viral Swarm (nanophage)** — fast, bursty outbreaks.
   - **Geometry**: cellular clusters; **contagion rings**.
   - **Behavior**: erupts from **hosts** (dead units, decaying plants), creates quarantine zones, mutates resistances.
   - **Tension**: spike threats & micro-containment puzzles.
   - **Counterplay**: disinfectant pheromone, honey antiseptic zones, sacrificial tunnels.

3) **Environmental AI (hazards only)** — climate & disasters act as the third agent.
   - **Systems**: seasons (bloom cycles), storms (wind grounds bees; floods collapse tunnels), heatwaves (honey spoilage risk), cold snaps (brood slow), meteor spores (random infestations).

**Recommendation (v0.1)**: Start with **Mycelium Network** as a semi-autonomous opponent (AI-controlled 3rd “player”). It’s readable geometrically, algorithmically tractable, and offers persistent positional pressure without complex micromanagement.

---

## 3) Core game loop (per faction)
1. **Explore** (scout for flowers/forage/moisture).
2. **Claim** (lay waggle lanes or pheromone trails; secure build spots).
3. **Harvest** (optimize carrying, convoying, and multipliers).
4. **Convert** (process → honey/soil/chitin/spore mass).
5. **Build & Upgrade** (comb rings / mound rings / hyphae hubs).
6. **Defend & Disrupt** (intercept, raid, quarantine, controlled burns).
7. **Scale** (expand territory, unlock castes, survive seasons).

**Win conditions (mode-dependent)**
- **Prosperity**: reach target **Colony Score** (honey stores + brood health + biome prosperity).
- **Territorial**: control % of map anchors (flower meadows, oases, nutrient basins).
- **Queen’s Reign**: maintain both Queen survival and growth thresholds for N seasons.

**Loss conditions**
- Queen death, starvation collapse, or total structure loss.

---

## 4) World sim & geometry
- **Map generation**: noise-based height + moisture (Perlin/Simplex + Worley), then scatter **biome patches** (flower fields, rocky ridges, wetlands). Place **anchors** (rich nodes/chokepoints) and **hazard seeds** (fungal clusters).
- **Grids & fields**:
  - Bees: **Hex grid** overlay; comb must attach to existing comb/anchor points.
  - Ants: **Disc packing** at surface; **layered rings** vertically; tunnels as graph edges.
  - Mycelium: **Graph growth** via **space colonization algorithm** (attractors = moisture/organic matter).
- **Fields**: **Pheromone scalar field** per trail type (food, danger, path), **Waggle vector field** for air routes, **Moisture/Temperature** scalar fields.
- **Seasons**: Bloom amplitude affects nectar; rainfall changes flood risk; temperature gates brood rates.

---

## 5) Systems detail (MVP rules)

### 5.1 Pollination (Apis)
- Flowers have **Nectar** (E) & **Pollen** (P) pools; regenerate per day-night cycle.
- Worker collects up to **Cap**; each visit increases **Local Bloom** multiplier up to **BloomMax**.
- Returning with Pollen increments **Brood Meter**; Honey converts to **Comb HP / Storage** when spent on build.

**Waggle Path**: players place waypoints A→B; creates a **temporary vector corridor** giving +Speed and -Energy cost to flyers in range; decay over time or upkeep with dances.

### 5.2 Pheromone pathing (Formica)
- Trails are **overlay fields** with diffusion **D** and decay **λ**.
- Ants sample local gradients to choose direction; Engineers can deploy **one-way gates**.
- Caravans: if N ants follow same trail within **τ**, they get **Convoy Buff** (carry + speed, but vulnerable to AoE).

### 5.3 Structure building
- **Apis**: place hex tiles; **enclosures** grant passive bonuses (storage/armor/production) based on perimeter.
- **Formica**: place **ring segments**; full rings grant **aura** (haul speed, soldier armor). **Vertical stacks** unlock tiered auras.
- **Mycelium**: grows edges from hubs to attractors; player (if playable later) places **nutrient dumps** to redirect growth; as AI it prefers damp shade and unclaimed anchors.

### 5.4 Combat & hazards (lightweight MVP)
- **Bees**: Guards with short-range sting (DoT), Drones as interceptors.
- **Ants**: Soldiers with armor, flank bonus in tunnels.
- **Mycelium**: Spore clouds (slow + DoT), hyphal snares (root).
- **Environment**: windstorms (ground flyers), rain/floods (collapse tunnels), heatwaves (honey spoilage unless cooled).

---

## 6) Game modes
- **Skirmish**: 2–3 players or vs AI; map seeds; adjustable seasons/hazards.
- **Survival**: endure escalating hazard intensity for N seasons.
- **Scenario**: curated maps (e.g., “Drought Year”, “Spore Tide”).

---

## 7) Tech, tools & pipelines
- **Engine** (recommended): **Godot 4** for rapid iteration, Linux-friendly, great for abstract 2D/2.5D, easy pathing/tiles.
  - Language: **GDScript** (fast prototyping) then optional C# modules.
  - **Steamworks**: use GodotSteam or native plugin for achievements & matchmaking later.
- **Alt**: **Bevy (Rust)** for ECS-first simulation clarity; strong for fields/graphs; more boilerplate upfront.
- **Data**: JSON/TOML for unit/upgrade tables; deterministic seeds for maps.
- **Build**: CI with itch/Steam upload; headless sim mode for AI tests.

---

## 8) First Playable (FP) spec (6–10 days of focused work)
**Goal**: One small map; singleplayer vs simple Mycelium AI; either Apis or Formica playable.

**Must-have**
- Procedural map (height, moisture, 1–2 biomes, 3–5 anchors).
- One faction fully looped: harvest → convert → build → defend.
- Mycelium growth AI (slow creep + spore tower hazard).
- Win/Lose: colony score target OR survive 10 minutes.
- Minimal UI: resource bars, build palette, minimap or heatmap toggle.

**Nice-to-have**
- Season cycle, one disaster (storm OR flood), basic save/load.

---

## 9) Algorithms (pseudocode, MVP)

### 9.1 Pheromone diffusion/decay (per trail type)
```
for each cell c:
  field[c] = field[c] * (1 - lambda)
  for each neighbor n of c:
    field[c] += D * (field[n] - field[c])
```
Ant steering:
```
heading = argmax(direction) over neighbors(direction) of field value
if random() < wander_rate: heading = random_neighbor()
move(heading)
```

### 9.2 Waggle corridor (vector field)
```
for segment (A->B):
  for cell along segment within radius r:
    vfield[cell] = lerp(vfield[cell], normalize(B-A), alpha)
    decay over time: vfield *= (1 - lambda)
```

### 9.3 Mycelium growth (space colonization)
```
for each hub h:
  attractors = moisture-rich samples within radius R
  dir = normalize(sum((a - h) / (dist(h,a)+eps) for a in attractors))
  if |dir| > theta: spawn new hypha at h + step * dir
  occasionally place spore tower at degree>k nodes
```

---

## 10) Balancing knobs (early)
- **Apis**: worker cap, nectar regen, waggle upkeep, enclosure bonus.
- **Formica**: decay λ, diffusion D, convoy buff %, soldier armor.
- **Mycelium**: step size, branching probability, spore DoT, spread bias to shade/moisture.
- **Environment**: storm frequency, flood risk, season length.

---

## 11) UX & readability
- Toggleable **heatmaps**: pheromone, waggle vectors, moisture, spore.
- **Abstract shapes**: hex cells (bees), circles/rings (ants), wispy lines (mycelium).
- Clear **queen** iconography; danger overlays during disasters.

---

## 12) Content tables (MVP)
- Units (per tier), costs, stats.
- Structures (comb tiles, ring segments, towers), effects, HP.
- Upgrades: caste specializations (e.g., Worker→Forager/Sapper), queen traits.

### 12) Content tables (MVP v0.1)

> Numbers are starter placeholders tuned for ~20–30 min sessions. Costs use each faction’s refined currency: **Honey** (Apis), **Soil** + **Chitin** (Formica). HP is abstract structure health, DMG is per attack burst, DPS assumes default cadence.

#### 12.1 Units — Apis (Bee-like)
| Unit | Tier | Cost | HP | Move | Carry | Role / Notes |
|---|---:|---:|---:|---:|---:|---|
| Worker | T1 | 10 Honey | 40 | 3.0 (flying) | 10 | Basic harvester; builds comb; benefits from waggle corridors (speed +25%). |
| Guard | T1 | 15 Honey | 65 | 2.8 (flying) | — | Melee sting (Poison DoT 3 DPS × 3s); hive interceptor. |
| Drone | T2 | 25 Honey | 80 | 3.2 (flying) | — | Escort; short-range knockback pulse; stabilizes air lanes (−spore slow 20%). |
| Sapper (Worker spec) | T2 | 20 Honey | 45 | 3.0 (flying) | 8 | Places resin burners 2× faster; reduced carry. |
| Forager (Worker spec) | T2 | 20 Honey | 45 | 3.2 (flying) | 14 | Higher carry; +10% pollination multiplier per trip (caps with Bloom). |
| Royal Attendant | T3 | 35 Honey | 90 | 2.7 | — | Queen aura extender (+20% brood radius). |
| Queen | Unique | — | 300 | 0 | — | Spawns brood using Pollen; death = defeat timer (short). |

**Apis weapons/abilities**
- Guard Sting: 6 DMG + 3 DoT/s (3s), 0.8s cooldown. 
- Drone Pulse: 12 AoE, 6s cooldown, applies −20% speed to spores 4s.

#### 12.2 Units — Formica (Ant-like)
| Unit | Tier | Cost | HP | Move | Carry | Role / Notes |
|---|---:|---:|---:|---:|---:|---|
| Worker | T1 | 10 Soil | 55 | 2.2 (ground) | 12 | Harvester/builder; emits Food trail (pheromone #1). |
| Soldier | T1 | 18 Chitin | 100 | 2.0 | — | Tanky melee; tunnel control; +25% in burrows. |
| Engineer | T2 | 20 Soil | 70 | 2.1 | 8 | Builds ring segments faster; can place one-way gates; emits Build trail. |
| Carrier (Worker spec) | T2 | 15 Soil | 60 | 2.1 | 18 | Convoy specialist; +1 convoy stack threshold. |
| Mason (Worker spec) | T2 | 15 Soil | 60 | 2.1 | 10 | Build speed +30%; repairs structures. |
| Queen | Unique | — | 350 | 0 | — | Boosts brood; expands mound core. |

**Formica weapons/abilities**
- Soldier Bite: 9 DMG, 0.9s cooldown; +25% vs spores in tunnels. 
- One-way Gate (Engineer): tile modifier; blocks enemies moving opposite direction.

#### 12.3 Mycelium (AI force) — Entities
| Entity | Spawn | HP | Effects | Notes |
|---|---|---:|---|---|
| Hypha Link | Growth step | 25 | Sticky ground (−15% move) | Auto-placed along spread. |
| Spore Tower | Node degree ≥3 | 120 | Pulses DoT field 2 DPS, slow −20% | Target for clearing; drops Spores resource (if later playable). |
| Fruiting Body | Moisture spike | 80 | On death: burst 10 DoT in small radius | Risk around chokepoints. |

---

#### 12.4 Buildings — Apis
| Building | Cost (Honey) | Build Time | HP | Radius/Effect | Notes |
|---|---:|---:|---:|---|---|
| Comb Tile (Hex) | 8 | 2s | 30 | — | Base hex; forms enclosures for bonuses. |
| Storage Cell | 20 | 4s | 60 | +50 Honey cap when inside closed enclosure | Counts as interior. |
| Brood Cell | 22 | 4s | 55 | +Brood rate +10% | Requires Pollen to operate. |
| Guard Perch | 18 | 3s | 70 | +10% Guard DPS in 3-hex radius | Perimeter defense node. |
| Resin Burner | 25 | 5s | 65 | Clears spores in 2-hex radius over time | Sapper builds 2× faster. |
| Cooling Comb | 28 | 5s | 55 | −50% honey spoilage; mitigates heatwave | Passive; small upkeep 1 Honey/min. |

**Enclosure Bonuses (Apis)**
- Small (6–8 tiles): +5% storage, +5 armor to adjacent tiles. 
- Medium (9–14): +10% storage, +10 armor, +5% processing. 
- Large (15+): +15% storage, +15 armor, +10% processing.

#### 12.5 Buildings — Formica
| Building | Cost | Build Time | HP | Radius/Effect | Notes |
|---|---|---:|---:|---|---|
| Ring Segment (Surface) | 10 Soil | 2s | 45 | — | Complete circle to activate aura. |
| Ring Segment (Vertical) | 12 Soil | 2.5s | 45 | — | Stacks above/below; boosts aura tier. |
| Processing Chamber | 20 Soil | 4s | 70 | Converts Forage → Soil faster | Place inside completed ring for +15%. |
| Muster Gate | 18 Chitin | 3s | 85 | +Convoy buff uptime in 4-tile radius | Synergizes with Carrier spec. |
| One-way Gate | 15 Chitin | 2s | 60 | Directional pass; enemy blocked | Engineer builds. |
| Sump Pit | 22 Soil | 3s | 60 | Reduces flood collapse chance nearby | Pair with tunnels in lowlands. |

**Ring Auras (Formica)**
- 1 ring: Haul speed +5%, Soldier armor +5. 
- 2 stacked: Haul +10%, Armor +10, Processing +5%.
- 3+ stacked: Haul +15%, Armor +15, Processing +10%.

#### 12.6 Global / Utility
| Item | Faction | Cost | Effect |
|---|---|---:|---|
| Waypoint Waggle (A→B) | Apis | 5 Honey upkeep/min | Vector corridor: +25% air speed, −10% energy use; decays if unpaid. |
| Pheromone Trail (Food) | Formica | — (free, decays) | Diffuses & decays; guides ants; convoy buff if ≥4 ants within 3s. |
| Danger Trail | Formica | — | Ants avoid unless soldier/engineer; enemies suffer −5% speed. |

---

#### 12.7 Upgrades (Early Tree)
**Apis**
- Worker Split: **Forager** (carry +30%, −10% HP) / **Sapper** (resin build 2×, carry −20%).
- Queen Traits: **Nurse Brood** (+15% brood), **Matriarch Armor** (+15 comb armor in 2-hex), **Aerial Discipline** (waggle upkeep −30%).
- Guard Venom: DoT +1 DPS, duration +1s.

**Formica**
- Worker Split: **Carrier** (carry +40%, convoy threshold −1) / **Mason** (build +30%, repair tick +2).
- Queen Traits: **Lair Architect** (ring aura +1), **Drill Sergeant** (soldier HP +10%), **Trail Keeper** (pheromone decay −20%).
- Soldier Carapace: Armor +5 (stacking with ring aura).

---

#### 12.8 Tuning Ranges (for designers)
- Nectar regen: 0.8–1.4 / node / min; Pollen drop: 0.3–0.6 / node / min.
- Waggle upkeep: 3–8 Honey/min (length-normalized); decay λ: 0.05–0.12/s.
- Pheromone diffusion D: 0.12–0.22; decay λ: 0.03–0.08/s; convoy window τ: 2.5–4.0s.
- Mycelium step size: 1.0–1.6 tiles; branch chance: 8–16%; spore DoT: 1–3 DPS.


---

## 13) Roadmap
- **M0 (Day 1–2)**: Decide engine; start repo; core data schema; map gen prototype.
- **M1 (Day 3–5)**: Implement one faction loop + minimal UI.
- **M2 (Day 6–8)**: Mycelium AI + hazard; win/lose; basic effects.
- **M3 (Day 9–10)**: Polish FP; playtest checklist; balance pass.
- **Post-FP**: Second faction, seasons, multiplayer stub, Steam scaffolding.

---

## 14) Risks & mitigations
- **Over-scope** → Keep MVP loops tiny; defer multiplayer until FP stable.
- **Readability** → Heatmaps and clear overlays first-class.
- **AI complexity** → Prefer field-based behaviors over navmesh agents.

---

## 15) Open questions
1. 2D only for FP, or 2.5D vertical rings for ants now?
2. Lock in **Mycelium** as third force for FP?
3. Session length target (15/30/45 min)?
4. How asymmetric should early combat be (bees=skirmishers, ants=tanks)?
5. Do we want **raiding** of opponent structures in FP, or only area denial?

---

## 16) Acceptance criteria (First Playable)
- Start new seed → playable loop for one faction → survive/score → end screen.
- Heatmap toggles work; resources and build costs are legible.
- 60 FPS target on mid-range Linux laptop; deterministic seed replay.


---

## 17) Player Experience & Mechanics (Perspective)

### 17.1 Core Feel
- **Pace**: Real-time with pause (RTwP). You can pause anytime to issue orders and place structures. Speed controls: 0.5× / 1× / 2×.
- **Clarity-first UI**: Minimal HUD with resource bars (top), build palette (left), context panel (right), and heatmap toggles (bottom).
- **Readability**: Abstract geometry (hexes, rings, filaments) + color-coded overlays for pheromones, waggle vectors, moisture, and spore zones.

### 17.2 First 5 Minutes (Onboarding)
1. **Choose faction**: Apis (flying & hex-comb) or Formica (ground & rings). Short tooltip explains their playstyle.
2. **Spawn** at a starting anchor with the **Queen** and a small worker cohort.
3. **Pinged objectives** appear: *Find food / Build first structure / Establish a route*.
4. **Guided placement** highlights viable build tiles and shows projected bonuses (ghost previews).
5. **Heatmap hint** pops up once to teach toggles (pheromone/waggle/moisture/spore).

### 17.3 Controls
- **Camera**: WASD/edge-pan, Q/E rotate (cosmetic), scroll to zoom.
- **Selection**: Drag to box-select; `1–4` quick-selects (Workers / Combat / Builders / All).
- **Context actions**: Right-click to move/interact; `R` to place road/trail (faction-specific), `B` opens build palette, `H` toggles heatmap cycle.
- **Pause & plan**: Space to pause; commands queue while paused.

### 17.4 Economy & Expansion
- **Anchors**: High-value nodes (flower meadows, oases, nutrient basins). Securing an anchor expands buildable radius.
- **Processing**: Raw → refined. You’ll route gatherers to processors (Hive cells or Mound rings) to convert into spendable build currency.
- **Upkeep**: Some buffs/fields decay (waggle corridors, pheromone trails). Light upkeep encourages refreshing routes without micromanagement.

#### Apis (Bees) – How you play
1. **Scout by air**: Send Workers to scan for flower patches. Toggle **Moisture** heatmap to predict bloom-rich zones.
2. **Lay Waggle Corridor**: Place a waypoint path from hive to a flower field. You’ll see an airy arrow-field; flyers inside move faster and burn less energy.
3. **Harvest & Return**: Workers auto-collect **Nectar**/**Pollen** and bring it home. Pollen raises the **Brood Meter**; Nectar → **Honey**.
4. **Build Comb**: Spend Honey to place **hex tiles**. Enclosing shapes (forming full hex enclosures) show a preview ring of bonuses (extra storage/armor/production).
5. **Defend**: Position **Guards** near comb edges; use Drones to intercept spore bursts or ant raids along air lanes.
6. **Scale**: Stack **comb synergies** (adjacency) and expand to multiple flower anchors. Your win path is **prosperity & rapid expansion**.

#### Formica (Ants) – How you play
1. **Survey ground**: Send Workers to fan out; quick-plant a **Food trail** (pheromone type #1). Ants follow gradients; the trail visibly brightens with traffic.
2. **Caravan Rhythm**: When several ants move along the same trail close in time, a **Convoy Buff** triggers (you’ll see linked dots). They carry more and move faster.
3. **Build Rings**: Spend **Soil** to place **ring segments**. Completing a ring unlocks an **Aura** (haul speed, armor, processing). Stack rings vertically to improve effects.
4. **Tunnels**: Create **burrow links** for fast travel; beware **Flood risk** in lowlands (moisture overlay warns you).
5. **Defend**: **Soldiers** hold chokepoints; **Engineers** place **one-way gates** to prevent enemy incursion.
6. **Scale**: Fortify a central shaft with layered rings, branch out with supply loops, and dominate map anchors via land control.

### 17.5 Third Force Pressure (Mycelium, FP)
- **What you see**: Wispy filaments creep from shaded moist spots toward nutrients. They place **Spore Towers** (circles that pulse slow/DoT) and **Hyphal Bridges** (sticky tiles).
- **Your response**:
  - **Apis**: Drop **resin burners** at comb edges to clear spores; detour waggle paths around spore rings.
  - **Formica**: Route convoys around high-spore cells; deploy **acid workers** (light upgrade) to prune filaments; use one-way gates to keep spores out of the core.
- **Strategic impact**: Mycelium shapes chokepoints and punishes greedy straight lines. Expect to reroute.

### 17.6 Heatmaps & Information
- **Cycle key (H)** flips between overlays:
  1) **Pheromones** (Formica): food (green), danger (red), home (blue).
  2) **Waggle vectors** (Apis): arrow field intensity shows speed gain.
  3) **Moisture**: predicts fungal growth and bloom potential.
  4) **Spore**: damage-over-time risk; shows safe corridors.
- Tooltips surface **numbers** when paused (trail strength, decay rate, enclosure bonus, aura radius).

### 17.7 Building & Placement UX
- **Ghost previews**: Before placing, see cost, projected aura/enclosure, and any adjacency modifier. Invalid tiles pulse with a thin outline and explain why.
- **Undo window**: A short grace period (2–3s) allows cancelling misplacements for a partial refund.

### 17.8 Combat & Hazard Moments
- **Skirmishes** are sharp and local. Bees intercept raiders; Ants hold lanes. No base-wipes from a single mistake.
- **Disasters** (toggleable):
  - **Storm**: grounds flyers temporarily; beef up local ground defense.
  - **Flood**: collapses shallow tunnels; build **sump rings** to mitigate.
  - **Heatwave**: accelerates honey spoilage; build **cooling combs** or schedule night runs.

### 17.9 Progression & Upgrades
- **Tier pips** unlock via Brood (Apis) / Chitin (Formica). Each tier offers a 2–3 choice mini-tree:
  - Apis Worker → **Forager** (carry +) or **Sapper** (resin burner speed +).
  - Formica Worker → **Carrier** (haul +) or **Mason** (build speed +). 
- **Queen Traits** (draft): +Brood rate, +Trail stability, +Comb armor, +Ring aura size.

### 17.10 Win/Lose from the Player’s Chair
- **Win**: Hit the **Colony Score** target (resources stored + brood health + territory anchors) or hold **dominance** for N seasons.
- **Lose**: Queen death, starvation collapse, or total structure loss (you’ll get staged warnings and a **Recovery Tip** panel).

### 17.11 Multiplayer Notes (post-FP)
- **2–3 players** with fog-of-war; **ping wheel** for quick comms; spectators can view heatmaps. Gentle anti-snowball (catch-up events, diminishing returns on overextended routes).

### 17.12 Accessibility & Options
- **Colorblind modes** for overlays, font scaling, input remap, reduced motion toggle, and **auto-pause prompts** for key events (disaster start, queen under attack).

