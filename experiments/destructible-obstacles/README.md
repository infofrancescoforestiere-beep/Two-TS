# TWO — Destructible Obstacles Lab

Isolated Godot 4.4.1 experiment for bomb explosions and destructible dungeon props.

## Current rules

- Grid-based footprint: distance is measured in occupied cells, not pixels.
- The blast includes its center, extends 2–4 cells along the four cardinal directions (default: 3), and reaches the four immediately adjacent diagonal cells.
- Every destructible obstacle touched by the footprint is affected by the same detonation.
- Destructible obstacles do not stop, absorb, or weaken the blast. Two or more consecutive rocks can all be destroyed by one explosion.
- Default durability is 1 HP. Each explosion applies 1 damage by default.
- Durability is configurable per obstacle, allowing future props to require multiple explosions.
- Multi-cell props are hit once per detonation even if several occupied cells overlap the blast.
- Rocks, vases, skulls, furniture, doors, and other props share the same base class. A destructible door stops blocking passage when destroyed.

## Scripts

- scripts/destructible_obstacle.gd: shared obstacle state, footprint, HP and destruction signal.
- scripts/destructible_door.gd: door specialization; destruction clears its passage-blocking state.
- scripts/explosion_pattern.gd: blast footprint and one-hit-per-object application.
- tests/run_tests.gd: headless regression checks.

## Run tests

With Godot 4.4.1 installed:

    godot --headless --path experiments/destructible-obstacles --script res://tests/run_tests.gd

The same command is run by the dedicated GitHub Actions workflow.

## Explicitly not decided / not implemented

- Whether static, non-destructible walls block explosions. The current prototype only guarantees that destructible props do not attenuate the blast.
- Bomb placement, fuse, animation, particles, sound, loot drops, and integration with player items.
- Final art, room placement rules, and integration into the private game repository.

This is a mechanics prototype, not yet integrated into the game.
