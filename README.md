# TWO-TS — Tutorial Slime

Laboratorio autonomo per progettare, sviluppare e collaudare lo Slime che compare nel tutorial di **The Wrong One (TWO)**.

## Comportamento previsto

Questo Slime è un predatore da contatto. **Non sputa proiettili e non lascia pozze viscose.**

Il suo comportamento da realizzare e verificare comprende:

1. Attesa o stato dormiente, se previsto dalla scena.
2. Rilevamento del giocatore.
3. Inseguimento del giocatore.
4. Contatto e avvio dell'inglobamento.
5. Inglobamento progressivo, chiaramente leggibile dal giocatore.
6. Completamento dell'inglobamento e **Game Over del tutorial**.

La minaccia deve comunicare urgenza: il giocatore deve capire che deve fuggire. Non è semplicemente un nemico da sconfiggere svuotandogli una barra della salute.

## Obiettivi del laboratorio

- Realizzare il comportamento in modo indipendente dal progetto principale TWO.
- Definire e testare separatamente rilevamento, inseguimento, contatto, inglobamento e conclusione del tutorial.
- Mantenere il codice modulare e documentare le interfacce necessarie per la futura integrazione.
- Importare in TWO soltanto una versione verificata e adattata alla sua architettura.

## Fuori ambito

Gli Slime delle normali partite — compresi sputo, mira predittiva, varianti turbo, schizzanti ed elementali, e le relative pozze — non fanno parte di questo laboratorio.

Anche la caduta dal soffitto e la divisione presso pozze del pavimento sono componenti distinti: non vanno aggiunti qui senza una decisione esplicita.

## Regole di sviluppo

- Il laboratorio deve poter essere eseguito e testato autonomamente.
- Non copiare asset o codice proprietario dal repository principale TWO.
- Registrare provenienza e licenze di ogni codice o risorsa esterna eventualmente utilizzata.
- Non assegnare una licenza permissiva al progetto senza una decisione esplicita.

## Stato

Repository appena avviato. Specifica comportamentale iniziale; implementazione e test automatici da realizzare.
