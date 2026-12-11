# Struttura

Lo **schermo** mostra tre schermate: **Home → Luci → Musica → Home**. Lo scorrimento è orizzontale, con il dito, e circolare.

Misure su tela **1280 × 800**, in dp. Il tablet non ha impostazioni e non ha menu: riceve lo stato e disegna. Le uniche azioni sono comandi sulle luci.

## Struttura comune

| Zona | Posizione | Contenuto |
| --- | --- | --- |
| Sfondo | tutto lo schermo, strato 0 | PNG sfocato dal backend, parallasse 0.3× durante lo scorrimento |
| Intestazione | x 64, y 40 | nome schermata a 28, 40 %, tranne in Home dove è la data |
| Corpo | fra 88 e 720 | contenuto sulla griglia |
| Indicatore | centro in basso, y 744 | tre puntini: attivo = pillola 32 × 8, inattivo = cerchio 8, distanza 16 |
| Riga di stato | a destra, x 1000–1216, y 40 | solo se il backend non risponde: pallino + "Cervello non raggiungibile", 22 |

Regole comuni:

- ogni pagina occupa tutto lo schermo, senza margini fra le pagine;
- lo scorrimento parte dopo **24 px** orizzontali o **300 px/s**;
- un trascinamento verticale non cambia pagina;
- le barre di luminosità **non** si trascinano in orizzontale: si tocca il punto scelto;
- nessun pulsante "indietro": si torna alla Home scorrendo;
- dopo **120 s** senza tocchi lo schermo scende al 20 % di luminosità; il primo tocco lo riporta al 100 % e non esegue altro;
- se il backend non manda dati, restano gli ultimi ricevuti al 40 % con l'ora del ricevimento.

## 1. Home

| Elemento | Posizione | Cosa fa al tocco |
| --- | --- | --- |
| Ora `HH:mm` | x 64, dall'alto y 180, corpo 176 | niente |
| Data ("giovedì 11 dicembre") | x 64, y 380, corpo 28, 64 % | niente |
| Luogo ("Milano") | x 64, y 420, corpo 22, 40 % | niente |
| Pannello meteo | x 716–1216, y 64–484 (500 × 420), raggio 40 | chiede al backend un aggiornamento immediato |
| Icona meteo | x 756, y 104, 96 × 96 | — |
| Temperatura | x 756, y 220, corpo 120 | — |
| Condizione ("Parzialmente nuvoloso") | x 756, y 356, corpo 28 | — |
| Min / max e vento | x 756, y 424, corpo 22, 40 % | — |
| Riga stato luci | x 64–1216, y 596–692 (1152 × 96), raggio 32 | va alla schermata Luci |
| Puntino luci | x 104, 16 × 16, ambra se accese | — |
| Testo stato luci | x 136, corpo 28: "3 luci accese · 40 %" o "Luci spente" | — |
| Freccia a destra | x 1168, 24 × 24, 40 % | — |

Meteo vecchio: dati al 40 % e ora dell'ultimo aggiornamento al posto del vento. Nessun dato: "—" e "Meteo non disponibile".

## 2. Luci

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

## 3. Musica

| Elemento | Posizione | Cosa fa al tocco |
| --- | --- | --- |
| Pannello | x 360–920, y 200–640 (560 × 440), raggio 56 | niente |
| Icona nota | centro x 640, y 340, 96, 32 % | — |
| "Musica non ancora configurata" | centro x 640, y 420, corpo 40, 64 % | — |
| "Si imposta dall'app del telefono" | centro x 640, y 480, corpo 28, 40 % | — |

## Gesti

| Gesto | Effetto |
| --- | --- |
| Trascinamento orizzontale | cambia pagina; dopo Musica torna la Home |
| Tocco breve | esegue l'azione; il controllo scende a 0.96 per 120 ms |
| Doppio tocco | nessun effetto |
| Pressione lunga | nessun effetto |
| Trascinamento verticale | niente |

## Barre di sistema

Il tablet è in modalità immersiva: niente barra di stato (48 px in alto) e niente barra di navigazione. Se una barra compare per un errore del sistema, l'app rientra in immersiva entro 500 ms.
