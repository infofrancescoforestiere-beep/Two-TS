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

## Distinzione dal miniboss Slime del secondo piano

Questo componente **non è** il miniboss della stanza `floor_2_slime` di TWO. Il miniboss è un incontro distinto: precipita al centro dell'arena, lascia pozze che rallentano e generano altri Slime, può essere danneggiato con la spada o con pietre affilate e ha una propria sequenza di morte. Non importare TS nell'arena del miniboss e non trasferire a TS le sue meccaniche di proliferazione, pozze o vulnerabilità.

TS resta il predatore didattico da inseguimento e inglobamento: il suo esito è il Game Over del tutorial, senza passare dal sistema standard dei cuori.

## Fuori ambito

Gli Slime delle normali partite — compresi sputo, mira predittiva, varianti turbo, schizzanti ed elementali, e le relative pozze — non fanno parte di questo laboratorio.

Anche la caduta dal soffitto e la divisione presso pozze del pavimento sono componenti distinti: non vanno aggiunti qui senza una decisione esplicita.

## Regole di sviluppo

- Il laboratorio deve poter essere eseguito e testato autonomamente.
- Non copiare asset o codice proprietario dal repository principale TWO.
- Registrare provenienza e licenze di ogni codice o risorsa esterna eventualmente utilizzata.
- Non assegnare una licenza permissiva al progetto senza una decisione esplicita.

## Stato attuale

Il prototipo autonomo è implementato e la validazione automatica su Godot 4.4.1 è stata superata.

Comportamento presente:

- rilevamento del Cittadino e inseguimento;
- collisione fisica con muri e giocatore (corpo circolare, layer nemici e mask ambiente/giocatore);
- avvio dell'inglobamento al contatto fisico; il raggio di contatto predefinito tiene conto dei collider del Cittadino e dello Slime;
- trascinamento progressivo del giocatore verso il centro dello Slime;
- riduzione progressiva della scala del giocatore;
- corpo gelatinoso procedurale con oscillazione, occhi e riflesso, senza sprite esterni;
- completamento dell'inglobamento e segnale di Game Over emesso una sola volta.

La suite headless verifica anche che una parete solida blocchi l'inseguimento e che, rimossa la parete, lo Slime raggiunga il collider del giocatore. Verifica inoltre che il Game Over da inglobamento non sottragga cuori né chiami il danno standard. Il test copre la collisione diretta, non il pathfinding attorno agli ostacoli.

I valori di velocità, distanze, durata e dimensioni sono parametri provvisori configurabili, non bilanciamento definitivo.

## Limiti ancora aperti

- La grafica è un segnaposto procedurale, non l'artwork definitivo.
- Collisioni con muri e integrazione nella scena reale del tutorial non sono ancora collaudate.
- Il segnale di Game Over deve ancora essere collegato al flusso di fine tutorial di TWO.
- Non è stata eseguita una prova visiva in una build giocabile: la verifica attuale è automatizzata e headless.
