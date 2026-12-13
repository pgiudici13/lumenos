import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:shelf/shelf.dart';

import 'config.dart';
import 'stato.dart';

/// Sfondo del tablet: una foto statica, ritagliata 16:10, ridotta a
/// 1280 × 800, sfocata e scurita **una volta sola**. Il tablet la scarica e
/// la tiene; non calcola pixel.
class ModuloAspetto {
  ModuloAspetto({
    required this.gestore,
    required this.impostazioni,
    required this.cartellaConfig,
    required this.cartellaCache,
  });

  static const int larghezza = 1280;
  static const int altezza = 800;
  static const int limiteByte = 8 * 1024 * 1024;
  static const double _scurisci = 0.75;
  static const int _raggioSfocatura = 12;

  final GestoreStato gestore;
  final Impostazioni impostazioni;
  final Directory cartellaConfig;
  final Directory cartellaCache;

  int get versione => impostazioni.valore.intero('aspetto', 'versione_sfondo', 0);

  String get _hash => impostazioni.valore.testo('aspetto', 'hash_sfondo', '');

  File _filePer(String impronta) =>
      File('${cartellaCache.path}/sfondo_sfocato_$impronta.png');

  File get _fileCorrente => _filePer(_hash);

  /// `POST /sfondo`: corpo = byte dell'immagine (PNG o JPEG).
  Future<Response> carica(Request richiesta) async {
    final byte = <int>[];
    await for (final pezzo in richiesta.read()) {
      byte.addAll(pezzo);
      if (byte.length > limiteByte) {
        return _errore('immagine oltre 8 MB', 413);
      }
    }
    if (byte.isEmpty) return _errore('immagine vuota', 400);

    final impronta = _impronta(byte);
    if (impronta == _hash && await _fileCorrente.exists()) {
      // Stessa immagine: non si rifà niente.
      return _json({
        'versione_sfondo': versione,
        'hash': impronta,
        'nuova': false,
      });
    }

    final img.Image? decodificata;
    try {
      decodificata = img.decodeImage(Uint8List.fromList(byte));
    } on Object {
      return _errore('immagine non leggibile', 400);
    }
    if (decodificata == null) return _errore('immagine non leggibile', 400);

    try {
      final pronta = _prepara(decodificata);
      await cartellaCache.create(recursive: true);
      await cartellaConfig.create(recursive: true);
      await _eliminaVecchi(impronta);
      await _filePer(impronta).writeAsBytes(img.encodePng(pronta), flush: true);
      await scriviAtomico(
        File('${cartellaConfig.path}/sfondo.bin'),
        base64Encode(byte),
      );
      await _segnaVersione(impronta);
    } on FileSystemException catch (errore) {
      return _errore('salvataggio non riuscito: ${errore.message}', 500);
    }

    return _json({
      'versione_sfondo': versione,
      'hash': impronta,
      'nuova': true,
    });
  }

  /// `GET /sfondo?v=<n>`: PNG pronto per il tablet, con `ETag` = versione.
  Future<Response> risposta(Request richiesta) async {
    final file = _fileCorrente;
    if (_hash.isEmpty || !await file.exists()) {
      return _errore('sfondo non caricato', 404);
    }
    final etichetta = '"sfondo-$versione-$_hash"';
    if (richiesta.headers['if-none-match'] == etichetta) {
      return Response.notModified(headers: {'etag': etichetta});
    }
    final lunghezza = await file.length();
    return Response.ok(
      file.openRead(),
      headers: {
        'content-type': 'image/png',
        'content-length': '$lunghezza',
        'etag': etichetta,
        'cache-control': 'public, max-age=86400',
      },
    );
  }

  img.Image _prepara(img.Image originale) {
    // Ritaglio centrale in 16:10, poi riduzione esatta a 1280 × 800.
    final rapporto = larghezza / altezza;
    var x = 0;
    var y = 0;
    var larga = originale.width;
    var alta = originale.height;
    if (larga / alta > rapporto) {
      larga = (alta * rapporto).round();
      x = ((originale.width - larga) / 2).round();
    } else {
      alta = (larga / rapporto).round();
      y = ((originale.height - alta) / 2).round();
    }
    var pronta = img.copyCrop(
      originale,
      x: x,
      y: y < 0 ? 0 : y,
      width: larga,
      height: alta,
    );
    pronta = img.copyResize(pronta, width: larghezza, height: altezza);
    pronta = img.gaussianBlur(pronta, radius: _raggioSfocatura);
    for (final pixel in pronta) {
      pixel
        ..r = (pixel.r * _scurisci).round()
        ..g = (pixel.g * _scurisci).round()
        ..b = (pixel.b * _scurisci).round();
    }
    return pronta;
  }

  Future<void> _segnaVersione(String impronta) async {
    final dati = jsonDecode(jsonEncode(impostazioni.valore.versoJson()));
    final aspetto = <String, Object?>{
      ...(dati['aspetto'] as Map).map(
        (chiave, valore) => MapEntry('$chiave', valore),
      ),
      'sfondo': 'sfondo.bin',
      'hash_sfondo': impronta,
      'versione_sfondo': versione + 1,
    };
    (dati as Map)['aspetto'] = aspetto;
    await impostazioni.scrivi(
      Configurazione.daTesto(
        jsonEncode(dati),
        percorso: impostazioni.percorso,
      ),
    );
    await gestore.aggiorna(
      gestore.stato.copyWith(
        aspetto: {
          'versione_sfondo': versione,
          'luminosita': impostazioni.valore.intero(
            'aspetto',
            'luminosita_schermo',
            70,
          ),
          'riduci_movimento': impostazioni.valore.booleano(
            'aspetto',
            'riduci_movimento',
            false,
          ),
        },
      ),
    );
  }

  Future<void> _eliminaVecchi(String impronta) async {
    if (!await cartellaCache.exists()) return;
    final tenere = 'sfondo_sfocato_$impronta.png';
    await for (final voce in cartellaCache.list()) {
      if (voce is! File) continue;
      final nome = voce.uri.pathSegments.last;
      if (nome.startsWith('sfondo_sfocato_') && nome != tenere) {
        try {
          await voce.delete();
        } on FileSystemException {
          // Un file in uso si cancella al giro dopo.
        }
      }
    }
  }

  /// FNV-1a a 64 bit: basta per capire se l'immagine è la stessa.
  String _impronta(List<int> byte) {
    var valore = 0xcbf29ce484222325;
    for (final unita in byte) {
      valore ^= unita;
      valore = (valore * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
    }
    // Maschera a 63 bit: niente segno meno nel nome del file.
    return (valore & 0x7FFFFFFFFFFFFFFF).toRadixString(16).padLeft(16, '0');
  }
}

Response _json(Object? corpo, [int stato = 200]) => Response(
  stato,
  body: jsonEncode(corpo),
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

Response _errore(String messaggio, int stato) => _json({'errore': messaggio}, stato);
