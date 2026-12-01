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

Then open `experiments/gloot-inventory/project.godot` with Godot 4.4.1. The lab uses a 960×540 base viewport, landscape handheld orientation, `canvas_items` stretching, and an expanding aspect ratio as the starting point for the shared landscape UI. Main menu controls use 64–68 logical units of height to give touch interaction more room while remaining focusable on PC. These are Godot 4.4 project settings; the final game still needs resolution and device testing on its target hardware. See the [Godot 4.4 ProjectSettings reference](https://docs.godotengine.org/en/4.4/classes/class_projectsettings.html) and [multiple resolutions guide](https://docs.godotengine.org/en/4.4/tutorials/rendering/multiple_resolutions.html).

If the repository is already cloned, initialize the GLoot submodule:

```bash
git submodule update --init --recursive
```

## Inventory menu prototype

The experiment now opens on a lab home screen. The inventory menu can be opened with its button and closed with its button or the standard `ui_cancel` action (Escape / controller Back). A dedicated row of large navigation buttons switches between the **Zaino**, **Equipaggiamento**, and **Laboratorio** sections, so they can be operated with touch, mouse, keyboard, or controller. The first two sections represent the actual inventory menu prototype; the third contains lab-only test tools:

- **Zaino:** select an item, inspect its description and quantity, choose how many units to split using the quantity field or large +/- buttons, and equip only items compatible with the weapon slot.
- **Equipaggiamento:** inspect the equipped weapon and its description, replace it without losing the previous one, and return it to the inventory.
- **Laboratorio:** test-only controls to simulate collecting healing potions and a training sword, plus save/reload the local lab state. These controls are deliberately separated from the two inventory/equipment sections and are not intended to ship as game menu features.

The same inventory logic and menu are intended for Steam on PC and Android APK, both in landscape. Buttons have touch-sized targets and keyboard/controller focus; the menu can also be operated with a mouse. Focus returns to the open/close control when switching screens, supporting keyboard and controller navigation. The intended PC navigation uses standard Godot UI focus actions, while Android uses touch input. This prototype does not yet include Steam-specific SDK integration or platform export presets.

On startup the scene also runs regression checks for item creation, stack size, splitting, automatic stack merging, inventory JSON serialization/deserialization, rejection of non-weapon items by the weapon-slot integration, weapon replacement without item loss, and weapon-slot serialization/restoration. Results are printed as `[PASS]` / `[FAIL]` in the Godot output.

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
- Runtime verification remains pending until the project is opened and run with Godot 4.4.1 on Steam/PC and Android APK; static source review is not a substitute for those tests.
