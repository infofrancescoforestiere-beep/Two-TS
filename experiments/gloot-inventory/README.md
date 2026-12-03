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

Then prepare the pinned addon once with Godot 4.4.1:

```bash
godot --headless --path experiments/gloot-inventory --script res://tools/setup_gloot.gd
```

This copies the addon's contents from the pinned upstream submodule into `addons/gloot_runtime`, rewriting only internal resource paths so Godot can scan it as part of the host project. The upstream submodule remains untouched. Then open `experiments/gloot-inventory/project.godot` with Godot 4.4.1. The lab uses a 960×540 base viewport, landscape handheld orientation, `canvas_items` stretching, and an expanding aspect ratio as the starting point for the shared landscape UI. Main menu controls use 64–72 logical units of height to give touch interaction more room while remaining focusable on PC. These are Godot 4.4 project settings; the final game still needs resolution and device testing on its target hardware. See the [Godot 4.4 ProjectSettings reference](https://docs.godotengine.org/en/4.4/classes/class_projectsettings.html) and [multiple resolutions guide](https://docs.godotengine.org/en/4.4/tutorials/rendering/multiple_resolutions.html).

If the repository is already cloned, initialize the GLoot submodule:

```bash
git submodule update --init --recursive
```

## Inventory menu prototype

The experiment opens on a lab home screen. The actual inventory menu is now a separate reusable component:

- Scene: `scenes/inventory_menu.tscn`
- Script: `scripts/inventory_menu.gd` (`class_name InventoryMenu`)
- The host supplies a GLoot `Inventory` and a dictionary of unlocked `ItemSlot` nodes through `configure_slots(inventory, slots_by_type)`. The older `configure(inventory, weapon_slot)` method remains as a compatibility wrapper.
- The component exposes `open_menu()`, `close_menu()`, `refresh_view()`, and the `close_requested` signal so a tutorial, pause menu, or another host scene can control it without carrying the lab code.

Example host integration (illustrative; not yet added to the private game):

```gdscript
var menu := preload("res://scenes/inventory_menu.tscn").instantiate() as InventoryMenu
add_child(menu)
menu.configure_slots(player_inventory, {"weapon": weapon_slot, "body": body_slot})
menu.close_requested.connect(_on_inventory_menu_closed)
menu.open_menu()
```

The menu has two sections, both navigable with large buttons. The equipment section renders every slot supplied by the host; item `slot_type` is matched to the slot key, so the same add/remove logic works for weapon, body, legs, feet, head, gloves, ring, necklace, or future slots without hard-coding the slot list into the menu.

- **Zaino:** select an item, inspect its description and quantity, choose how many units to split using the quantity field or large +/- buttons, and equip items only when a matching unlocked slot is supplied by the host.
- **Equipaggiamento:** inspect the equipped weapon and its description, replace it without losing the previous one, and return it to the inventory.

The lab home screen keeps the test-only tools separate from the reusable menu: simulate collecting healing potions, a training sword and a training armor item, then save/reload the local lab state. Both weapon and body slots are exercised in the prototype. These controls are not intended to ship as game menu features.

The same inventory logic and menu are intended for Steam on PC and Android APK, both in landscape. Buttons have larger touch targets and keyboard/controller focus; the menu can also be operated with a mouse. Focus returns to the open/close control when switching screens, supporting keyboard and controller navigation. The intended PC navigation uses standard Godot UI focus actions, while Android uses touch input. This prototype does not yet include Steam-specific SDK integration or platform export presets.

On startup the lab runs **37 regression checks** covering item creation, stack size, splitting, automatic stack merging, inventory JSON serialization/deserialization, rejection of non-weapon items by the weapon-slot integration, weapon replacement without item loss, weapon/body-slot serialization and restoration, slot-type rejection, and inventory-menu interactions (opening/closing, section navigation, item details, stack splitting, equip and unequip callbacks). Results are printed as `[PASS]` / `[FAIL]` in the Godot output.

Headless smoke run:

```bash
godot --headless --path experiments/gloot-inventory
```

## Latest verification

- Godot: 4.4.1 stable.
- Regression result: **37 checks, 0 failed assertions**.
- GLoot submodule revision: `c687406b7b2b21e8967d60e1dc7303216a5f6fe2`.
- Evidence: [GitHub Actions run #29](https://github.com/infofrancescoforestiere-beep/Two-TS/actions/runs/47076022271), commit `0c6db91571c87405a57d6fd13a849ae46d2fd3c9`.
- Godot reports one GLoot prototype GDScript resource still referenced at process shutdown. This is associated with GLoot 3.0.1's prototype/class cache; no assertion or GDScript runtime errors were reported. It remains a follow-up diagnostic rather than a passing claim about leak-free shutdown.

## Scope and known limits

- This is a standalone test scene, not the official tutorial scene or the private game project.
- It tests generic weapon and body slots using the same reusable slot operations. It does **not** yet implement TWO's class-specific slot unlock conditions or the game's final item compatibility catalogue.
- The prototype data is deliberately small and illustrative; it is not the game's item catalog.
- The menu is an integration prototype, not final game art or a final UI layout.
- The dedicated GitHub Actions workflow initializes the pinned GLoot 3.0.1 submodule, prepares the runtime addon, imports the project with Godot 4.4.1, and runs all 37 regression checks headlessly. GLoot 3.0.1 retains its prototype GDScript resource through its static class/cache lifecycle at process shutdown; the suite reports no failed assertions or GDScript runtime errors, but this upstream shutdown diagnostic remains recorded for follow-up.
- The experiment is not approved for transfer into the private game repository.
- CI verification covers the Godot 4.4.1 headless lab and its scripted interactions; manual visual verification and target-device checks on Windows/Steam and Android APK are still pending.
