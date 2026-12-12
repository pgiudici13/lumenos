# Visione

## Cos'è LumenOS

LumenOS è la dashboard da camera. Lo schermo è un vecchio tablet ASUS da 8 pollici (1280 × 800), appoggiato sul comodino o appeso al muro, sempre alimentato e sempre acceso, a tutto schermo. Dietro lo schermo ci sono tre lucine che illuminano il muro.

Il sistema è fatto di tre programmi separati, in tre cartelle:

| Pezzo | Dove gira | Cosa fa |
| --- | --- | --- |
| **Backend** | macchina virtuale Linux su un mini PC, senza monitor | tiene lo stato vero: ora, meteo, luci, musica; parla con Hue e con Open-Meteo; salva la configurazione; serve i dati agli altri due; sfoca lo sfondo una volta sola |
| **Schermo** | tablet ASUS P00C, fisso nella stanza, alimentato sempre | disegna solo l'interfaccia; non calcola niente; riceve i dati dal backend; mostra la Home con l'orologio al centro e le pagine widget con la griglia |
| **Telefono** | Samsung Galaxy S26, portatile | guarda lo stato in tempo reale; comanda le luci; compone la griglia di widget; cambia sfondo (foto, video, gradiente); modifica luminosità (fissa o automatica); legge e scrive le impostazioni dal backend |

Nessuno dei tre ha un browser, una finestra o un desktop. Il tablet mostra LumenOS e basta.

## A chi serve

Serve a una persona sola, quella che dorme nella stanza.

- Di notte, con una mano, vuole spegnere le luci toccando il tablet.
- Al mattino vuole sapere che ora è e che tempo fa.
- Dal telefono, anche da un'altra stanza, vuole cambiare sfondo o luminosità senza alzarsi.
- Dal telefono vuole mettere i widget nella griglia del tablet e personalizzare l'orologio della Home.

Non c'è login utente, non ci sono profili. C'è un solo padrone della stanza, e ha il telefono in tasca.

## Il contesto fisico

- Una stanza sola. Un letto, un comodino, una scrivania.
- Tre lucine dietro lo schermo: una a sinistra, una al centro, una a destra. La luce arriva sul muro, non negli occhi.
- Il tablet sta a un braccio di distanza. Si guarda di sfuggita. Non si spegne mai e resta alla luminosità scelta.
- Il mini PC sta acceso in un angolo, senza monitor e senza tastiera. La macchina virtuale del backend parte da sola e non si tocca.
- Di notte la stanza è buia: lo schermo è la luce più forte, quindi la luminosità automatica deve abbassarlo da sola.

## Cosa deve trasmettere

1. **Calma.** Poche informazioni, nessuna fretta, niente che lampeggia.
2. **Precisione.** Tutto su una griglia. Un elemento che si muove, si muove per una ragione.
3. **Materia.** Il vetro deve sembrare vetro: trasparenze, bordi appena luminosi, sfondo sfocato che cambia.
4. **Silenzio.** Nessun suono, nessuna notifica.
5. **Un solo oggetto.** Chi guarda il tablet non deve capire che c'è una rete dietro: deve sembrare un piccolo sistema operativo, finito e curato, non una pagina web.

## La prova del successo

- Accendere le tre lucine dal tablet richiede un tocco e meno di un secondo.
- Di notte il tablet non dà fastidio.
- Il telefono trova il backend da solo e mostra lo stato giusto.
- Il telefono compone la griglia 12-slot e i widget appaiono sul tablet senza riavvio.
- Cambiare sfondo (foto, video, gradiente) dal telefono aggiorna il tablet in meno di 5 secondi.
- Personalizzare l'orologio della Home (dimensione, peso, colore) dal telefono lo cambia sul tablet.
- Se si toglie la corrente al mini PC, il tablet lo dice con calma, senza schermate di errore.
- Dopo una settimana l'utente non pensa "questa è un'app": pensa "questa è la luce della stanza".

## Cosa LumenOS non è

- Non è un browser e non mostra pagine web.
- Non è un centro media: niente video, niente streaming (salvo lo sfondo animato in background, invisibile all'utente).
- Non è un assistente vocale e non è multiutente.
- Non è una vetrina di funzioni: ogni schermata serve ogni giorno.

## Il confine fra i tre pezzi

- Il **backend** non ha interfaccia: solo dati, regole, sfocatura dello sfondo, configurazione.
- Lo **schermo** non ha impostazioni: mostra e basta. Non si configura dal tablet, mai. Riceve la griglia, i widget, l'orologio personalizzato e lo sfondo dal backend.
- Il **telefono** non ha la grafica del tablet: ha liste, cursori semplici, griglia di configurazione widget, anteprima sfondo. Scrivo le impostazioni nel backend, sempre.
- Ogni modifica all'aspetto passa dal backend e parte **solo dal telefono**.

## Pagine del tablet

Il tablet mostra due tipi di pagina:

- **Home**: solo l'orologio al centro (lock screen), con il meteo in basso a destra, sempre visibile. Pagine successive: griglia 12-slot di widget.
- **Griglia widget**: 12 slot (4 colonne × 3 righe). Ogni slot ospita un widget. Un widget può occupare 1, 2×1, 1×2 o 2×2 slot. Il telefono compone quali widget e dove.

Le pagine si scorrono orizzontalmente con il dito, in senso circolare.
