import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lumenos_schermo/collegamento/cliente_backend.dart';
import 'package:lumenos_schermo/dati_finti.dart';
import 'package:lumenos_schermo/main.dart';
import 'package:lumenos_schermo/salvataggio/copia_configurazione.dart';
import 'package:lumenos_schermo/schermate/cassetto.dart';
import 'package:lumenos_schermo/schermate/impostazioni_pagina.dart';
import 'package:lumenos_schermo/schermate/widget_espanso.dart';
import 'package:lumenos_schermo/stato/stato.dart';
import 'package:lumenos_schermo/vetro/pillola.dart';
import 'package:lumenos_schermo/vetro/vetro.dart';
import 'package:lumenos_schermo/widget/orologio_analogico.dart';

void main() {
  Future<void> avvia(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const LumenosSchermo());
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Chiude i timer brevi del vetro, così il test non resta appeso.
  Future<void> chiudiTimer(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 121));
    await tester.pump(const Duration(milliseconds: 400));
    // La pausa del vetro e il suo `fermo()` accodano un altro timer breve.
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('la Home mostra orologio, data e meteo', (tester) async {
    await avvia(tester);

    expect(find.text('Pavia'), findsOneWidget);
    expect(find.text('venerdì 11 dicembre'), findsOneWidget);
    expect(find.textContaining(':'), findsWidgets);

    await chiudiTimer(tester);
  });

  testWidgets('lo scorrimento porta dalla Home alla griglia', (tester) async {
    await avvia(tester);

    await tester.drag(find.byType(PageView), const Offset(-900, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Widget'), findsOneWidget);
    expect(find.text('Chopin'), findsWidgets);

    await chiudiTimer(tester);
  });

  testWidgets('lo scorrimento è in loop: dalla terza pagina si torna alla Home',
      (tester) async {
    await avvia(tester);

    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(PageView), const Offset(-900, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    // Tre passaggi: Home → Widget → Luci → Home.
    expect(find.text('Pavia'), findsWidgets);
    expect(find.text('Widget'), findsNothing);

    await chiudiTimer(tester);
  });

  testWidgets('la tendina dall\'alto mostra il centro di controllo',
      (tester) async {
    await avvia(tester);

    await tester.dragFrom(const Offset(640, 120), const Offset(0, 420));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Niente luci: qui ci sono luminosità e audio.
    expect(find.text('Luminosità'), findsOneWidget);
    expect(find.text('Volume'), findsOneWidget);
    expect(find.text('Backend'), findsWidgets);
    expect(find.byIcon(Icons.lightbulb), findsNothing);

    await chiudiTimer(tester);
  });

  /// Scorrimento verso l'alto: si apre la tendina delle app, poi da lì le
  /// impostazioni. Era il gesto che le apriva da solo, ora è un passaggio in
  /// più.
  Future<void> apriImpostazioni(WidgetTester tester) async {
    await tester.dragFrom(const Offset(640, 700), const Offset(0, -520));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Impostazioni'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    // La tendina si chiude e la pagina nuova entra al frame dopo.
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('lo scorrimento verso l\'alto apre la tendina delle app',
      (tester) async {
    await avvia(tester);

    await tester.dragFrom(const Offset(640, 700), const Offset(0, -520));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(CassettoApp), findsOneWidget);
    // Versione a schermo e cartella delle app di Android, separata.
    expect(find.text('alpha 0.6'), findsOneWidget);
    expect(find.text('Cartella · Altre app'), findsOneWidget);
    expect(find.text('Meteo'), findsOneWidget);

    // Dalla tendina si arriva alle impostazioni.
    await tester.tap(find.text('Impostazioni'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ImpostazioniPagina), findsOneWidget);

    await chiudiTimer(tester);
  });

  testWidgets('le impostazioni si aprono dalla tendina delle app',
      (tester) async {
    await avvia(tester);

    await apriImpostazioni(tester);

    // Una pagina, con la X in alto a sinistra.
    expect(find.text('Impostazioni'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.text('Sora'), findsOneWidget);

    await tester.tap(find.text('Sora'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Impostazioni'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ImpostazioniPagina), findsNothing);

    await chiudiTimer(tester);
  });

  testWidgets('le sezioni della pagina cambiano il contenuto', (tester) async {
    await avvia(tester);

    await apriImpostazioni(tester);

    await tester.tap(find.text('Home'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ingrandimento'), findsOneWidget);

    await tester.tap(find.text('Sistema'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('ASUS P00C'), findsWidgets);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await chiudiTimer(tester);
  });

  testWidgets('un tocco su un widget lo apre e la X lo chiude', (tester) async {
    await avvia(tester);

    await tester.drag(find.byType(PageView), const Offset(-900, 0));
    await tester.pump();
    // Lo scorrimento si assesta e i pannelli finiscono la comparsa: solo dopo
    // un tocco è un tocco.
    await tester.pump(const Duration(milliseconds: 1200));

    // Pannello della musica: slot 5, grande, in basso a sinistra.
    await tester.tapAt(const Offset(346, 513));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.text('Chopin'), findsWidgets);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byIcon(Icons.close), findsNothing);

    await chiudiTimer(tester);
  });

  testWidgets('la pressione lunga entra in modifica e "Fine" esce',
      (tester) async {
    await avvia(tester);

    await tester.drag(find.byType(PageView), const Offset(-900, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));

    // Punto vuoto ai margini della pagina.
    await tester.longPressAt(const Offset(24, 60));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('si scambiano di posto'), findsOneWidget);
    expect(find.byIcon(Icons.aspect_ratio), findsWidgets);

    await tester.tap(find.text('Fine'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('si scambiano di posto'), findsNothing);

    await chiudiTimer(tester);
  });

  testWidgets('la Home entra in modifica con un tocco su un punto vuoto',
      (tester) async {
    await avvia(tester);

    // Fuori dalla scatola del blocco: bordo sinistro.
    await tester.tapAt(const Offset(24, 400));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byIcon(Icons.open_in_full), findsOneWidget);
    expect(find.textContaining("Tocca l'orologio"), findsOneWidget);

    // In modifica lo scorrimento verso l'alto non apre la tendina.
    await tester.dragFrom(const Offset(640, 700), const Offset(0, -520));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CassettoApp), findsNothing);

    // Un altro tocco sul punto vuoto esce.
    await tester.tapAt(const Offset(24, 400));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.open_in_full), findsNothing);

    await chiudiTimer(tester);
  });

  testWidgets('la pressione lunga sulla Home non apre le impostazioni',
      (tester) async {
    await avvia(tester);

    await tester.longPressAt(const Offset(24, 400));
    await tester.pump(const Duration(milliseconds: 400));

    // Schermata di blocco: cornice e maniglia, nessuna pagina sotto.
    expect(find.byType(ImpostazioniPagina), findsNothing);
    expect(find.byIcon(Icons.open_in_full), findsOneWidget);

    await chiudiTimer(tester);
  });

  testWidgets("l'orologio apre la sua tendina mentre la Home è in modifica",
      (tester) async {
    await avvia(tester);

    await tester.tapAt(const Offset(24, 400));
    await tester.pump(const Duration(milliseconds: 300));

    // Tocco sull'orologio: la tendina, non una pagina.
    await tester.tapAt(const Offset(640, 300));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Formato'), findsOneWidget);
    expect(find.text('Carattere'), findsOneWidget);
    expect(find.byType(ImpostazioniPagina), findsNothing);

    await tester.tap(find.text('Fatto'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Formato'), findsNothing);
    // La Home è ancora in modifica: la tendina non ha chiuso niente.
    expect(find.byIcon(Icons.open_in_full), findsOneWidget);

    await chiudiTimer(tester);
  });

  test('trascinare un widget su un altro li scambia di posto', () {
    final voci = PresetGriglia.costruisci(PresetGriglia.classica);
    final titolo = voci.firstWhere((v) => v.widget == 'titolo');

    // La griglia classica è piena: "titolo" (slot 12) va sopra "data"
    // (slot 3) e i due si scambiano.
    final nuove = Stato.spostaVoci(voci, titolo, 3);

    expect(nuove, isNotNull);
    expect(nuove!.firstWhere((v) => v.widget == 'titolo').slot, 3);
    expect(nuove.firstWhere((v) => v.widget == 'data').slot, 12);
    expect(nuove.length, voci.length);
    // Un punto fuori griglia non sposta niente.
    expect(Stato.spostaVoci(voci, titolo, 11), isNull);
    expect(Stato.spostaVoci(voci, titolo, 12), isNull);
  });

  testWidgets('il meteo si apre con la sua scena e i dettagli', (tester) async {
    await avvia(tester);

    await tester.drag(find.byType(PageView), const Offset(-900, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));

    // Il meteo della disposizione classica: slot 4, 1×2 in alto a destra.
    await tester.tapAt(const Offset(1081, 295));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Percepita'), findsOneWidget);
    expect(find.text('Umidità'), findsOneWidget);
    // Il backend non c'è: il dettaglio lo dice invece di fingere.
    expect(find.textContaining('dati di prova'), findsOneWidget);

    await chiudiTimer(tester);
  });

  testWidgets('l\'orologio passa al formato analogico', (tester) async {
    await avvia(tester);

    await apriImpostazioni(tester);

    await tester.tap(find.text('Orologio'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Analogico'));
    await tester.pump(const Duration(milliseconds: 400));

    // Con la pagina aperta la Home non è nell'albero: si chiude e si guarda.
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(OrologioAnalogico), findsOneWidget);

    await chiudiTimer(tester);
  });

  testWidgets('trascinare un widget sopra un altro li scambia davvero',
      (tester) async {
    await avvia(tester);

    await tester.drag(find.byType(PageView), const Offset(-900, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));

    await tester.longPressAt(const Offset(24, 60));
    await tester.pump(const Duration(milliseconds: 300));

    // "Titolo" (slot 12) sopra "Data" (slot 3): si scambiano.
    await tester.dragFrom(const Offset(1081, 621), const Offset(-294, -436));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final voci = Stato().dati.griglia.voci;
    expect(voci.firstWhere((v) => v.widget == 'titolo').slot, 3);
    expect(voci.firstWhere((v) => v.widget == 'data').slot, 12);

    await chiudiTimer(tester);
  });

  testWidgets('il selettore dei caratteri scrive ogni nome nel suo carattere',
      (tester) async {
    await avvia(tester);

    await apriImpostazioni(tester);

    expect(
      find.byWidgetPredicate((w) => w is Pillola && w.famiglia == 'Sora'),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate((w) => w is Pillola && w.famiglia == 'Playfair'),
      findsOneWidget,
    );

    await chiudiTimer(tester);
  });

  testWidgets('"Ripristina tutto" rimette lo stato di partenza',
      (tester) async {
    await avvia(tester);

    await apriImpostazioni(tester);

    await tester.tap(find.text('Sora'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(Stato().dati.famiglia, 'Sora');

    await tester.scrollUntilVisible(
      find.text('Ripristina tutto'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Ripristina tutto'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(Stato().dati.famiglia, 'Inter');
    expect(Stato().dati.backendRaggiungibile, isFalse);

    await chiudiTimer(tester);
  });

  test('il cliente finto non finge il collegamento e mette i comandi in coda',
      () async {
    final client = ClienteFinto();

    expect(await client.collega(), isFalse);
    await client.comando('/luci/gruppo', {'acceso': true});

    expect(client.coda, hasLength(1));
    expect(client.coda.first.percorso, '/luci/gruppo');
    expect(client.coda.first.corpo['acceso'], isTrue);
  });

  testWidgets('la scheda del widget si apre partendo dalla sua tile',
      (tester) async {
    await avvia(tester);

    await tester.drag(find.byType(PageView), const Offset(-900, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 800));

    // Il widget Orario: prima tile della griglia classica.
    await tester.tapAt(const Offset(340, 150));
    await tester.pump(const Duration(milliseconds: 40));
    final piccolo = tester.getRect(find.byType(WidgetEspanso));

    await tester.pump(const Duration(milliseconds: 400));
    final grande = tester.getRect(find.byType(WidgetEspanso));

    // A metà strada la scheda è più piccola della sua misura e sta verso la
    // tile da cui è partita (a sinistra dello schermo).
    expect(piccolo.width, lessThan(grande.width));
    expect(piccolo.left, lessThan(grande.left));

    await chiudiTimer(tester);
  });

  testWidgets('il vetro della scheda si sfoca solo quando è fermo',
      (tester) async {
    await avvia(tester);

    await tester.drag(find.byType(PageView), const Offset(-900, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 800));

    await tester.tapAt(const Offset(340, 150));
    await tester.pump(const Duration(milliseconds: 40));

    Vetro vetroScheda() => tester.widget<Vetro>(
          find
              .descendant(
                of: find.byType(WidgetEspanso),
                matching: find.byType(Vetro),
              )
              .first,
        );

    // Mentre si apre la sfocatura è spenta.
    expect(vetroScheda().senzaSfocatura, isTrue);

    // Ferma da un attimo, la sfocatura entra: prima l'animazione finisce,
    // poi passa la pausa.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));
    expect(vetroScheda().senzaSfocatura, isFalse);

    await chiudiTimer(tester);
  });

  testWidgets('il centro di controllo non ha più il comando Simula',
      (tester) async {
    await avvia(tester);

    await tester.dragFrom(const Offset(640, 120), const Offset(0, 420));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Simula'), findsNothing);
    expect(find.text('Sfondo'), findsOneWidget);

    await chiudiTimer(tester);
  });

  testWidgets('le impostazioni hanno la sezione Sfondo con la foto dal telefono',
      (tester) async {
    await avvia(tester);

    await apriImpostazioni(tester);

    await tester.tap(find.text('Sfondo'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('La tua immagine'), findsOneWidget);
    expect(find.textContaining('dal telefono'), findsWidgets);
    expect(find.text('Tinta'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await chiudiTimer(tester);
  });

  testWidgets('lo schermo non si abbassa da solo con il tempo', (tester) async {
    await avvia(tester);

    // Due minuti senza tocchi: prima qui partiva il velo di attenuazione.
    await tester.pump(const Duration(seconds: 130));
    await tester.pump(const Duration(milliseconds: 400));

    // Il primo tocco non deve servire solo ad accendere: apre subito il widget.
    await tester.drag(find.byType(PageView), const Offset(-900, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tapAt(const Offset(340, 150));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(WidgetEspanso), findsOneWidget);

    await chiudiTimer(tester);
  });

  testWidgets('la luminosità non ha più l\'automatica', (tester) async {
    await avvia(tester);

    await apriImpostazioni(tester);

    // Nessuna pillola "Automatica": la luminosità si sceglie solo dal cursore.
    expect(find.text('Automatica'), findsNothing);
    expect(find.text('Fissa'), findsNothing);

    await chiudiTimer(tester);
  });

  testWidgets('la terza pagina sono le luci', (tester) async {
    await avvia(tester);

    await tester.drag(find.byType(PageView), const Offset(-900, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.drag(find.byType(PageView), const Offset(-900, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Il posizionamento delle pagine deve essere fermo prima di toccare.
    await tester.pump(const Duration(milliseconds: 800));

    // Tutte insieme: il gruppo, la sua barra e la tile delle singole luci.
    expect(find.text('Luci'), findsWidgets);
    expect(find.text('Luci della stanza'), findsOneWidget);
    expect(find.text('Ogni luce'), findsOneWidget);
    expect(find.text('Accese'), findsWidgets);

    // Il sotto-menu mostra le tre lampade, una per una.
    await tester.tap(find.text('Ogni luce'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Sinistra'), findsWidgets);
    expect(find.text('Centro'), findsWidgets);
    expect(find.text('Destra'), findsWidgets);

    await chiudiTimer(tester);
  });

  test('le scelte si riscrivono identiche dopo un salvataggio', () {
    final base = DatiFinti.statoIniziale();
    final scelte = base.copyWith(
      famiglia: 'Sora',
      disposizione: PresetGriglia.luci,
      aspetto: base.aspetto.copyWith(
        nomeSfondo: 'alba',
        tinta: 'menta',
        intensitaTinta: 25,
        vetroLeggero: true,
        riduciMovimento: true,
        luminosita: 45,
      ),
      orologio: base.orologio.copyWith(
        dimensione: 120,
        formato: FormatoOrologio.verticale,
        ore24: false,
      ),
      musica: base.musica.copyWith(volume: 25),
    );

    // Come passa dal disco: testo e ritorno.
    final testo = jsonEncode(CopiaConfigurazione.esporta(scelte));
    final letto = CopiaConfigurazione.importa(
      jsonDecode(testo) as Map<String, dynamic>,
      DatiFinti.statoIniziale(),
    );

    expect(letto.famiglia, 'Sora');
    expect(letto.disposizione, PresetGriglia.luci);
    expect(letto.aspetto.nomeSfondo, 'alba');
    expect(letto.aspetto.tinta, 'menta');
    expect(letto.aspetto.intensitaTinta, 25);
    expect(letto.aspetto.vetroLeggero, isTrue);
    expect(letto.aspetto.riduciMovimento, isTrue);
    expect(letto.aspetto.luminosita, 45);
    expect(letto.orologio.dimensione, 120);
    expect(letto.orologio.formato, FormatoOrologio.verticale);
    expect(letto.orologio.ore24, isFalse);
    expect(letto.musica.volume, 25);
  });

  testWidgets('trascinare verso il basso chiude la tendina delle app',
      (tester) async {
    await avvia(tester);

    await tester.dragFrom(const Offset(640, 700), const Offset(0, -520));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(CassettoApp), findsOneWidget);

    // Niente X: basta il dito verso il basso.
    await tester.dragFrom(const Offset(640, 260), const Offset(0, 260));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(CassettoApp), findsNothing);

    await chiudiTimer(tester);
  });

  testWidgets('il bridge si apre a tutto schermo dalla tendina delle app',
      (tester) async {
    await avvia(tester);

    await tester.dragFrom(const Offset(640, 700), const Offset(0, -520));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.text('Bridge Hue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Campi veri, non una scheda della misura di un widget.
    expect(find.text('Indirizzo del bridge'), findsOneWidget);
    expect(find.text('Nome utente del bridge'), findsOneWidget);

    await chiudiTimer(tester);
  });

  testWidgets('la videosorveglianza si apre a tutto schermo dalla tendina',
      (tester) async {
    await avvia(tester);

    await tester.dragFrom(const Offset(640, 700), const Offset(0, -520));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.text('Videosorveglianza'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Fotocamera frontale del tablet, tramite il backend'), findsOneWidget);
    expect(find.text('Accendi'), findsOneWidget);

    await chiudiTimer(tester);
  });

  test('una copia rovinata non butta via il resto', () {
    final base = DatiFinti.statoIniziale();
    final letto = CopiaConfigurazione.importa({
      'famiglia': 'Carattere che non esiste',
      'aspetto': {'luminosita': 'boh', 'nomeSfondo': 'luna'},
      'griglia': 'non è una lista',
    }, base);

    expect(letto.famiglia, base.famiglia);
    expect(letto.aspetto.luminosita, base.aspetto.luminosita);
    expect(letto.aspetto.nomeSfondo, base.aspetto.nomeSfondo);
    expect(letto.griglia.voci.length, base.griglia.voci.length);
  });
}
