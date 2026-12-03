# TWO-PL — PC Launch

Branch pubblico di sviluppo della suite desktop di collaudo di THE WRONG ONE / TWO.

## Scopo

Un solo progetto Godot avviabile su PC, con menu centrale e moduli separati. La suite è un banco di sviluppo e collaudo: non è il gioco finale e non modifica il repository principale.

## Stato

- Launcher desktop e menu centrale: implementati.
- Registro moduli e navigazione: implementati.
- Modulo Esplosioni e ostacoli: importato dal componente già sviluppato; test automatici inclusi, collaudo Actions in attesa di conferma.
- Modulo Inventario GLoot: prossimo porting; il componente originale resta disponibile nel branch di suite dell'Archivio-game.
- Prova visiva manuale: non ancora eseguita.

## Avvio

Aprire questa cartella come progetto Godot 4.4.1 oppure eseguire:

```bash
godot --path .
```

Test headless:

```bash
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/test_launcher.gd
godot --headless --path . --script res://tests/modules/test_explosions.gd
godot --headless --path . --quit-after 3
```

Nel modulo Esplosioni: click sinistro per piazzare una carica, click destro per rimuoverla, SPAZIO per innescare la catena, R per resettare e I per attivare/disattivare l'immunità del Soldato. Il pulsante in alto a sinistra riporta al menu suite.

## Struttura

- `scenes/launcher/`: scena principale del launcher.
- `scenes/modules/`: scene dimostrative dei moduli.
- `scripts/launcher/`: catalogo moduli e navigazione.
- `scripts/modules/`: codice isolato dei moduli.
- `tests/`: test automatici launcher e moduli.
- `modules/`: documentazione e spazio per i prossimi moduli.
- `.github/workflows/`: validazione Godot automatica.

## Regole

- Ogni modulo mantiene scena, codice, documentazione e test autonomi.
- Non creare script o scene monolitiche.
- I componenti già validati vanno riutilizzati, non riscritti senza motivazione tecnica.
- Un test headless superato non equivale a una prova visiva/manuale.
- Nessuna modifica al repository principale del gioco o al suo `main`.
- Dopo validazione e conferma, il branch verrà trasferito nel repository privato Archivio-game; la cronologia pubblica resterà disponibile.
