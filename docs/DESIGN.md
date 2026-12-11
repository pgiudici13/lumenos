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

## Griglia e spaziature

- Margine esterno: **64**.
- Griglia: **12 colonne** dentro i margini, larghezza colonna **74**, canalino **24**.
- Unità di spaziatura: multipli di **8**.
- Distanza minima fra due aree di tocco: **24**.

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

## Lo sfondo sfocato una volta sola

La sfocatura è l'operazione più cara. Non si fa sul tablet e non si fa a ogni frame: si fa **una volta nel backend**, quando l'utente cambia sfondo.

Nel backend:

1. riceve l'immagine dal telefono, già tagliata 16:10;
2. la ridimensiona a **1280 × 800**;
3. applica velo nero **35 %** e saturazione **0.6**;
4. la riduce a **640 × 400** e applica **una sola** gaussiana con `sigma = 12`;
5. la riporta a **1280 × 800** con interpolazione morbida e salva `cache/sfondo_sfocato.png` con l'hash del sorgente. Se l'hash non cambia, non rifà niente.

Sul tablet:

- lo sfondo è un PNG locale già pronto, in un `RepaintBoundary`;
- **nessun `BackdropFilter`, nessun `ImageFiltered`, nessun `saveLayer`**;
- durante lo scorrimento l'immagine si sposta di `offsetPagina × 0.3` con `Transform.translate` e resta a scala **1.06** per non scoprire i bordi;
- il PNG è esattamente **1280 × 800**, quindi si mostra con `BoxFit.cover` e nessun ridimensionamento visibile;
- una sola immagine in memoria: nessun secondo file per i pannelli. La morbidezza basta perché è già sfocata.

## Cosa è vietato sul tablet

- Sfondi animati, video, particelle.
- Più di **due** strati di vetro sovrapposti.
- Icone colorate o emoji.
- Testo su immagine senza velo.
- Bordi luminosi sopra il 20 %.
- Qualsiasi cosa che ricalcoli pixel durante lo scorrimento.
