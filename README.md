# TWO-TS — Tutorial Slime

Laboratorio autonomo per progettare, sviluppare e collaudare lo Slime che compare nel tutorial di **The Wrong One (TWO)**.

## Comportamento previsto

Questo Slime è il predatore del tutorial. **La riproduzione asessuata incontrollata tramite pozze riproduttive è una peculiarità esclusiva di questo incontro/tutorial** e non va generalizzata agli altri Slime. Il prototipo TS copre inseguimento, cattura, inglobamento, fuga e il primo ciclo di riproduzione tramite pozze.

Il suo comportamento da realizzare e verificare comprende:

1. Attesa o stato dormiente, se previsto dalla scena.
2. Rilevamento del giocatore.
3. Inseguimento del giocatore.
4. Contatto e avvio dell'inglobamento.
5. Inglobamento progressivo, chiaramente leggibile dal giocatore.
6. Completamento dell'inglobamento e **Game Over del tutorial**.
7. Deposizione di pozze durante l'inseguimento e nascita automatica di Slime discendenti.

La minaccia deve comunicare urgenza: il giocatore deve capire che deve fuggire. Non è semplicemente un nemico da sconfiggere svuotandogli una barra della salute.

## Obiettivi del laboratorio

- Realizzare il comportamento in modo indipendente dal progetto principale TWO.
- Definire e testare separatamente rilevamento, inseguimento, contatto, inglobamento e conclusione del tutorial.
- Mantenere il codice modulare e documentare le interfacce necessarie per la futura integrazione.
- Importare in TWO soltanto una versione verificata e adattata alla sua architettura.

## Ritorno dello Slime nell'ultimo piano

Lo stesso Slime tornerà nell'ultimo piano come rivincita personale: una sola volta per personaggio, con una sequenza di diapositive che richiama la morte nel tutorial. La vittoria sbloccherà permanentemente un oggetto del set personale del personaggio. Dopo quella prima vittoria, lo Slime potrà ricomparire come miniboss ordinario, senza flashback e senza la ricompensa esclusiva.

Questa progressione narrativa e il sistema di ricompense appartengono al gioco principale: non sono implementati in questo laboratorio autonomo.

## Fuori ambito

Gli Slime ordinari e le loro varianti — sputo, mira predittiva, turbo, schizzanti ed elementali, chiazze viscose e relativi effetti — non fanno parte di questo laboratorio.

La caduta dal soffitto e la sequenza cinematografica del ritorno nell'ultimo piano sono componenti del gioco principale, non del prototipo autonomo TS.

## Regole di sviluppo

- Il laboratorio deve poter essere eseguito e testato autonomamente.
- Non copiare asset o codice proprietario dal repository principale TWO.
- Registrare provenienza e licenze di ogni codice o risorsa esterna eventualmente utilizzata.
- Non assegnare una licenza permissiva al progetto senza una decisione esplicita.

## Stato attuale

Il prototipo, la meccanica di fuga e il sistema di pozze riproduttive hanno superato la validazione automatica su Godot 4.4.1. La riproduzione è integrata in `main` tramite la PR #4. È ora implementata anche la schiusa automatica, con durata casuale configurabile fra 3 e 5 secondi.

Comportamento presente:

- rilevamento del Cittadino e inseguimento;
- collisione fisica con muri e giocatore (corpo circolare, layer nemici e mask ambiente/giocatore);
- avvio dell'inglobamento al contatto fisico; il raggio di contatto predefinito tiene conto dei collider del Cittadino e dello Slime;
- inglobamento progressivo del giocatore;
- possibilità di liberarsi muovendosi con decisione verso l'esterno prima che il timer di tre secondi termini; il tentativo di fuga non mette in pausa il timer;
- ripristino della scala e ritorno all'inseguimento se il giocatore si libera;
- riduzione progressiva della scala del giocatore durante una cattura non interrotta;
- corpo gelatinoso procedurale con oscillazione, occhi e riflesso, senza sprite esterni;
- completamento dell'inglobamento e segnale di Game Over emesso una sola volta;
- l'originale lascia una pozza ogni due diametri di percorso effettivamente percorso, lasciando un intervallo vuoto equivalente a un diametro; il punto di deposito segue la traiettoria realmente percorsa anche in curva e in inversione;
- ogni pozza resta inizialmente quasi immobile, poi pulsa e si gonfia nell'ultima fase dell'incubazione;
- dopo un tempo casuale configurabile fra 3 e 5 secondi, ogni pozza genera automaticamente un solo Slime;
- gli Slime nati dalle pozze hanno la riproduzione disattivata.

La suite headless verifica che lo Slime trovi un percorso attorno a una parete finita e raggiunga il giocatore, oltre a controllare il contatto, la fuga prima della scadenza, la ricattura e il Game Over quando il giocatore continua a spingere contro un ostacolo senza riuscire a liberarsi. Il Game Over da inglobamento non sottrae cuori né chiama il danno standard. Per la riproduzione, verifica la distanza di deposizione su linea retta, curva a 90 gradi e inversione di direzione, la schiusa singola manuale e la schiusa automatica con durata ridotta in ambiente di test, controllando che il discendente non possa riprodursi.

L'inseguimento usa una griglia A* costruita dinamicamente nello spazio fisico: le celle non sufficientemente libere per il corpo dello Slime vengono escluse, i percorsi evitano il taglio diagonale degli angoli e il percorso viene ricalcolato a intervalli configurabili o quando il bersaglio si sposta. Se non trova un percorso, lo Slime attende e riprova invece di continuare a spingere contro l'ostacolo. Il layer fisico 3 (bitmask 4) è riservato ai blocchi delle porte: lo Slime lo include nella propria collision mask, mentre il giocatore può ignorarlo. In questo modo una porta resta un confine invalicabile per il nemico anche quando è attraversabile dal giocatore.

I valori di velocità, distanze, durata e dimensioni sono parametri provvisori configurabili, non bilanciamento definitivo. Il tempo di incubazione predefinito è compreso fra 3 e 5 secondi; la pozza inizia a pulsare visibilmente nell'ultima parte dell'attesa.

## Limiti ancora aperti

- Il test della scia copre segmenti rettilinei, una curva a 90 gradi e un'inversione. Resta da verificare il posizionamento rispetto a ostacoli reali e collisioni del livello.
- La grafica è un segnaposto procedurale, non l'artwork definitivo.
- Il pathfinding è coperto da un test automatico con una parete finita. È stato aggiunto anche un test per una porta attraversabile dal giocatore ma invalicabile per lo Slime; questo nuovo test non è ancora stato eseguito in Godot. Restano da collaudare mappe articolate, corridoi stretti, ostacoli dinamici e prestazioni in livelli grandi.
- Collisioni e integrazione nella scena reale del tutorial non sono ancora collaudate.
- Il segnale di Game Over deve ancora essere collegato al flusso di fine tutorial di TWO.
- Non è stata eseguita una prova visiva in una build giocabile: la verifica attuale è automatizzata e headless.
