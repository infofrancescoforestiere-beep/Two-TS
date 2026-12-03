# External code references — TWO

This branch contains a standalone GLoot inventory experiment. The base branch
`research/external-mechanics` remains the read-only reference shelf.
Nothing in this experiment is part of the official game runtime or approved for
transfer to the private game repository.

## Imported references

The projects below are pinned as Git submodules. This keeps provenance,
upstream history, and each project's license attached to its source.

| Project | Pinned revision | License | Inspection target | Compatibility / status |
|---|---|---|---|---|
| [statico/godot-roguelike-example](https://github.com/statico/godot-roguelike-example) | `5fa12fd3206df9ce42284cf7aab6b41b69b7fca6` | MIT | Inventory/equipment data, BSP dungeon generation, behavior trees, FOV/fog, data-driven items and monsters | Upstream latest commit updates to Godot 4.6; our project targets Godot 4.4.1. Study only; unfinished and turn-based. |
| [expressobits/inventory-system](https://github.com/expressobits/inventory-system) | `5d9a6f430cdee01f39c4c37d0c78a24c181411c0` (`addon` branch) | MIT | Item Resources, stacks, inventory logic/UI separation, hotbar, loot, equipment and specialized slots | Godot 4 add-on branch; compatibility and dependencies still need a Godot 4.4.1 check. |
| [peter-kish/gloot](https://github.com/peter-kish/gloot) | `c687406b7b2b21e8967d60e1dc7303216a5f6fe2` (3.0.1) | MIT | Stack inventory, item prototypes, split/merge, serialization, item slots and basic UI controls | 3.0.1 release explicitly adds Godot 4.4 support. 3.0.2 updates to Godot 4.7, so it is not the selected version. A separate runnable test project is in `experiments/gloot-inventory`; its Godot 4.4.1 headless validation currently passes 37 regression checks. |

## Candidates deliberately not imported

- [Erebonia/Pon](https://github.com/Erebonia/Pon): potentially interesting real-time action/RPG architecture, but no LICENSE file was found during the check. Do not copy or adapt its code unless licensing is clarified.
- [OvercastInteractive/OI-Cogito](https://github.com/OvercastInteractive/OI-Cogito): MIT, but a large immersive-sim/first-person template rather than a top-down roguelike. Kept as a link only; it targets Godot 4.2.

## Extraction workflow

1. Inspect one subsystem at a time; do not import a whole game framework.
2. Record the exact source path, upstream commit, license, dependencies, Godot version, and any third-party notices.
3. Classify each mechanic as useful as-is, adaptable, inspiration only, incompatible, or rejected.
4. Check whether TWO already implements the same responsibility before proposing an extraction.
5. Keep experiments isolated in this public lab and preserve required notices and attribution.
6. Test with Godot 4.4.1. Do not launch GitHub Actions for these experiments.
7. Transfer nothing to the private game repository without the user's explicit confirmation.

## GLoot experiment status

- GLoot 3.0.1 is pinned as a Git submodule at `experiments/gloot-inventory/addons/gloot`.
- The original MIT license remains in the upstream submodule; the setup script copies it alongside the runtime addon.
- The upstream repository root is kept as a submodule. Its nested `project.godot` would cause Godot to ignore that folder during project scanning, so `tools/setup_gloot.gd` copies only the actual addon into `addons/gloot_runtime` and rewrites its internal `res://` paths. The upstream checkout itself is untouched.
- The standalone demo tests potion collection, stack splitting, JSON serialization/deserialization, weapon and body equipment slots, slot replacement/removal, and save/load interaction.
- Godot 4.4.1 headless CI passes all 37 regression checks: [run #28](https://github.com/infofrancescoforestiere-beep/Two-TS/actions/runs/47075921989).
- Godot reports one upstream prototype GDScript resource retained at process shutdown; no test assertions or GDScript runtime errors occur.
- The experiment is not approved for transfer into the private game repository.
