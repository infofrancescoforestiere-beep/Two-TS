# TWO — Destructible Obstacles Lab

Isolated Godot 4.4.1 experiment for bomb explosions and destructible dungeon props.

## Current rules

- Grid-based footprint: distance is measured in occupied cells, not pixels.
- The blast includes its center, extends 2–4 cells along the four cardinal directions (default: 3), and reaches the four immediately adjacent diagonal cells.
- Every explosion is confined to the supplied room or corridor cell set. Cells outside that area are never affected, so the blast cannot spill into a connected room or corridor.
- Solid, non-destructible wall cells block the blast. Cardinal propagation stops at the first wall. Diagonal propagation also checks both adjacent orthogonal cells, preventing the blast from slipping around a wall corner.
- Destructible props are not solid blast blockers. They do not stop, absorb, or weaken the explosion. Two or more consecutive rocks can all be destroyed by one detonation.
- Default durability is 1 HP. Each explosion applies 1 damage by default.
- Durability is configurable per obstacle, allowing future props to require multiple explosions.
- Multi-cell props are hit once per detonation even if several occupied cells overlap the blast.
- Rocks, vases, skulls, furniture, doors, and other destructible props share the same base class. A destructible door stops blocking passage when destroyed.

## API

`ExplosionPattern.detonate(center, obstacles, room_cells, blocking_wall_cells)`

- `room_cells` is the set of cells belonging to the current room or corridor. It is required.
- `blocking_wall_cells` contains indestructible wall cells that stop the blast. It defaults to an empty array.
- Destructible obstacles must not also be supplied as blocking wall cells.

## Scripts

- `scripts/destructible_obstacle.gd`: shared obstacle state, footprint, HP and destruction signal.
- `scripts/destructible_door.gd`: door specialization; destruction clears its passage-blocking state.
- `scripts/explosion_pattern.gd`: blast footprint, room confinement and wall occlusion.
- `tests/run_tests.gd`: headless regression checks.

## Run tests

With Godot 4.4.1 installed:

    godot --headless --path experiments/destructible-obstacles --script res://tests/run_tests.gd

The same command is run by the dedicated GitHub Actions workflow.

## Explicitly not decided / not implemented

- Bomb placement, fuse, animation, particles, sound, loot drops, and integration with player items.
- Final art, room placement rules, and integration into the private game repository.

This is a mechanics prototype, not yet integrated into the game.
