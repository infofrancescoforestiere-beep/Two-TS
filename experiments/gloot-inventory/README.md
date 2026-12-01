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

## Inventory menu prototype

The experiment now uses a navigable menu instead of a single debug-button panel. It can be opened from the lab home screen and closed with its button or the standard `ui_cancel` action (Escape / controller Back):

- **Zaino:** select an item, inspect its description and quantity, split a stack, or attempt to equip it.
- **Equipaggiamento:** inspect the weapon slot and return the equipped item to the inventory.
- **Raccolta:** simulate collecting healing potions and a training sword.
- **Salvataggio:** save and reload the inventory and weapon slot locally.

The same menu is being designed for Android landscape and Steam/PC. Buttons have touch-sized targets and keyboard/controller focus; the menu can also be operated with a mouse. Focus returns to the open/close control when switching screens, supporting keyboard and controller navigation. The intended PC navigation uses the standard Godot UI focus actions, while Android uses touch input. This prototype does not yet include Steam-specific SDK integration.

On startup the scene also runs regression checks for item creation, stack size, splitting, automatic stack merging, inventory JSON serialization/deserialization, and weapon-slot serialization/restoration. Results are printed as `[PASS]` / `[FAIL]` in the Godot output.

Headless smoke run:

```bash
godot --headless --path experiments/gloot-inventory --quit-after 2
```

## Scope and known limits

- This is a standalone test scene, not the official tutorial scene or the private game project.
- It tests one generic equipment slot. It does **not** yet implement TWO's class-specific slot rules, unlock conditions, or item compatibility rules.
- The prototype data is deliberately small and illustrative; it is not the game's item catalog.
- The menu is an integration prototype, not final game art or a final UI layout.
- No GitHub Actions workflow is added or launched.
- The experiment is not approved for transfer into the private game repository.
- Runtime verification remains pending until the project is opened and run with Godot 4.4.1 on desktop and Android; static source review is not a substitute for those tests.
