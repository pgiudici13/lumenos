# Struttura

Il tablet mostra due tipi di pagina: **Home** e **griglia widget**. Lo scorrimento è orizzontale, con il dito, e circolare.

Misure su tela **1280 × 800**, in dp. Il tablet non ha impostazioni e non ha menu: riceve lo stato, la griglia e lo sfondo dal backend e disegna.

## Struttura comune

| Zona | Posizione | Contenuto |
| --- | --- | --- |
| Sfondo | tutto lo schermo, strato 0 | frame sfocato dal backend (PNG o sequenza), parallasse 0.3× durante lo scorrimento |
| Intestazione | x 64, y 40 | nome schermata a 28, 40 %, tranne in Home dove è assente (home non ha titolo, vale solo l'orologio) |
| Corpo | fra 88 e 720 | contenuto sulla griglia |
| Indicatore | centro in basso, y 728 | tre puntini: attivo = pillola 32 × 8, inattivo = cerchio 8, distanza 16. y 728 garantisce marginine 64 dal basso (800 − 64 − 8 = 728) |
| Riga di stato | a destra, x 1000–1216, y 40 | solo se il backend non risponde: pallino + "Cervello non raggiungibile", 22 |

Regole comuni:
- ogni pagina occupa tutto lo schermo, senza margini fra le pagine;
- lo scorrimento parte dopo **24 px** orizzontali o **300 px/s**;
- un trascinamento verticale non cambia pagina;
- le barre di luminosità **non** si trascinano in orizzontale: si tocca il punto scelto;
- nessun pulsante "indietro": si torna alla Home scorrendo;
- dopo **120 s** senza tocchi lo schermo scende al 20 % di luminosità; il primo tocco lo riporta al 100 % e non esegue altro;
- se il backend non manda dati, restano gli ultimi ricevuti al 40 % con l'ora del ricevimento.

## 1. Home (pagina separata)

La Home non fa parte della griglia. È una pagina a sé stante, dedicata all'orologio lock-screen.

| Elemento | Posizione | Cosa fa al tocco |
| --- | --- | --- |
| Ora `HH:mm` | centro x 640, y 380, corpo personalizzabile (default 176) | niente |
| Data ("venerdì 11 dicembre") | x 64, y 380 (sotto l'orologio se grande, altrimenti affiancato a sinistra) | niente |
| Luogo ("Milano") | x 64, y 430 | niente |
| Widget meteo (angolino fisso) | x 1000–1216, y 64–300 | chiede al backend un aggiornamento immediato |

L'orologio è personalizzabile dal telefono:
- **Dimensione**: da 64 a 176 dp (default 176)
- **Peso**: 200, 300, 400 (default 200)
- **Colore**: testo primario, secondario o un colore neutro個人 (entro saturazione ≤ 25 %)
- **Allineamento**: centro o sinistra

Il meteo nell'angolino è sempre visibile:
- Icona meteo: x 1040, y 104, 96 × 96
- Temperatura: x 1040, y 220, corpo 120
- Condizione: x 1040, y 356, corpo 28
- Min / max e vento: x 1040, y 424, corpo 22, 40 %

Meteo vecchio: dati al 40 % e ora dell'ultimo aggiornamento al posto del vento. Nessun dato: "—" e "Meteo non disponibile".

La Home NON ha slot: è solo orologio + angolino meteo. Le pagine con griglia sono le pagine widget.

## 2. Griglia widget (12 slot)

Griglia 4 colonne × 3 righe. Ogni slot è **296 × 224 dp**. Un widget può occupare 1, 2×1, 1×2 o 2×2 slot, come configurato dal telefono.

| Dimensione widget | Slot | Dimensione |
| --- | --- | --- |
| 1 slot (1×1) | 1 | 296 × 224 |
| 2×1 (orizzontale doppio) | 2 | 668 × 224 |
| 1×2 (verticale doppio) | 2 | 296 × 472 |
| 2×2 (quadro) | 4 | 668 × 472 |

I widget disponibili (predefiniti):
- orario (con data e luogo)
- meteo (icona, temperatura, condizione, min/max, vento)
- luci (interruttore gruppo + barra, tre righe singole)
- musica (icona, stato, avanti/pausa/indietro)
- data (giorno mese anno)
- temperatura (solo valore grande)
- titolo (testo libero)
- vuoto (spazio, per layout)

Il telefono compone la griglia: quali widget, in quale slot, di quale dimensione. La disposizione viene salvata nel backend e servita al tablet via WebSocket. Il tablet si Limità a disegnare.

**Posizionamento slot**: il primo slot della prima riga inizia a x = 64, y = 88. Ogni slot aggiunge 98 (74 + 24 canalino) in orizzontale, tranne l'ultimo di ogni riga. Ogni riga aggiunge 224 in verticale. I canalini verticali tra le righe sono 24.

Esempio: slot 5 (seconda riga, prima colonna) = x 64, y 88 + 224 + 24 = 336.

Lo scorrimento è orizzontale per riga: scorrendo a destra si va alla riga seguente se si arriva alla fine. Un widget 2×2 occupa 4 slot e viene visualizzato come blocco unico.

## 3. Luci (pagina widget)

Se presente nella griglia, la pagina Luci mostra il gruppo e le tre luci singole.

| Elemento | Posizione | Cosa fa al tocco |
| --- | --- | --- |
| Pannello gruppo | x 48–1232, y 88–388 (1184 × 300), raggio 40 | — |
| Interruttore gruppo | cerchio 160, centro (192, 238) | accende o spegne tutte e tre |
| Stato gruppo | x 304, y 222, corpo 40 ("Accese"/"Spente") | — |
| Barra luminosità gruppo | x 384–1064, y 240, altezza 24, raggio 50 %, riempimento ambra 14 % | tocca un punto = imposta la luminosità di tutte e tre |
| Percentuale gruppo | x 1096, y 226, corpo 40 | — |
| Riga luce 1 (Sinistra) | x 48–1232, y 408–504 | tocco sulla riga = accende/spegne quella luce |
| Riga luce 2 (Centro) | y 516–612 | come sopra |
| Riga luce 3 (Destra) | y 624–720 | come sopra |
| Icona luce | cerchio 48, x 96 | — |
| Nome e stato | x 168, corpo 28 | — |
| Barra luminosità singola | x 900–1180, altezza 16 | tocca = imposta la luminosità di quella luce |

Bridge non raggiungibile: pannello al 40 %, "Bridge non raggiungibile" al posto dello stato; i comandi vanno in coda nel backend (un tentativo ogni 5 s, massimo 3); se un comando fallisce la barra torna al valore precedente in 200 ms.

Backend non raggiungibile: comandi disattivati, stato al 40 %, riga di stato in alto a destra.

## Luminosità

Il tablet non cambia la luminosità di sistema: usa `screenBrightness` sulla propria finestra. Nessun permesso speciale. Il valore arriva dal backend come percentuale 10–100 %; l'attenuazione dopo 120 s porta la finestra al 20 % con dissolvenza di 600 ms, e il primo tocco la riporta al valore scelto senza eseguire altro.

## Gesti

| Gesto | Effetto |
| --- | --- |
| Trascinamento orizzontale | cambia pagina; dopo l'ultima torna alla Home |
| Tocco breve | esegue l'azione; il controllo scende a 0.96 per 120 ms |
| Doppio tocco | nessun effetto |
| Pressione lunga | nessun effetto |
| Trascinamento verticale | niente |

## Barre di sistema

Il tablet è in modalità immersiva: niente barra di stato (48 px in alto) e niente barra di navigazione. Se una barra compare per un errore del sistema, l'app rientra in immersiva entro 500 ms.

## Se il backend è spento

- Home: orologio e meteo mostrano gli ultimi dati al 40 %, riga "Cervello non raggiungibile" in alto a destra, puntino luci grigio, comandi disattivati.
- Griglia widget: widgets al 40 %, nessun comando attivo.
- Riconnessione ogni 5 s per 1 minuto, poi ogni 30 s. Nessun popup, nessuna schermata di errore.
