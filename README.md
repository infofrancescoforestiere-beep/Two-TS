# TWO-PL — PC Launch

Branch pubblico di sviluppo della suite desktop di collaudo di THE WRONG ONE / TWO.

## Scopo

Un solo progetto Godot avviabile su PC, con menu centrale e moduli separati. La suite è un banco di sviluppo e collaudo: non è il gioco finale e non modifica il repository principale.

## Stato

- Launcher desktop e menu centrale: implementati.
- Inventario GLoot 3.0.1: portato nella suite; 37/37 controlli superati; resta un riferimento GDScript upstream ancora in uso alla chiusura del processo.
- Esplosioni e ostacoli: portati nella suite; 38/38 controlli automatici superati.
- Validazione continua: GitHub Actions con Godot 4.4.1; [run #37 SUCCESS](https://github.com/infofrancescoforestiere-beep/Two-TS/actions/runs/47153103192).
- La pulizia differita del runner ha eliminato l'avviso ObjectDB leak; resta il riferimento residuo a `addons/gloot_runtime/core/prototree/prototype.gd` già osservato nell'upstream GLoot 3.0.1. Non è stato dichiarato risolto.
- Prova visiva manuale sul PC: ancora da eseguire.

## Preparazione e avvio

Clonare il branch includendo il submodule GLoot. Su Windows, dopo aver installato Godot 4.4.1 e Git nel PATH, è sufficiente avviare `run_pc_suite.bat`: inizializza GLoot, prepara l'addon runtime e apre il launcher.

```bash
git clone --recurse-submodules --branch TWO-PL https://github.com/infofrancescoforestiere-beep/Two-TS.git
godot --headless --path . --script res://tools/setup_gloot.gd
godot --path .
```

Test headless:

```bash
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/test_launcher.gd
godot --headless --path . --script res://tests/modules/test_inventory.gd
godot --headless --path . --script res://tests/modules/test_explosions.gd
godot --headless --path . --quit-after 3
```

## Moduli

Dal menu si aprono i laboratori interattivi. Nel modulo Inventario si possono raccogliere oggetti dimostrativi, aprire il menu, equipaggiare/rimuovere e salvare/caricare lo stato. Nel modulo Esplosioni: click sinistro per piazzare una carica, click destro per rimuoverla, SPAZIO per innescare la catena, R per resettare e I per attivare/disattivare l'immunità del Soldato. Entrambi i laboratori hanno un pulsante per tornare al menu suite.

## Struttura

- `scenes/launcher/`: scena principale del launcher.
- `scenes/modules/`: scene dimostrative dei moduli.
- `scripts/launcher/`: catalogo moduli e navigazione.
- `scripts/modules/`: codice isolato dei moduli.
- `addons/gloot`: submodule upstream GLoot 3.0.1.
- `tools/setup_gloot.gd`: genera l'addon runtime locale.
- `tests/`: test automatici launcher e moduli.
- `modules/`: documentazione dei moduli.
- `.github/workflows/`: validazione Godot automatica.

## Regole

- Ogni modulo mantiene scena, codice, documentazione e test autonomi.
- Non creare script o scene monolitiche.
- I componenti già validati vanno riutilizzati, non riscritti senza motivazione tecnica.
- Un test headless superato non equivale a una prova visiva/manuale.
- Nessuna modifica al repository principale del gioco o al suo `main`.
- Dopo validazione e conferma, il branch verrà trasferito nel repository privato Archivio-game; la cronologia pubblica resterà disponibile.
