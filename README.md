# TWO-TS — Tutorial Slime

Laboratorio autonomo per progettare, sviluppare e collaudare lo Slime che compare nel tutorial di **The Wrong One (TWO)**.

## Comportamento previsto

Questo Slime è il predatore del tutorial. **La riproduzione asessuata incontrollata tramite pozze riproduttive è una peculiarità esclusiva di questo incontro/tutorial** e non va generalizzata agli altri Slime. Il prototipo TS attuale si concentra sull'inseguimento, la cattura e l'inglobamento; il sistema delle pozze riproduttive è stato prototipato e superato il primo collaudo automatico; restano da verificare i percorsi curvi e il tempo di schiusa.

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

Il prototipo, la meccanica di fuga e il primo sistema di pozze riproduttive hanno superato la validazione automatica su Godot 4.4.1. La riproduzione è stata integrata con la PR #4. La suite include una regressione che verifica sia la fuga riuscita prima della scadenza, sia il fatto che spingere contro un ostacolo non sospenda il timer.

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
- l'originale lascia una pozza ogni due diametri di percorso effettivamente percorso, lasciando un intervallo vuoto equivalente a un diametro;
- ogni pozza può generare un solo Slime; gli Slime nati dalle pozze hanno la riproduzione disattivata.

La suite headless verifica anche che una parete solida blocchi l'inseguimento e che, rimossa la parete, lo Slime raggiunga il collider del giocatore. Verifica la fuga prima della scadenza, la ricattura e il Game Over quando il giocatore continua a spingere contro un ostacolo senza riuscire a liberarsi. Il Game Over da inglobamento non sottrae cuori né chiama il danno standard. Il test copre la collisione diretta, non il pathfinding attorno agli ostacoli.

I valori di velocità, distanze, durata e dimensioni sono parametri provvisori configurabili, non bilanciamento definitivo.

## Limiti ancora aperti

- Il tempo e l'animazione fra comparsa della pozza e nascita del nuovo Slime non sono ancora definiti: il prototipo espone il singolo evento di schiusa, senza imporre una durata arbitraria.
- Il tracciamento del percorso è ancora da verificare con curve strette e ostacoli; il test attuale copre un percorso rettilineo.

- La grafica è un segnaposto procedurale, non l'artwork definitivo.
- Collisioni con muri e integrazione nella scena reale del tutorial non sono ancora collaudate.
- Il segnale di Game Over deve ancora essere collegato al flusso di fine tutorial di TWO.
- Non è stata eseguita una prova visiva in una build giocabile: la verifica attuale è automatizzata e headless.
