import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';

import 'config.dart';
import 'stato.dart';

/// Musica locale: il backend è magazzino ed elenco. Il suono esce dal tablet,
/// che legge il file da qui. Lo stato della riproduzione vive sul tablet.
class ModuloMusica {
  ModuloMusica({
    required this.gestore,
    required this.impostazioni,
    required this.cartella,
    required this.inviaAlTablet,
  });

  final GestoreStato gestore;
  final Impostazioni impostazioni;
  final Directory cartella;

  /// Manda un messaggio ai client collegati: i comandi del telefono devono
  /// arrivare al tablet.
  final void Function(Map<String, Object?> messaggio) inviaAlTablet;

  List<_Brano> _brani = const <_Brano>[];
  DateTime? _ultimaLettura;
  _Brano? _inRiproduzione;
  bool _suona = false;
  int _posizione = 0;

  bool get attiva => impostazioni.valore.booleano('musica', 'attiva', false);

  Future<void> avvia() async {
    await aggiornaElenco();
  }

  Future<void> aggiornaElenco() async {
    final nuovi = <_Brano>[];
    if (await cartella.exists()) {
      await for (final voce in cartella.list()) {
        if (voce is! File) continue;
        final nome = voce.uri.pathSegments.last;
        final punto = nome.lastIndexOf('.');
        final estensione =
            punto > 0 ? nome.substring(punto + 1).toLowerCase() : '';
        if (!_estensioni.contains(estensione)) continue;
        final id = base64Url.encode(utf8.encode(nome)).replaceAll('=', '');
        nuovi.add(_Brano(
            id: id,
            file: voce,
            titolo: _titolo(nome),
            artista: _artista(nome)));
      }
    }
    nuovi.sort(
      (primo, secondo) =>
          primo.titolo.toLowerCase().compareTo(secondo.titolo.toLowerCase()),
    );
    _brani = nuovi;
    _ultimaLettura = DateTime.now();
    _pubblica();
  }

  /// Elenco dei brani, rigenerato se la cartella è cambiata da più di 5 s.
  Future<Map<String, Object?>> elenco() async {
    final ultima = _ultimaLettura;
    if (ultima == null ||
        DateTime.now().difference(ultima) > const Duration(seconds: 5)) {
      await aggiornaElenco();
    }
    return {
      'attiva': attiva,
      'brani': _brani
          .map(
            (brano) => {
              'id': brano.id,
              'titolo': brano.titolo,
              'artista': brano.artista,
              'durata': brano.durata,
            },
          )
          .toList(growable: false),
    };
  }

  /// Il file audio, con `Range` per saltare a un punto senza ricaricare.
  Future<Response> rispostaBrano(String id, Request richiesta) async {
    if (!attiva) return _errore('musica spenta', 503);
    final brano = _brani.where((voce) => voce.id == id);
    if (brano.isEmpty) return _errore('brano non trovato', 404);
    final file = brano.first.file;
    if (!await file.exists()) return _errore('brano non trovato', 404);
    final lunghezza = await file.length();
    final tipo = _tipo(brano.first.file.path);
    final intervallo = _intervallo(richiesta.headers['range'], lunghezza);
    if (intervallo == null) {
      return Response.ok(
        file.openRead(),
        headers: {
          'content-type': tipo,
          'accept-ranges': 'bytes',
          'content-length': '$lunghezza',
        },
      );
    }
    final (inizio, fine) = intervallo;
    return Response(
      206,
      body: file.openRead(inizio, fine + 1),
      headers: {
        'content-type': tipo,
        'accept-ranges': 'bytes',
        'content-range': 'bytes $inizio-$fine/$lunghezza',
        'content-length': '${fine - inizio + 1}',
      },
    );
  }

  /// Comandi del telefono: si inoltrano al tablet, che ha il lettore.
  Future<bool> comando(String azione, {String? id}) async {
    if (!attiva) return false;
    switch (azione) {
      case 'play':
        _suona = true;
      case 'pausa':
        _suona = false;
      case 'brano':
        final scelto = _brani.where((brano) => brano.id == id);
        if (scelto.isNotEmpty) {
          _inRiproduzione = scelto.first;
          _posizione = 0;
          _suona = true;
        }
      default:
        return false;
    }
    _pubblica();
    inviaAlTablet({
      'tipo': 'comando_musica',
      'azione': azione,
      if (id != null) 'id': id,
    });
    return true;
  }

  /// Posizione dal tablet: è l'unico che sa a che punto è il brano.
  Future<bool> posizione(
    String? id,
    int? secondi, {
    bool? inRiproduzione,
  }) async {
    if (!attiva) return false;
    if (id != null) {
      final scelto = _brani.where((brano) => brano.id == id);
      if (scelto.isNotEmpty) _inRiproduzione = scelto.first;
    }
    if (secondi != null) _posizione = secondi < 0 ? 0 : secondi;
    if (inRiproduzione != null) _suona = inRiproduzione;
    _pubblica();
    return true;
  }

  void _pubblica() {
    if (!attiva) {
      gestore.aggiorna(
        gestore.stato.copyWith(musica: const {'stato': 'non_configurato'}),
      );
      return;
    }
    final brano = _inRiproduzione;
    gestore.aggiorna(
      gestore.stato.copyWith(
        musica: {
          'stato': 'ok',
          'brani': _brani.length,
          if (brano != null) 'brano': brano.titolo,
          if (brano != null) 'artista': brano.artista,
          if (brano != null) 'brano_id': brano.id,
          'in_riproduzione': _suona,
          'posizione': _posizione,
          if (brano != null) 'durata': brano.durata,
        },
      ),
    );
  }
}

const List<String> _estensioni = ['mp3', 'flac', 'm4a', 'ogg', 'wav'];

/// `Banda - Aria.mp3` → titolo `Aria`, artista `Banda`.
String _titolo(String nome) {
  final senzaPunto =
      nome.contains('.') ? nome.substring(0, nome.lastIndexOf('.')) : nome;
  final parti = senzaPunto.split(' - ');
  final titolo = parti.length > 1 ? parti.sublist(1).join(' - ') : senzaPunto;
  return titolo.replaceAll('_', ' ').trim();
}

String _artista(String nome) {
  final senzaPunto =
      nome.contains('.') ? nome.substring(0, nome.lastIndexOf('.')) : nome;
  final parti = senzaPunto.split(' - ');
  if (parti.length > 1) return parti.first.replaceAll('_', ' ').trim();
  return '';
}

String _tipo(String percorso) {
  final minuscolo = percorso.toLowerCase();
  if (minuscolo.endsWith('.flac')) return 'audio/flac';
  if (minuscolo.endsWith('.ogg')) return 'audio/ogg';
  if (minuscolo.endsWith('.wav')) return 'audio/wav';
  if (minuscolo.endsWith('.m4a')) return 'audio/mp4';
  return 'audio/mpeg';
}

/// `bytes=0-99` → (0, 99). `bytes=100-` → dalla coda. Fuori misura → null.
(int, int)? _intervallo(String? intestazione, int lunghezza) {
  if (intestazione == null || !intestazione.startsWith('bytes=')) return null;
  final pezzi = intestazione.substring(6).split('-');
  if (pezzi.length != 2) return null;
  final inizio = int.tryParse(pezzi[0]);
  final fine = pezzi[1].isEmpty ? null : int.tryParse(pezzi[1]);
  if (inizio == null) {
    if (fine == null) return null;
    final quanti = fine < lunghezza ? fine : lunghezza;
    return (lunghezza - quanti, lunghezza - 1);
  }
  if (inizio >= lunghezza) return null;
  final fineVera = fine == null || fine >= lunghezza ? lunghezza - 1 : fine;
  if (fineVera < inizio) return null;
  return (inizio, fineVera);
}

Response _errore(String messaggio, int stato) => Response(
      stato,
      body: jsonEncode({'errore': messaggio}),
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );

class _Brano {
  const _Brano({
    required this.id,
    required this.file,
    required this.titolo,
    required this.artista,
  });

  final String id;
  final File file;
  final String titolo;
  final String artista;

  /// Senza lettura dei tag: il backend non decodifica audio.
  int get durata => 0;
}
