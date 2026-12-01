# TWO — GLoot inventory lab

Isolated Godot 4.4.1 experiment for evaluating GLoot as the inventory foundation for THE WRONG ONE / TWO.

## Upstream component

- Project: https://github.com/peter-kish/gloot
- Version: **3.0.1**
- Pinned upstream commit: `c687406b7b2b21e8967d60e1dc7303216a5f6fe2`
- License: MIT. The original `LICENSE` file is retained inside the GLoot submodule.
- Compatibility basis: the 3.0.1 release notes explicitly add Godot 4.4 support. GLoot 3.0.2 updates to Godot 4.7 and is deliberately not used here.

The upstream code is kept as a Git submodule at `addons/gloot`; the demo and integration code in this folder are ours. This preserves the source boundary and the upstream history.

## Open the project

Clone the public repository including submodules:

```bash
git clone --recurse-submodules --branch experiment/gloot-inventory https://github.com/infofrancescoforestiere-beep/Two-TS.git
```

Then open `experiments/gloot-inventory/project.godot` with Godot 4.4.1.

If the repository is already cloned, initialize the GLoot submodule:

```bash
git submodule update --init --recursive
```

## Interactive tutorial-like checks

Run the main scene and use the buttons to:
- collect stacks of five healing potions (maximum stack size ten);
- split a potion stack;
- collect, equip and unequip a training sword;
- save and reload the inventory and weapon slot.

On startup the scene also runs regression checks for item creation, stack size, splitting, automatic stack merging, JSON serialization/deserialization, and equipment slot behavior. Results are printed as `[PASS]` / `[FAIL]` in the Godot output.

Headless smoke run:

```bash
godot --headless --path experiments/gloot-inventory --quit-after 2
```

## Scope and known limits

- This is a standalone test scene, not the official tutorial scene or the private game project.
- It tests one generic equipment slot. It does **not** yet implement TWO's class-specific slot rules, unlock conditions, or item compatibility rules.
- The prototype data is deliberately small and illustrative; it is not the game's item catalog.
- No GitHub Actions workflow is added or launched.
- The experiment is not approved for transfer into the private game repository.
- Runtime verification remains pending until the project is opened and run with Godot 4.4.1; static source review is not a substitute for that test.
