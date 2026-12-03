# TWO-PL — PC Launch

Branch pubblico di sviluppo della suite desktop di collaudo di THE WRONG ONE / TWO.

## Scopo

Un solo progetto Godot avviabile su PC, con menu centrale e moduli separati. La suite è un banco di sviluppo e collaudo: non è il gioco finale e non modifica il repository principale.

## Stato iniziale

- Launcher desktop e menu centrale: implementati.
- Registro moduli e navigazione avanti/indietro: implementati.
- Inventario GLoot: voce predisposta; modulo da importare e collegare.
- Esplosioni e ostacoli: voce predisposta; modulo da importare e collegare.
- Test automatici del launcher: aggiunti.
- Validazione continua: GitHub Actions con Godot 4.4.1.

## Avvio

Aprire questa cartella come progetto Godot 4.4.1 oppure eseguire:

```bash
godot --path .
```

Test headless:

```bash
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/test_launcher.gd
godot --headless --path . --quit-after 3
```

## Struttura

- `scenes/launcher/`: scena principale del launcher.
- `scripts/launcher/`: catalogo moduli e navigazione.
- `tests/`: test automatici della suite.
- `modules/`: destinazione dei moduli indipendenti da integrare.
- `.github/workflows/`: validazione Godot automatica.

## Regole

- Ogni modulo mantiene scena, codice, documentazione e test autonomi.
- Non creare script o scene monolitiche.
- I componenti già validati vanno riutilizzati, non riscritti senza motivazione tecnica.
- Un test headless superato non equivale a una prova visiva/manuale.
- Nessuna modifica al repository principale del gioco o al suo `main`.
- Dopo validazione e conferma, il branch verrà trasferito nel repository privato Archivio-game; il codice pubblico resterà disponibile nella cronologia Git.
