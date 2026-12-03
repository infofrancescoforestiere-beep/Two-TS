# Modulo Esplosioni e ostacoli

Porting del prototipo già sviluppato e collaudato nel laboratorio TWO-TS e successivamente archiviato in Archivio-game.

## File

- `scripts/modules/explosions/`: ostacoli, porte, pattern, cariche, status descriptor e scena dimostrativa.
- `scenes/modules/explosions_lab.tscn`: laboratorio interattivo.
- `tests/modules/test_explosions.gd`: regressione automatica del modulo.

## Controlli

- Click sinistro: piazza una carica su una cella libera.
- Click destro: rimuove una carica non detonata.
- SPAZIO: innesca la prima carica e risolve le reazioni a catena.
- R: ripristina lo scenario.
- I: attiva/disattiva l'immunità ai danni da esplosione del Soldato.
- Pulsante in alto a sinistra: torna al launcher.

## Regole già implementate

- Ostacoli con punti vita configurabili; gli ostacoli standard hanno 1 PV.
- Esplosione cardinale e diagonale su griglia.
- Le pareti solide bloccano il blast; gli ostacoli distruttibili non lo assorbono.
- Il blast resta entro le celle della stanza/corridoio fornite.
- Reazioni a catena, ogni carica detona una sola volta.
- Danno giocatore separato dalla geometria; immunità ricevuta come parametro.
- Descrittori di status con destinazione centro o intera impronta del blast; gli effetti non vengono ancora simulati.

## Verifica

Eseguire con Godot 4.4.1:

```bash
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/modules/test_explosions.gd
```

GitHub Actions [run #37](https://github.com/infofrancescoforestiere-beep/Two-TS/actions/runs/47153103192) ha completato con SUCCESS su Godot 4.4.1: 38 controlli, 0 fallimenti. La scena interattiva viene caricata anche nel test di integrazione. Resta da eseguire la prova visiva/manuale sul PC.
