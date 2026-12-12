import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'font_corrente.dart';

/// Misure della tela, dalla tabella di `docs/DESIGN.md`.
/// Il tablet misura 1280 × 800 a 160 dpi: 1 dp = 1 px, nessuna conversione.
class Misure {
  const Misure._();

  static const double telaL = 1280;
  static const double telaA = 800;

  static const double margine = 64;
  static const double intestazioneY = 40;
  static const double corpoInizio = 88;
  static const double corpoFine = 720;
  static const double indicatoreY = 728;
  static const double indicatoreAltezza = 8;

  static const double colonna = 74;
  static const double canalino = 24;
  static const int colonne = 12;

  static const int slotColonne = 4;
  static const int slotRighe = 3;

  /// Uno slot vale 3 colonne: 3 × 74 + 2 × 24 = 270.
  static const double slotL = Misure.colonna * 3 + Misure.canalino * 2;

  /// Corpo 88–720 = 632, meno 2 canalini, diviso 3 righe = 194,6 → 194.
  /// (632 − 2 × 24) / 3 = 194,67: le tre righe riempiono il corpo esatto, senza
  /// pixel avanzati. I widget sono sempre interi di 1, 2 o 3 tile.
  static const double slotA = (corpoFine - corpoInizio - canalino * 2) / 3;

  static const double passoX = slotL + canalino;
  static const double passoY = slotA + canalino;

  static const double contenutoL = telaL - margine * 2;
  static const double contenutoA = corpoFine - corpoInizio;

  static const double tocco = 88;
  static const double toccoFrequente = 120;
  static const double rigaAltezza = 96;
  static const double distanzaMinima = 24;

  /// Durate del movimento: molla smorzata della guida `liquid-glass`
  /// (rigidità 120, smorzamento 20) → 480 ms per la comparsa, 300 per le
  /// pagine, 600 per lo sfondo.
  static const Duration pressione = Duration(milliseconds: 120);
  static const Duration stato = Duration(milliseconds: 220);
  static const Duration comparsa = Duration(milliseconds: 240);
  static const Duration pagina = Duration(milliseconds: 300);
  static const Duration sfondo = Duration(milliseconds: 600);
  static const Duration attenuazione = Duration(milliseconds: 600);

  /// Distanza fra la comparsa di un pannello e il successivo, come da
  /// `DESIGN.md`: 100 ms.
  static const Duration cascata = Duration(milliseconds: 100);

  /// Spostamento della comparsa: pochi pixel dal basso.
  static const double comparsaY = 12;

  /// Quanto sta ferma una scheda prima che il vetro si sfoci. Il filtro non
  /// deve mai accendersi durante un movimento: prima si assesta, poi si sfoca.
  static const Duration pausaVetro = Duration(milliseconds: 260);
}

/// Raggi, dalla guida `liquid-glass`: pannelli fra 20 e 28, controlli più
/// piccoli, figli sempre 4 in meno del genitore.
class Raggi {
  const Raggi._();

  static const double chip = 14;
  static const double riga = 20;
  static const double pannello = 24;
  static const double blocco = 28;
}

/// Curve, da `DESIGN.md`.
class CurveMovimento {
  const CurveMovimento._();

  static const Curve uscita = Curves.easeOutCubic;

  /// La guida chiede curve brevi e prevedibili: niente rimbalzi.
  static const Curve comparsa = Curves.easeOutCubic;
  static const Curve dissolvenza = Curves.easeInOut;
}

/// Colori, da `DESIGN.md`. L'alfa è dentro il valore: nessuna conversione a
/// ogni frame.
class Colori {
  const Colori._();

  static const Color base = Color(0xFF080D16);

  static const Color testo = Color(0xFFF5F7FC);
  static const Color testo92 = Color(0xEBF5F7FC);
  static const Color testo64 = Color(0xA3AEB9CA);
  static const Color testo40 = Color(0x80AEB9CA);
  static const Color testo32 = Color(0x52AEB9CA);

  static const Color separatore = Color(0x1AFFFFFF);

  /// Accenti della guida: ambra per la luce accesa, menta per lo stato buono,
  /// rosso per l'errore, blu per i dati.
  static const Color accesa = Color(0xFFF3C77B);
  static const Color accesaFondo = Color(0x24F3C77B);
  static const Color accesaBordo = Color(0x3DF3C77B);
  static const Color spenta = Color(0x52AEB9CA);

  static const Color menta = Color(0xFF8BE2C3);
  static const Color blu = Color(0xFF8AB8FF);
  static const Color rosso = Color(0xFFFF8585);

  static const Color nonRaggiungibile = Color(0xCCFF8585);

  // Vetro della guida: fondo scuro per la leggibilità più un velo bianco
  // traslucido (9–13 %) che dà il materiale. Niente arcobaleni.
  static const Color vetroAlto = Color(0x59101828);
  static const Color vetroBasso = Color(0x400A0F1A);
  static const Color vetroPiccoloAlto = Color(0x7A1A2436);
  static const Color vetroPiccoloBasso = Color(0x5C0E1420);

  // Senza sfocatura serve più corpo: la tendina resta traslucida, ma quello
  // che sta dietro non si legge più.
  static const Color vetroOpacoAlto = Color(0xF5101828);
  static const Color vetroOpacoBasso = Color(0xE6080D16);

  static const Color vetroGrande = Color(0x0FFFFFFF);
  static const Color vetroPiccolo = Color(0x17FFFFFF);

  /// Velo bianco sopra la tinta: 10 % in alto a sinistra, 3 % in basso.
  static const Color veloAlto = Color(0x1AFFFFFF);
  static const Color veloBasso = Color(0x08FFFFFF);

  /// Velo in più mentre lo schermo si muove: dà corpo al pannello quando la
  /// sfocatura è spenta, così non sembra trasparente.
  static const Color vetroVeloAlto = Color(0x66101828);
  static const Color vetroVeloBasso = Color(0x4D0A0F1A);

  /// Bordo: chiaro in alto a sinistra, tenue in basso a destra.
  static const Color bordo = Color(0x3DFFFFFF);
  static const Color bordoAlto = Color(0x5CFFFFFF);
  static const Color bordoBasso = Color(0x24FFFFFF);

  static const Color luceAlto = Color(0x40FFFFFF);
  static const Color riflesso = Color(0x26FFFFFF);
  static const Color lustroBasso = Color(0x1A000000);

  /// Tinte dello sfondo personale, dai quattro accenti della guida.
  static const Map<String, Color> tinte = {
    'nessuna': Color(0x00000000),
    'ambra': Color(0x99F3C77B),
    'menta': Color(0x998BE2C3),
    'blu': Color(0x998AB8FF),
    'viola': Color(0x99B49AF0),
  };

  static Color tinta(String nome) => tinte[nome] ?? tinte['nessuna']!;

  static const Color ombra = Color(0x38000000);
  static const Color ombraVicina = Color(0x1F000000);

  /// Colori delle lampadine, come li manda il bridge: sono quelle multicolor.
  static const Map<String, Color> coloriLuci = {
    'caldo': Color(0xFFF3C77B),
    'bianco': Color(0xFFF5F7FC),
    'arancio': Color(0xFFFF9E64),
    'blu': Color(0xFF8AB8FF),
    'rosa': Color(0xFFF3A6D8),
    'verde': Color(0xFF8BE2C3),
  };

  static Color coloreLuce(String nome) =>
      coloriLuci[nome] ?? coloriLuci['caldo']!;
  static const Color veloSfondo = Color(0x59080B10);

  /// Velatura per la leggerezza del testo in alto: 0 % in basso, 35 % in alto.
  static const List<Color> gradienteIntestazione = [
    Color(0x59080B10),
    Color(0x00080B10),
  ];
}

/// Testi, da `DESIGN.md`. Inter, pesi 200 e 300; il 400 solo per i numeri.
class Testi {
  const Testi._();

  static String get famiglia => FontCorrente.famiglia;

  /// L'orologio può avere un carattere suo: `proprio` vuoto vuol dire quello
  /// scelto per lo schermo.
  static TextStyle ora(
    double dimensione,
    FontWeight peso,
    Color colore, {
    String proprio = '',
  }) {
    final nome = proprio.isEmpty ? famiglia : proprio;
    return TextStyle(
      fontFamily: nome,
      fontSize: dimensione,
      fontWeight: peso,
      color: colore,
      height: 1,
      // I caratteri variabili prendono il peso dalle variazioni: senza questa
      // riga chiedere il 200 su un carattere variabile non cambia niente.
      fontVariations: FontCorrente.eVariabile(nome)
          ? [ui.FontVariation('wght', peso.value.toDouble())]
          : null,
      letterSpacing: nome == 'Bebas Neue' ? dimensione * 0.01 : dimensione * -0.03,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle grande([Color colore = Colori.testo92]) => TextStyle(
        fontFamily: famiglia,
        fontSize: 120,
        fontWeight: FontWeight.w200,
        color: colore,
        height: 1,
        letterSpacing: 120 * -0.02,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle titolo([Color colore = Colori.testo92]) => TextStyle(
        fontFamily: famiglia,
        fontSize: 48,
        fontWeight: FontWeight.w300,
        color: colore,
        height: 1.15,
        letterSpacing: 48 * -0.01,
      );

  static TextStyle valore([Color colore = Colori.testo92]) => TextStyle(
        fontFamily: famiglia,
        fontSize: 40,
        fontWeight: FontWeight.w300,
        color: colore,
        height: 1.2,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle etichetta([Color colore = Colori.testo64]) => TextStyle(
        fontFamily: famiglia,
        fontSize: 28,
        fontWeight: FontWeight.w300,
        color: colore,
        height: 1.3,
        letterSpacing: 28 * 0.02,
      );

  static TextStyle didascalia([Color colore = Colori.testo40]) => TextStyle(
        fontFamily: famiglia,
        fontSize: 22,
        fontWeight: FontWeight.w300,
        color: colore,
        height: 1.3,
        letterSpacing: 22 * 0.04,
      );

  /// Numero grande (temperatura, percentuale) con cifre tabellari.
  static TextStyle numero(
    double dimensione, {
    Color colore = Colori.testo92,
    FontWeight peso = FontWeight.w200,
  }) {
    return TextStyle(
      fontFamily: famiglia,
      fontSize: dimensione,
      fontWeight: peso,
      color: colore,
      height: 1,
      letterSpacing: dimensione * -0.02,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
