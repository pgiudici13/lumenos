import 'dart:async';

import 'config.dart';
import 'stato.dart';

/// Ora e data italiane. Il fuso è `Europe/Rome`, calcolato dall'UTC: la
/// macchina resta in UTC e non serve nessun pacchetto in più.
///
/// Ora legale: dalle 01:00 UTC dell'ultima domenica di marzo alle 01:00 UTC
/// dell'ultima domenica di ottobre si aggiunge un'ora.
DateTime inOraRoma(DateTime istante) {
  final utc = istante.toUtc();
  final inizioEstate = _ultimaDomenica(utc.year, 3);
  final fineEstate = _ultimaDomenica(utc.year, 10);
  final estate = !utc.isBefore(inizioEstate) && utc.isBefore(fineEstate);
  return utc.add(Duration(hours: estate ? 2 : 1));
}

DateTime _ultimaDomenica(int anno, int mese) {
  var giorno = DateTime.utc(anno, mese + 1, 0);
  while (giorno.weekday != DateTime.sunday) {
    giorno = giorno.subtract(const Duration(days: 1));
  }
  return DateTime.utc(giorno.year, giorno.month, giorno.day, 1);
}

String oraLocale(DateTime locale) =>
    '${locale.hour.toString().padLeft(2, '0')}:'
    '${locale.minute.toString().padLeft(2, '0')}';

const List<String> _giorni = [
  'lunedì',
  'martedì',
  'mercoledì',
  'giovedì',
  'venerdì',
  'sabato',
  'domenica',
];

const List<String> _mesi = [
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

/// "venerdì 12 dicembre", con l'anno solo se richiesto.
String dataLunga(DateTime locale, {bool conAnno = false}) {
  final testo =
      '${_giorni[locale.weekday - 1]} ${locale.day} ${_mesi[locale.month - 1]}';
  return conAnno ? '$testo ${locale.year}' : testo;
}

/// Scrive ora e data nello stato allo scatto del minuto.
///
/// Un timer si riarma da solo sul minuto successivo: nessun `Timer.periodic`
/// che accumula ritardo, e nessun messaggio se l'ora non è cambiata.
class Orologio {
  Orologio(this._gestore, this._impostazioni);

  final GestoreStato _gestore;
  final Impostazioni _impostazioni;
  final List<Timer> _timer = [];

  void avvia() {
    _aggiorna();
    _pianifica();
  }

  void ferma() {
    for (final timer in _timer) {
      timer.cancel();
    }
    _timer.clear();
  }

  void _aggiorna() {
    final adesso = inOraRoma(DateTime.now());
    final nuovaOra = oraLocale(adesso);
    final conAnno = _impostazioni.valore.booleano('orologio', 'anno', false);
    final nuovaData = dataLunga(adesso, conAnno: conAnno);
    if (nuovaOra == _gestore.stato.ora && nuovaData == _gestore.stato.data) {
      return;
    }
    _gestore.aggiorna(
      _gestore.stato.copyWith(ora: nuovaOra, data: nuovaData),
    );
  }

  void _pianifica() {
    final adesso = DateTime.now();
    final prossimo = DateTime(
      adesso.year,
      adesso.month,
      adesso.day,
      adesso.hour,
      adesso.minute + 1,
    );
    _timer
      ..removeWhere((timer) => !timer.isActive)
      ..add(
        Timer(prossimo.difference(adesso) + const Duration(milliseconds: 150), () {
          _aggiorna();
          _pianifica();
        }),
      );
  }
}
