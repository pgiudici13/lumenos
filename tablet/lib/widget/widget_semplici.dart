import 'package:flutter/material.dart';

import '../formati.dart';
import '../stato/stato.dart';
import '../tema/misure.dart';

/// Widget "data": giorno, numero e mese.
class WidgetData extends StatelessWidget {
  const WidgetData({super.key});

  @override
  Widget build(BuildContext context) {
    final adesso = DateTime.now();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _giorno(adesso.weekday),
          style: Testi.didascalia(Colori.testo40),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          '${adesso.day}',
          style: Testi.numero(72, colore: Colori.testo92),
        ),
        Text(
          _mese(adesso.month),
          style: Testi.etichetta(Colori.testo64),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  static String _giorno(int g) {
    const giorni = [
      'lunedì',
      'martedì',
      'mercoledì',
      'giovedì',
      'venerdì',
      'sabato',
      'domenica',
    ];
    return giorni[g - 1];
  }

  static String _mese(int m) {
    const mesi = [
      'gennaio',
      'febbraio',
      'marzo',
      'aprile',
      'maggio',
      'giugno',
      'luglio',
      'agosto',
      'settembre',
      'ottobre',
      'novembre',
      'dicembre',
    ];
    return mesi[m - 1];
  }
}

/// Widget "temperatura": solo il valore grande, con il luogo sotto.
class WidgetTemperatura extends StatelessWidget {
  const WidgetTemperatura({super.key, required this.meteo, required this.luogo});

  final Meteo meteo;
  final String luogo;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, vincoli) {
        final grande = vincoli.maxHeight > 260;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              gradi(meteo.temperatura),
              style: Testi.numero(grande ? 96 : 64, colore: Colori.testo92),
              maxLines: 1,
            ),
            const SizedBox(height: 4),
            Text(
              luogo,
              style: Testi.didascalia(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        );
      },
    );
  }
}

/// Widget "titolo": testo libero, configurato dal telefono.
class WidgetTitolo extends StatelessWidget {
  const WidgetTitolo({super.key, required this.testo});

  final String testo;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        testo,
        style: Testi.titolo(Colori.testo92),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Widget "vuoto": serve solo a lasciare spazio nella griglia.
class WidgetVuoto extends StatelessWidget {
  const WidgetVuoto({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand();
  }
}
