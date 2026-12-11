# Design

Il linguaggio visivo è **liquid glass sobrio**. Vetro con trasparenze, bordo luminoso appena percettibile, sfondo sfocato scelto dall'utente. Niente aloni forti, niente colori accesi, niente spazio vuoto esagerato.

Vale per il **tablet**, che è lo schermo della stanza. L'app del telefono riusa colori, raggi e tipografia, ma con misure da dito.

## Regola di base: nessun pixel senza funzione

Ogni zona dello schermo ha un compito: mostrare un dato, ricevere un tocco, separare due zone. Se una zona non ha un compito, si toglie.

La composizione è **asimmetrica e ancorata alla griglia**: il contenuto forte a sinistra, il secondario a destra, una riga di stato in basso. Mai tutto centrato.

## Tela e formato dello schermo

Lo schermo misurato è **1280 × 800 px, densità 160 dpi**: in Flutter 1 dp = 1 px, quindi la tela di progetto è **1280 × 800 dp** e ogni misura qui sotto è in dp esatti. Non serve alcun fattore di scala.

Il formato è 16:10, non quadrato. Le pagine occupano **tutto** lo schermo: uno schermo largo riempito a metà sembra un errore. La tela quadrata resta solo come regola di riserva per un eventuale schermo quadrato: in quel caso si usa un quadrato di lato `min(larghezza, altezza)`, centrato, e ai lati resta lo sfondo.

Rotazione: bloccata in orizzontale (0°).

### Pagine del tablet

- **Home**: pagina separata, non fa parte della griglia. Al centro l'orologio lock-screen, nell'angolino alto-destro (x 1000–1216, y 64–300) sempre visibile il widget meteo.
- **Griglia widget**: 12 slot, 4 colonne × 3 righe. Ogni slot è un quadratino di **296 × 224 dp** (4 colonne × 74 + 3 canalini × 24 = 364, più margini). Un widget può occupare 1, 2×1, 1×2 o 2×2 slot.

| Dimensione widget | Slot occupati | Dimensione complessiva |
| --- | --- | --- |
| 1 slot | 1×1 | 296 × 224 |
| 2×1 (doppio orizzontale) | 2×1 | 668 × 224 |
| 1×2 (doppio verticale) | 1×2 | 296 × 472 |
| 2×2 (quadro) | 2×2 | 668 × 472 |

Il telefono compone la griglia: quali widget e dove. Il backend memorizza la disposizione e la serve al tablet via WebSocket.

## Griglia e spaziature

### Tela di base (tutte le pagine)

- Margine esterno: **64**.
- Griglia di base: **12 colonne** dentro i margini, larghezza colonna **74**, canalino **24**.
- Unità di spaziatura: multipli di **8**.
- Distanza minima fra due aree di tocco: **24**.

### Calcolo colonna

| Valore | Calcolo | Risultato |
| --- | --- | --- |
| 12 colonne × 74 | 12 × 74 | 888 |
| 11 canalini × 24 | 11 × 24 | 264 |
| Somma | 888 + 264 | 1152 |
| + 2 margini × 64 | 1152 + 128 | 1280 |

### Griglia widget (pagine griglia)

| Valore | Calcolo | Risultato |
| --- | --- | --- |
| 1 slot = 1 colonna | 74 + 24 (canalino dx, solo se non ultima) | 98 larghezza effective |
| 1 slot = 1 riga | 224 altezza (y corpo 88–720 = 632, 3 righe = 210.66 → chiamato 224 per arrotondamento su 3) |

Ogni slot è delimitato da un padding interno di **8** dal bordo del widget, e la distanza tra slot adiacenti è il canalino di griglia (24).

## Vetro

| Proprietà | Valore |
| --- | --- |
| Riempimento | bianco a **6 %** (pannello grande) o **9 %** (controllo piccolo) |
| Bordo | 1 px, bianco a **12 %** |
| Luce sul bordo alto | gradiente dall'alto: bianco 18 % → 0 % nei primi 40 px |
| Ombra | `0 8 32 rgba(0,0,0,0.25)`, niente ombra colorata |
| Sfocatura interna | **nessuna** sul vetro: lo sfondo è già sfocato una volta sola |
| Opacità massima di un pannello | **14 %** |

Divieti: niente aloni con blur > 40, niente bagliori su testo o icone, niente gradienti colorati.

## Raggi

| Elemento | Raggio |
| --- | --- |
| Chip, pulsante icona piccolo | **24** |
| Pulsante principale, riga di lista | **32** |
| Pannello / card | **40** |
| Pannello che occupa un blocco intero | **56** |
| Pulsante tondo | **50 %** |
| Immagine di sfondo | nessun raggio |

Un elemento figlio ha raggio **8 in meno** del genitore.

## Colori

| Ruolo | Valore |
| --- | --- |
| Testo primario | `#F2F4F6` a **92 %** |
| Testo secondario | `#F2F4F6` a **64 %** |
| Testo terziario / unità | `#F2F4F6` a **40 %** |
| Separatore | bianco a **10 %** |
| Luce accesa | `#F2D9B0` (ambra desaturata), icona piena, fondo al 14 % |
| Luce spenta | `#F2F4F6` a **32 %** |
| Non raggiungibile | `#E8B4A8` a **80 %** |

Nessun colore con saturazione sopra il 25 %. L'accento è la luminosità.

## Tipografia

Font: **Inter**, pesi **200 e 300**. Il 400 solo per i numeri dell'orologio se il 300 è troppo sottile.

| Ruolo | Dimensione | Peso | Spaziatura | Interlinea |
| --- | --- | --- | --- | --- |
| Ora | **176** | 200 | −0.03 em | 1.0 |
| Valore grande (temperatura) | **120** | 200 | −0.02 em | 1.0 |
| Titolo schermata | **48** | 300 | −0.01 em | 1.15 |
| Valore normale | **40** | 300 | 0 | 1.2 |
| Etichetta | **28** | 300 | 0.02 em | 1.3 |
| Didascalia / unità | **22** | 300 | 0.04 em | 1.3 |

- Dimensione minima: **22**.
- Gerarchia per dimensione e opacità, non per colore.
- Cifre tabellari: l'ora non deve ballare fra 11:11 e 12:00.
- Sul pannello da 8 pollici il carattere da 176 è alto circa 2,7 cm: si legge a un braccio.

## Aree di tocco (tablet)

| Tipo | Misura minima |
| --- | --- |
| Qualsiasi controllo | **88 × 88** |
| Controllo frequente (interruttore luci) | **120 × 120** |
| Altezza di una riga toccabile | **96** |
| Distanza dal bordo | **64** |

L'icona può essere più piccola (48–56): è l'area sensibile che deve essere grande.

## Movimento

| Azione | Durata | Curva |
| --- | --- | --- |
| Pressione di un pulsante (scala 0.96) | **120 ms** | `easeOutCubic` |
| Cambio di stato (luce, colore icona) | **200 ms** | `easeOutCubic` |
| Comparsa di un pannello (opacità + 8 px) | **240 ms** | `Cubic(0.22, 1, 0.36, 1)` |
| Scorrimento fra pagine | segue il dito, assestamento **300 ms** | `Cubic(0.22, 1, 0.36, 1)` |
| Cambio sfondo ricevuto dal backend | **600 ms** dissolvenza incrociata | `easeInOut` |
| Attenuazione dello schermo | **600 ms** | `easeInOut` |
| Caricamento | nessuna rotella: dati vecchi al 40 % | — |

Regole: niente rimbalzo, niente molle, al massimo **due** animazioni insieme, niente animazioni in loop. Il tablet ha 59,99 Hz: un frame ogni 16,7 ms, quindi le animazioni devono restare brevi e povere. "Riduci movimento" porta a 0 tutte le durate.

## Sfondo animato

Lo sfondo è uno dei tre elementi che evolvono nel tempo. Tre varianti:

Nel backend:

Lo sfondo è un file (PNG/JPEG/MP4/WebM) ricevuto dal telefono. Il backend lo converte in una sequenza di frame sfocati, uno per ogni stato dello sfondo. Il tablet riceve i frame già sfocati e li mostra con cross-fade.

### Foto statica (varianti A)

1. Il telefono carica un PNG/JPEG (max 8 MB), già tagliato 16:10.
2. Il backend la ridimensiona a **1280 × 800**.
3. Applica velo nero **35 %** e saturazione **0.6**.
4. Riduce a **640 × 400** e applica **una sola** gaussiana con `sigma = 12`.
5. Riporta a **1280 × 800** con interpolazione morbida e salva `cache/sfondo_sfocato.png` con l'hash del sorgente. Se l'hash non cambia, non rifà niente.
6. Il tablet carica il PNG una volta e lo tiene in cache locale.

### Sfondo animato (varianti B-D)

| Variante | Descrizione | Flusso |
| --- | --- | --- |
| **Video loop** (B) | MP4/WebM, 3-10 secondi, risoluzione bassa, titolo. Il backend lo decode frame per frame, sfocà ogni frame, e li serve in sequenza al tablet con `ETag` = versione + numero frame. | Telefono carica il video → backend lo scompone in frame sfocati → tabella i frame con versione → tablet li scarica e fa cross-fade 600 ms fra un frame e l'altro. |
| **Gradiente animato** (C) | Il backend genera un gradiente (colore base che si muove) e lo converte in sequenza di frame sfocati. Il gradiente è programmato: colore A → colore B in 600 ms, poi B → A in 600 ms, loop. | Backend genera i frame (es. 12 frame per ciclo) → tabella con versione → tablet scarica e fa cross-fade 600 ms. |
| **Sequenza foto** (D) | Il telefono carica 4-8 foto della stessa scena in momenti diversi. Il backend le sfocà tutte e le gira in loop. | Telefono carica le foto → backend sfocà e crea sequenza → tabella → tablet cross-fade. |

### Regole comuni a tutte le varianti

- Il tablet **non calcola** nessuna sfocatura: riceve frame già sfocati, isolati in `RepaintBoundary`.
- **Nessun `BackdropFilter`, nessun `ImageFiltered`, nessun `saveLayer`** sul tablet.
- Durante lo scorrimento il layer dello sfondo si sposta di `offsetPagina × 0.3` con `Transform.translate` e resta a scala **1.06** per non scoprire i bordi.
- Un frame è esattamente **1280 × 800**, quindi si mostra con `BoxFit.cover` e nessun ridimensionamento visibile.
- Una sola immagine in memoria per volta: nessun secondo file per i pannelli.
- Se il telefono cambia sfondo due volte in fretta, vince la versione più recente.
- Il tablet riceve la versione nuova e fa cross-fade 600 ms con `easeInOut`.

### Prestazioni

- Un video loop a 1080p e 5 secondi genera circa 150 frame a 30 fps. Il backend non serve tutti: serve 1 frame ogni 330 ms (3 fps), abbastanza per un movimento lento.
- Il tablet scarica i frame in avanti: se perde un frame, usa l'ultimo disponibile e continua.
- **Niente animazioni in loop sul tablet**: il loop è nel contenuto dello sfondo, non nell'app.

## Cosa è vietato sul tablet

- Sfondi animati, video, particelle.
- Più di **due** strati di vetro sovrapposti.
- Icone colorate o emoji.
- Testo su immagine senza velo.
- Bordi luminosi sopra il 20 %.
- Qualsiasi cosa che ricalcoli pixel durante lo scorrimento.
