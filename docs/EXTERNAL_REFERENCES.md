# External code references — TWO

This branch is a read-only reference shelf for inspecting reusable mechanics.
It is not part of the game runtime and must not be merged into the official game as-is.

## Imported references

The projects below are pinned as Git submodules at reviewed upstream commits.
No upstream source files have been copied into this repository. This keeps provenance,
original history, and each project's license attached to its source.

| Project | Pinned revision | License | Initial inspection targets | Compatibility / caution |
|---|---|---|---|---|
| [statico/godot-roguelike-example](https://github.com/statico/godot-roguelike-example) | `5fa12fd3206df9ce42284cf7aab6b41b69b7fca6` | MIT | Inventory/equipment data, BSP dungeon generation, behavior trees, FOV/fog, data-driven items and monsters | Upstream latest commit updates to Godot 4.6; our project targets Godot 4.4.1. Study first; do not assume direct compatibility. Project README describes it as unfinished and its gameplay model is turn-based. |
| [expressobits/inventory-system](https://github.com/expressobits/inventory-system) | `5d9a6f430cdee01f39c4c37d0c78a24c181411c0` (`addon` branch) | MIT | Item Resources, stacks, inventory logic/UI separation, hotbar, loot, equipment and specialized slots | Godot 4 add-on branch. Check actual project compatibility and dependencies in Godot 4.4.1 before adapting. The repository's default `main` branch contains the C++ plugin source; the imported reference is the add-on branch with demos. |

## Candidates deliberately not imported

- [Erebonia/Pon](https://github.com/Erebonia/Pon): potentially interesting real-time action/RPG architecture, but no LICENSE file was found during this check. Do not copy or adapt its code unless licensing is clarified.
- [OvercastInteractive/OI-Cogito](https://github.com/OvercastInteractive/OI-Cogito): MIT, but this is a large (~1.6 GB repository) immersive-sim/first-person template rather than a top-down roguelike. Kept as a link only to avoid burdening this lab with a huge unrelated checkout. It targets Godot 4.2.

## Extraction workflow

1. Inspect one subsystem at a time; do not import a whole game framework.
2. Record the exact source path, upstream commit, license, dependencies, Godot version, and any third-party notices for every candidate mechanic.
3. Classify each mechanic as: useful as-is, adaptable, inspiration only, incompatible, or rejected.
4. Check whether TWO already implements the same responsibility before proposing an extraction. In particular, do not duplicate the dungeon layout/map loader already documented in the official project's architecture.
5. Extract only a small, isolated component into a separate experiment under this public lab. Preserve notices and attribution required by the source license.
6. Test it in the project's Godot 4.4.1 environment (or document why it cannot be tested). Do not run GitHub Actions.
7. Do not transfer anything to the private game repository without the user's explicit confirmation.

## Current status

- References pinned; no source code has been copied or integrated.
- No mechanics have been approved for adoption.
- No tests have been run.
- This branch is an inspection shelf only; it does not change `main` or the existing Slime PR #7.
