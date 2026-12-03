# TWO — Destructible Obstacles Lab

Isolated Godot 4.4.1 experiment for bomb explosions, chained explosive charges and destructible dungeon props. It includes an interactive visual lab as the project's main scene.

## Current rules

- Grid-based footprint: distance is measured in occupied cells, not pixels.
- Cardinal count is 2–5 total cells on each cardinal line, including the center (default: 3). A value of 3 reaches the center plus two cells in each cardinal direction; 5 reaches the center plus four.
- Diagonal count is 1–2 total cells on each diagonal line, including the shared center (default: 2). A value of 2 reaches the center plus the immediately adjacent cell in each of the four diagonal directions.
- Every explosion is confined to the supplied room or corridor cell set. Cells outside that area are never affected, so the blast cannot spill into a connected room or corridor.
- Solid, non-destructible wall cells block the blast. Cardinal propagation stops at the first wall. Diagonal propagation also checks both adjacent orthogonal cells, preventing the blast from slipping around a wall corner.
- Destructible props are not solid blast blockers. They do not stop, absorb, or weaken the explosion. Two or more consecutive rocks can all be destroyed by one detonation.
- Default obstacle durability is 1 HP. Each explosion applies 1 damage by default.
- Durability is configurable per obstacle, allowing future props to require multiple explosions.
- Multi-cell props are hit once per detonation even if several occupied cells overlap the blast.
- Rocks, vases, skulls, furniture, doors, and other destructible props share the same base class. A destructible door stops blocking passage when destroyed.

## Chain reactions

- An explosive charge is triggered when its grid cell is reached by another charge's blast.
- A triggered charge uses its own configured explosion pattern; its blast can trigger further charges.
- Each charge detonates at most once in a chain, even if several blasts reach it.
- Solid walls and the supplied room/corridor cell set also limit chain propagation.
- The chain method returns the charges that actually detonated. Fuse timing, visuals, sound and in-game bomb placement remain outside this mechanics component.

## Player damage

- A player caught in a standard explosion's blast footprint receives 1 full heart of damage.
- `get_player_damage_hearts_at` checks the player's grid cell against the actual blast footprint, including room bounds and wall occlusion; cells outside the blast receive no damage.
- An explosion-immune character receives 0 explosion damage. The caller supplies the immunity flag; the prototype does not hard-code class identifiers. The Soldier is the currently specified immune class.

## Optional status-effect descriptors

- A bomb pattern can carry zero or more status-effect descriptors.
- Each descriptor has an effect ID and a placement mode: CENTER or BLAST_FOOTPRINT.
- CENTER describes an effect placed only on the detonation cell (for example, a future central flame).
- BLAST_FOOTPRINT describes an effect placed on every cell reached by the blast (for example, a future gas cloud).
- Status descriptors only describe the effect ID and target cells. They do not yet create visuals, apply damage over time, affect movement, or persist in the game world. Those behaviours remain future work.
- Status coverage reuses the exact blast footprint, so walls and room/corridor boundaries apply equally.

## API

- `ExplosionPattern.detonate(center, obstacles, room_cells, blocking_wall_cells)` applies obstacle damage and returns hit obstacles.
- `ExplosionPattern.detonate_chain(starting_charge, charges, obstacles, room_cells, blocking_wall_cells)` resolves a full chain reaction and returns the charges detonated.
- `ExplosionPattern.get_affected_cells(center, room_cells, blocking_wall_cells)` returns the grid footprint.
- `ExplosionPattern.get_player_damage_hearts(is_explosion_immune)` returns the configured heart damage amount for a target already known to be caught in the blast.
- `ExplosionPattern.get_player_damage_hearts_at(player_cell, center, room_cells, blocking_wall_cells, is_explosion_immune)` returns damage only when the player's cell is actually reached by the explosion.
- `ExplosionPattern.get_status_placements(center, room_cells, blocking_wall_cells)` returns descriptors paired with their target cells.

## Scripts

- `scripts/destructible_obstacle.gd`: shared obstacle state, footprint, HP and destruction signal.
- `scripts/destructible_door.gd`: door specialization; destruction clears its passage-blocking state.
- `scripts/explosive_charge.gd`: reusable charge state and one-shot detonation signal.
- `scripts/explosion_pattern.gd`: blast footprint, chain resolution, player contact damage query, status placement descriptors, room confinement and wall occlusion.
- `scripts/explosion_status_effect.gd`: reusable status-effect descriptor resource.
- `tests/run_tests.gd`: 38 regression assertions covering obstacle damage, blast geometry, walls, room boundaries, doors, player contact damage, Soldier immunity, chain reactions and status placement.

## Visual lab

Run the project normally in Godot 4.4.1 to open the interactive room.

- Left click on an empty floor cell: place a charge.
- Right click on an undetonated charge: remove it.
- Space: detonate the first active charge and resolve its full chain reaction.
- R: reset the room and restore the three demonstration charges.
- I: toggle the Soldier's explosion immunity.

The room displays the blast footprint, destructible obstacles, a destructible door, a solid wall, the player marker and accumulated heart damage. The player starts inside the last charge's chained blast so the damage and immunity toggle can be inspected visually. The automated integration checks exercise the same scene methods used by the interactive demo.

## Run tests

With Godot 4.4.1 installed:

```bash
godot --headless --path experiments/destructible-obstacles --script res://tests/run_tests.gd
```

The dedicated GitHub Actions workflow installs Godot 4.4.1, scans the project, launches the main scene as a startup smoke test, runs the regression suite, and fails on GDScript runtime errors or a non-zero test result. The suite also instantiates the visual lab and checks the real three-charge chain, player damage, reinforced prop damage, an untouched door, and Soldier immunity.

## Verification evidence

- Godot: 4.4.1 stable.
- Regression result: **38 checks, 0 assertion failures**.
- The visual scene startup smoke test and all integration checks completed without GDScript runtime errors or resource-leak warnings.
- Evidence: [GitHub Actions run #25](https://github.com/infofrancescoforestiere-beep/Two-TS/actions/runs/47073621114), commit `023fe210207fd05d7ad78e7c84b73a7152399f84`.

## Explicitly not decided / not implemented

- Bomb placement, fuse, animation, particles, sound, loot drops, and integration with player items.
- Actual fire/gas simulation, status duration, stacking, damage-over-time, visual effects, and interactions with characters or enemies.
- Final art, room placement rules, and integration into the private game repository.

This is a mechanics prototype, not yet integrated into the game.
