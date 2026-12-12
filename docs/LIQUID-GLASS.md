# Liquid Glass — Design system per Home Dashboard Flutter

> Obiettivo: trasformare la dashboard domestica esistente in un'interfaccia premium ispirata al linguaggio visivo **Liquid Glass di Apple**: superfici traslucide, profondità, riflessi, bordi luminosi e contenuti che sembrano vivere sotto il vetro.
>
> Questo documento è una specifica di design e implementazione. Non sostituire la logica, le integrazioni o le funzionalità già esistenti: intervenire prima di tutto sulla presentazione.

---

## 1. Direzione artistica

La dashboard deve sembrare un pannello di controllo moderno, elegante e coerente, non una raccolta di card con `blur` applicato.

### Principi visivi

- **Vetro stratificato:** pannelli semi-trasparenti che lasciano percepire lo sfondo.
- **Profondità reale:** livelli visivi distinti tra sfondo, contenuto, superfici flottanti e controlli.
- **Riflessi controllati:** sottili highlight sui bordi superiori e laterali; niente contorni bianchi spessi.
- **Luce ambientale:** bagliori morbidi e sfumati dietro gli elementi principali.
- **Movimento organico:** animazioni brevi e fluide, con transizioni morbide e feedback delicati.
- **Gerarchia:** i dati e i controlli restano sempre più leggibili degli effetti decorativi.

### Cosa evitare

- Card tutte uguali, opache e con ombre pesanti.
- Blur eccessivo che rende il testo poco leggibile.
- Gradienti arcobaleno, neon intensi o colori casuali.
- Bordi bianchi spessi e glow molto marcati.
- Ogni elemento racchiuso in una card: lasciare anche spazio e contenuti liberi.
- Animazioni continue che consumano batteria o rendono lenta la UI.
- Copiare letteralmente icone, loghi o asset proprietari Apple. Ispirarsi al linguaggio visivo, mantenendo identità originale.

---

## 2. Palette e materiali

Usare una palette scura e raffinata come base, con accenti adattabili ai dati e alle stanze.

### Palette di riferimento

| Token | Valore indicativo | Uso |
|---|---:|---|
| `backgroundDeep` | `#080D16` | Sfondo principale |
| `backgroundBlue` | `#101B2B` | Secondo livello dello sfondo |
| `glassSurface` | `#FFFFFF` al 9–13% | Superficie vetro standard |
| `glassSurfaceStrong` | `#FFFFFF` al 15–19% | Pannelli in primo piano |
| `glassBorder` | `#FFFFFF` al 18–26% | Bordo sottile |
| `glassHighlight` | `#FFFFFF` al 30–42% | Riflesso localizzato |
| `textPrimary` | `#F5F7FC` | Testo principale |
| `textSecondary` | `#AEB9CA` | Testo secondario |
| `accentBlue` | `#8AB8FF` | Accento principale |
| `accentMint` | `#8BE2C3` | Stato positivo / energia |
| `accentAmber` | `#F3C77B` | Attenzione / temperatura |
| `accentRed` | `#FF8585` | Stato critico |

I valori di opacità sono indicativi: adattarli al contrasto effettivo dello sfondo. Non usare tutti gli accenti contemporaneamente.

### Materiali

Definire almeno tre materiali riutilizzabili:

1. **Glass / subtle** — pannelli secondari, piccoli indicatori e controlli.
2. **Glass / standard** — card di stanze, dispositivi e riepiloghi.
3. **Glass / prominent** — pannello principale, widget in evidenza e menu flottanti.

Ogni materiale dovrebbe combinare:
- colore di riempimento traslucido;
- `BackdropFilter` con blur moderato, quando supportato;
- bordo sottile con opacità;
- highlight superiore molto leggero;
- ombra morbida e contenuta;
- angoli arrotondati coerenti.

Non applicare più livelli di blur uno sopra l'altro senza motivo.

---

## 3. Layout della Home

La schermata principale deve comunicare immediatamente lo stato della casa.

### Struttura suggerita

1. **Header**
   - Saluto o nome della casa.
   - Data e ora, se già disponibili.
   - Indicatore sintetico dello stato generale.
   - Eventuale avatar o pulsante impostazioni, discreto.

2. **Riepilogo principale**
   - Una superficie glass prominente.
   - Stato casa: ad esempio “Tutto a posto” o numero di dispositivi attivi.
   - 2–4 metriche realmente utili, senza sovraccaricare.

3. **Stanze**
   - Griglia adattiva di tile.
   - Ogni tile mostra nome, icona, stato sintetico e un controllo rapido se pertinente.
   - Le stanze attive possono avere un accento cromatico tenue, non un riempimento saturo.

4. **Preferiti / scene**
   - Controlli rapidi per le azioni più usate.
   - Pulsanti grandi e facili da toccare.
   - Feedback immediato al tap.

5. **Navigazione**
   - Barra flottante in vetro, se coerente con la struttura già esistente.
   - Etichette brevi e icone semplici.
   - Stato selezionato riconoscibile anche senza affidarsi solo al colore.

Non introdurre sezioni che l'app non supporta: riutilizzare i dati e le funzionalità esistenti.

---

## 4. Specifica delle componenti

### 4.1 Glass panel

Componente riutilizzabile per superfici principali e card.

Aspetto:
- sfondo traslucido;
- blur dietro il pannello;
- bordo di 1 px con trasparenza;
- highlight sottile nella parte alta;
- raggio ampio, indicativamente 20–28 px;
- ombra ampia ma a bassa opacità.

Il contenuto deve mantenere padding generoso e allineamenti precisi.

### 4.2 Room tile

Ogni stanza deve essere riconoscibile a colpo d'occhio.

Contenuto:
- icona della stanza;
- nome;
- stato breve (ad esempio numero di luci accese o temperatura, solo se disponibile);
- eventuale controllo rapido.

Interazione:
- tap sulla tile: apre la stanza;
- tap sul controllo rapido: esegue l'azione prevista, senza aprire la stanza;
- stato premuto: lieve riduzione di scala o variazione del riflesso;
- transizione di stato: colore e contenuto cambiano con animazione breve.

### 4.3 Device control

- Usare controlli grandi e leggibili.
- Gli switch devono avere stati on/off inequivocabili.
- Slider e controlli numerici devono mostrare il valore.
- Non simulare uno stato “attivo” se il backend non lo conferma.
- Mostrare uno stato di caricamento o errore quando il comando non è ancora confermato.

### 4.4 Floating navigation

- Superficie vetro distinta dallo sfondo.
- Altezza contenuta e hit-area comoda.
- Indicatore selezionato discreto, con pill o highlight.
- Evitare animazioni elastiche eccessive.

---

## 5. Movimento e “live effects”

Gli effetti devono dare la sensazione di un materiale vivo, non distrarre.

### Micro-interazioni consigliate

| Evento | Effetto |
|---|---|
| Tap su una tile | Scala a circa `0.98` e ritorno |
| Apertura pannello | Fade + spostamento verticale di pochi pixel |
| Cambio stato dispositivo | Transizione colore e icona in 180–260 ms |
| Selezione tab | Movimento morbido dell'indicatore |
| Aggiornamento dato | Dissolvenza breve del solo valore |
| Pressione prolungata | Highlight progressivo, se utile |

### Regole di animazione

- Durata tipica: 180–300 ms.
- Curve: `easeOutCubic`, `easeInOutCubic` o equivalenti.
- Evitare animazioni infinite.
- Non animare continuamente blur, gradienti o ombre.
- Rispettare le impostazioni di sistema per la riduzione del movimento, se disponibili.

### Effetto luce dinamica

Se si desidera un riflesso che reagisce al tocco:
- limitare l'effetto alla superficie selezionata;
- usare un gradiente radiale molto tenue;
- animare solo posizione/opacità, non ricostruire tutta la schermata;
- disattivare l'effetto sui dispositivi meno performanti.

---

## 6. Implementazione Flutter

### Componenti e API da valutare

- `ClipRRect` per ritagliare il contenuto.
- `BackdropFilter` + `ImageFilter.blur` per il blur dello sfondo.
- `DecoratedBox` / `BoxDecoration` per fill, gradienti, bordi e ombre.
- `ShaderMask` o `CustomPainter` solo se serve un highlight più sofisticato.
- `AnimatedContainer`, `AnimatedOpacity` e `TweenAnimationBuilder` per transizioni semplici.
- `GestureDetector` o `InkWell` per interazioni, mantenendo feedback accessibili.
- `SafeArea`, `LayoutBuilder` e `MediaQuery` per adattarsi alle dimensioni del tablet.

### Esempio di superficie glass di partenza

Questo è uno scheletro da adattare al progetto, non un componente definitivo:

```dart
import 'dart:ui';
import 'package:flutter/material.dart';

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.blur = 14,
    this.opacity = 0.11,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final double blur;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(opacity),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: Colors.white.withOpacity(0.20),
              width: 1,
            ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.13),
                  Colors.white.withOpacity(0.035),
                ],
              ),
            ),
          ),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
```

Nota: verificare la versione Flutter del progetto e gli eventuali warning sulle API di opacità. Se necessario, usare l'API equivalente supportata dalla versione installata.

### Regole di performance per un tablet datato

Questa parte è fondamentale: il Liquid Glass non deve trasformare la dashboard in una UI lenta.

1. Non usare blur elevato su ogni singola tile.
2. Limitare `BackdropFilter` alle superfici principali.
3. Preferire blur moderato (indicativamente 8–16) e verificare sul dispositivo reale.
4. Evitare grandi aree sovrapposte con blur multipli.
5. Usare `RepaintBoundary` dove un widget animato o complesso lo giustifica, dopo aver misurato.
6. Evitare `setState` sull'intera Home per aggiornare un singolo valore.
7. Separare i widget e aggiornare solo la parte interessata.
8. Usare immagini di sfondo statiche o gradienti leggeri, non video o shader costosi.
9. Prevedere una modalità **Performance** che riduce blur, riflessi e animazioni.
10. Testare in modalità profile/release sul tablet, non soltanto in debug.

Se il dispositivo fatica, mantenere trasparenze, bordi e gradienti e ridurre prima il blur: l'identità Liquid Glass può restare convincente anche senza un effetto pesante.

---

## 7. Accessibilità e leggibilità

- Testo principale sempre ad alto contrasto.
- Non posizionare testo piccolo sopra zone molto luminose o dettagliate.
- Dimensioni touch generose, idealmente almeno 48 × 48 logical pixels.
- Non comunicare gli stati esclusivamente tramite colore.
- Supportare testo più grande senza overflow.
- Verificare orientamento landscape e portrait, se entrambi sono previsti.
- Considerare una modalità con meno trasparenza per migliorare la leggibilità.

---

## 8. Responsive design per tablet

La dashboard deve sfruttare lo spazio senza allargare eccessivamente ogni elemento.

- Usare `LayoutBuilder` per scegliere il numero di colonne.
- In landscape, preferire una griglia più ampia e un riepilogo principale più prominente.
- In portrait, impilare le sezioni e ridurre le colonne.
- Definire una larghezza massima per i contenuti quando il display è molto ampio.
- Mantenere spaziature coerenti, ad esempio multipli di 4 o 8.
- Evitare layout basati su dimensioni fisse che causano overflow.

---

## 9. Piano di lavoro per l'agente di coding

Prima di modificare il progetto:

1. Analizza la struttura Flutter, la versione del framework e la schermata Home attuale.
2. Individua i widget esistenti, i modelli dati, lo state management e le chiamate al backend.
3. Mantieni intatte le funzionalità, le rotte e le integrazioni.
4. Identifica quali elementi possono essere trasformati in componenti riutilizzabili.
5. Controlla le prestazioni del tablet target e scegli un livello di blur realistico.

Implementazione:

1. Definisci i token di colore, raggi, spaziature, tipografia e materiali.
2. Crea un `GlassPanel` riutilizzabile.
3. Ridisegna prima header e riepilogo principale.
4. Ridisegna una singola Room tile e verifica il risultato.
5. Applica il sistema alle altre stanze e ai controlli.
6. Aggiungi micro-interazioni essenziali.
7. Implementa un fallback Performance.
8. Verifica portrait/landscape, leggibilità e stati di caricamento/errore.

### Vincoli obbligatori

- Non riscrivere l'app da zero.
- Non rimuovere funzionalità esistenti.
- Non cambiare API, database, schema o autenticazione per un semplice redesign.
- Non inserire dati fittizi nell'interfaccia finale.
- Non aggiungere dipendenze senza prima verificare se sono davvero necessarie.
- Non applicare blur ovunque.
- Non dichiarare completato il lavoro senza aver eseguito almeno analisi statica e test/build disponibili.
- Se una scelta rischia di compromettere la compatibilità con il tablet, preferire la soluzione più leggera.

---

## 10. Criteri di accettazione

Il redesign è riuscito quando:

- [ ] L'interfaccia comunica chiaramente un'estetica Liquid Glass.
- [ ] Il vetro lascia intravedere lo sfondo senza compromettere la leggibilità.
- [ ] I pannelli hanno profondità, highlight e bordi sottili coerenti.
- [ ] Le stanze e i dispositivi sono immediatamente riconoscibili.
- [ ] Le interazioni hanno feedback fluidi ma non eccessivi.
- [ ] Tutte le funzionalità preesistenti continuano a funzionare.
- [ ] Non ci sono overflow in portrait o landscape supportati.
- [ ] Il tablet target mantiene una risposta fluida nell'uso normale.
- [ ] Gli effetti si degradano elegantemente in modalità Performance.

## 11. Istruzione finale per l'agente

**Non limitarti ad aggiungere `BackdropFilter` alle card esistenti.** Ripensa la composizione visiva come un sistema di superfici stratificate: sfondo ambientale, pannelli traslucidi, contenuti nitidi, riflessi sottili e controlli flottanti. Il risultato deve sembrare progettato come un'unica interfaccia coerente, non una dashboard normale a cui è stato applicato un effetto vetro.

Prima di fare modifiche estese, mostra una breve analisi della UI attuale e indica quali file intendi toccare. Poi implementa il redesign in modo incrementale, verificando il risultato sul tablet reale.
