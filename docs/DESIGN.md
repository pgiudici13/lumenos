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

- **Home**: pagina separata, non fa parte della griglia. Al centro l'orologio lock-screen; in basso a destra il meteo, **senza pannello**: icona, temperatura, condizione e min/max scritti direttamente sullo sfondo, allineati a destra (bordo destro a 64, bordo basso a 96).

L'orologio ha cinque formati: **orizzontale** ("13:47"), **verticale** (ore sopra i minuti, corpo 0,78 × dimensione), **in linea** (ore grandi e minuti più piccoli di fianco), **esteso** (ora grande, data e luogo sotto) e **analogico**. Il quadrante analogico è **solo linee**: un contorno di 1 px, 60 tacche ogni 6° e due lancette, senza vetro, senza ombra e senza sfocatura; il cerchio ha diametro 2 × dimensione.
- **Griglia widget**: 12 slot, 4 colonne × 3 righe. Ogni slot vale **3 colonne** di griglia: 3 × 74 + 2 × 24 = **270** di larghezza, **194** di altezza (corpo 88–720 = 632, meno 2 canalini, diviso 3). Un widget può occupare 1, 2×1, 1×2 o 2×2 slot.

| Dimensione widget | Slot occupati | Dimensione complessiva |
| --- | --- | --- |
| 1 slot | 1×1 | 270 × 194 |
| 2×1 (doppio orizzontale) | 2×1 | 564 × 194 |
| 1×2 (doppio verticale) | 1×2 | 270 × 412 |
| 2×2 (quadro) | 2×2 | 564 × 412 |

Controllo: 4 colonne × 270 + 3 canalini × 24 = 1152 = larghezza del contenuto (1280 − 2 × 64). Le misure precedenti (296 × 224, 2×1 da 668) non stavano nella tela: 4 × 296 + 3 × 24 = 1256, più i due margini fa 1384, oltre i 1280 disponibili.

Il telefono compone la griglia: quali widget e dove. Il backend memorizza la disposizione e la serve al tablet via WebSocket.

- **Luci**: una pagina sola, comandata **insieme** (un interruttore, una barra di luminosità e un colore per tutte e tre); le singole luci stanno in un sotto-menu che si apre sopra la pagina.
- **Tendina delle app**: quattro tile da 270 × 194 (Meteo, Luci, Orologio, Impostazioni) e sotto la cartella **Altre app** (1152 × 168) con le pillole delle schermate di Android. In alto la versione a schermo, oggi **alpha 0.6** (`lib/versione.dart`).
- **Widget aperto**: la scheda si apre **partendo dalla sua tile** e si estende fino alla misura piena al centro.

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
| 1 slot = 3 colonne | 3 × 74 + 2 × 24 | 270 |
| 1 slot = 1 riga | (632 − 2 × 24) / 3 | **194,67** |
| Passo orizzontale | 270 + 24 | 294 |
| Passo verticale | 194 + 24 | 218 |

Il primo slot parte a x = 64, y = 88. Il padding interno di un pannello è **24**; la distanza fra due pannelli vicini è il canalino di griglia (24).

## Vetro

Il vetro segue `docs/LIQUID-GLASS.md`: **superfici stratificate**, non card con il blur sopra.

| Strato | Valore |
| --- | --- |
| Tinta (pannello) | `#101828` al **35 %** in alto a sinistra → `#0A0F1A` al **25 %** in basso a destra |
| Tinta (controllo piccolo) | `#1A2436` al 48 % → `#0E1420` al 36 % |
| Tinta opaca (tendine, widget aperto) | `#101828` al **90 %** → `#080D16` al **85 %** |
| Velo bianco (il materiale) | bianco **10 %** in alto a sinistra → **3 %** in basso a destra |
| Riflesso in alto | bianco 25 % → 0 % sui primi 10 % di altezza |
| Bordo | 1 px: bianco **36 %** in alto a sinistra → 24 % → **14 %** in basso a destra |
| Ombra | `0 18 48 rgba(0,0,0,0.22)` con spread −12, più `0 2 8 rgba(0,0,0,0.12)` |
| Sfocatura | **`BackdropFilter` con sigma 6 solo da fermo** (3,6 sui controlli piccoli), dentro il pannello, mai uno sull'altro. Mentre lo schermo si muove (scorrimento, trascinamento, cambio pagina) il filtro non entra proprio nell'albero: resta la sola tinta traslucida, che ha già il velo bianco dentro (**un gradiente solo**, non due livelli). Da fermo si deve sentire appena: non è un effetto grafico. Era 18, poi 12: sul tablet costavano troppo. Nelle impostazioni "Vetro → Leggero" il sigma resta 0 anche da fermo. Il **centro di controllo non sfoca mai** (`senzaSfocatura`): è quasi opaco e la sua tinta è più densa, così resta leggibile senza filtro. La **scheda di un widget** accende il filtro solo nella posizione finale: animazione finita più `Misure.pausaVetro` = 260 ms di attesa. Durante l'apertura, la chiusura e il trascinamento il vetro è traslucido |
| Riflesso in alto | **nessuno**: niente striscia bianca sui bordi alti |

L'ordine degli strati, dal fondo: tinta, velo bianco, riflesso, contenuto, bordo. Sono tutte decorazioni: il contenuto non si ridisegna.

I pannelli della griglia usano il vetro normale, così lo sfondo si vede attraverso. Le tendine e il widget aperto usano il vetro opaco: devono staccarsi dal contenuto che resta dietro.

Il meteo della Home non ha vetro: sta scritto direttamente sullo sfondo, in basso a destra.

Divieti: niente gradienti arcobaleno, niente bagliori su testo o icone, nessun blur sopra il pannello.

## Raggi

Pannelli larghi **fra 20 e 28**, come da guida `LIQUID-GLASS.md`.

| Elemento | Raggio |
| --- | --- |
| Chip, pillola | **14** |
| Riquadro del centro di controllo, riga | **20** |
| Pannello / card / widget della griglia | **24** |
| Pannello grande (tendine, widget aperto) | **28** |
| Pulsante tondo | **50 %** |
| Immagine di sfondo | nessun raggio |

Un elemento figlio ha raggio **4 in meno** del genitore.

## Colori

| Ruolo | Valore |
| --- | --- |
| Testo primario | `#F5F7FC` a **92 %** |
| Testo secondario | `#AEB9CA` a **64 %** |
| Testo terziario / unità | `#AEB9CA` a **50 %** |
| Separatore | bianco a **10 %** |
| Luce accesa | `#F3C77B` (ambra desaturata), icona piena, fondo al 14 % |
| Luce spenta | `#AEB9CA` a **32 %** |
| Non raggiungibile | `#FF8585` a **80 %** |
| Accenti | ambra `#F3C77B`, menta `#8BE2C3`, blu `#8AB8FF`, rosso `#FF8585` |
| Tinta dello sfondo | ambra `#F3C77B`, menta `#8BE2C3`, blu `#8AB8FF`, viola `#B49AF0`, sempre al 60 % di opacità e con intensità a scelta da 0 a 60 % |

Nessun colore con saturazione sopra il 25 %. Non si usano tutti gli accenti insieme: uno per volta, sul dato che conta. La menta dice "va bene", il rosso dice "non c'è".

Niente nero pieno `#000000`: anche i veli sono `#080B10` con l'opacità.

## Tipografia

Font: **Inter** (predefinito), pesi **200, 300 e 400**. Nelle impostazioni si possono scegliere anche **Manrope** e **Sora**, sempre 200 e 300. Il 400 solo per i numeri dell'orologio se il 300 è troppo sottile.

Il carattere scelto vale per tutto lo schermo; le misure della tabella non cambiano, quindi ogni testo che non sta più nella sua riga si rimpicciolisce invece di andare a capo (`FittedBox` dove serve).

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
| Comparsa di un pannello (opacità + **12 px** dal basso) | **240 ms** | `easeOutCubic` |
| Scorrimento fra pagine | segue il dito, assestamento **300 ms** | `Cubic(0.22, 1, 0.36, 1)` |
| Cambio sfondo ricevuto dal backend | **600 ms** dissolvenza incrociata | `easeInOut` |
| Comparsa a cascata dei pannelli | **100 ms** di distanza fra un pannello e il successivo | `easeOutCubic` |
| Apertura di un widget | dalla tile alla misura piena, **240 ms** | `easeOutCubic` |
| Tendina delle app | dissolvenza + 8 % dal basso, **320 ms** | `easeOutCubic` |
| Parallasse dello sfondo | sinusoide su 24 px a ogni giro di tre pagine | — |
| Caricamento | nessuna rotella: dati vecchi al 40 % | — |

Regole: durate fra 180 e 300 ms, niente rimbalzi, niente animazioni infinite, niente blur o gradienti animati. Al massimo **due** animazioni insieme. Il tablet ha 59,99 Hz: un frame ogni 16,7 ms. "Riduci movimento" porta a 0 tutte le durate.

La parallasse usa `sin(pagina / 3 × 2π) × 24`: è continua anche fra l'ultima pagina e la prima, quindi lo sfondo non salta e non lascia mai scoperto il bordo (la barra nera). Con scala 1.06 restano 38 px di margine su ogni lato.

## Sfondo animato

Lo sfondo è uno dei tre elementi che evolvono nel tempo. Tre varianti:

Nel backend:

Lo sfondo è un file (PNG/JPEG/MP4/WebM) ricevuto dal telefono. Il backend lo converte in una sequenza di frame sfocati, uno per ogni stato dello sfondo. Il tablet riceve i frame già sfocati e li mostra con cross-fade.

**Finché il backend non c'è** (tappa 2) il tablet usa quattro profili locali in `tablet/assets/sfondo/`: `notte`, `alba`, `salotto`, già 1280 × 800 e morbidi, più `gradiente`, disegnato per costruzione. Sono la stessa forma dei frame del backend: il passaggio al collegamento cambia solo la sorgente dell'immagine, non il widget. In build di debug si tocca l'orologio della Home per passare al profilo seguente; in release il tocco non fa niente.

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
- Il tablet sfoca **solo i pannelli** e **solo da fermo**: `BackdropFilter` sigma 18 dentro `Vetro`, spento mentre lo schermo si muove. Nessun `ImageFiltered`, nessun `saveLayer` grande.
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
