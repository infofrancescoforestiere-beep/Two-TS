# Modulo Inventario GLoot

Porting del componente GLoot 3.0.1 e del menu inventario generico, già sviluppati nel laboratorio pubblico e archiviati in precedenza in Archivio-game.

## Provenienza e dipendenze

- Upstream: https://github.com/peter-kish/gloot
- Versione fissata: 3.0.1
- Commit: `c687406b7b2b21e8967d60e1dc7303216a5f6fe2`
- Licenza: MIT; il submodule conserva la licenza originale.
- Submodule: `addons/gloot`.
- Runtime addon: generato localmente in `addons/gloot_runtime` da `tools/setup_gloot.gd`; non modificare l'upstream.

## Struttura

- `scripts/modules/inventory/inventory_lab.gd`: host dimostrativo e 37 controlli automatici originari.
- `scripts/modules/inventory/inventory_menu.gd`: menu riutilizzabile e generico.
- `scenes/modules/inventory_lab.tscn`: laboratorio interattivo.
- `scenes/modules/inventory_menu.tscn`: scena del menu.
- `data/inventory/two_item_prototypes.json`: piccoli prototipi dimostrativi.
- `tests/modules/test_inventory.gd`: runner che controlla gli esiti del laboratorio.

## Funzioni

Il menu separa Zaino ed Equipaggiamento. Supporta stack, divisione/fusione, dettagli, equipaggiamento e rimozione. Il contenitore degli slot è fornito dall'host: non contiene regole di sblocco specifiche del gioco e può gestire Corpo, Gambe, Piedi, Testa, Arma, Guanti, Anello, Collana o slot futuri.

## Avvio

La GitHub Action inizializza il submodule, genera l'addon runtime, importa il progetto e lancia i test. Per prepararlo manualmente:

```bash
git submodule update --init --recursive
godot --headless --path . --script res://tools/setup_gloot.gd
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/modules/test_inventory.gd
```

Il test originale segnala un riferimento a una risorsa GDScript GLoot ancora in uso all'uscita del processo. È un avviso diagnostico già osservato; non dichiarare risolto né leak-free senza verifica specifica.

La prova automatica non sostituisce la verifica visiva desktop e l'integrazione nel tutorial reale.
