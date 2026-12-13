import 'dart:io';

import 'package:shelf/shelf.dart';

import 'config.dart';
import 'stato.dart';

/// Videosorveglianza dal tablet: la fotocamera è sul tablet, il backend è
/// solo il magazzino e il controllo.
///
/// Il tablet manda una foto JPEG per volta a `POST /videosorveglianza/frame`.
/// Qui si tiene solo l'ultima foto e lo stato: spenta, in attesa, attiva.
/// Niente video continuo e niente foto vecchie: un file solo, sovrascritto.
class ModuloVideosorveglianza {
  ModuloVideosorveglianza({
    required this.gestore,
    required this.impostazioni,
    required this.cartella,
  });

  final GestoreStato gestore;
  final Impostazioni impostazioni;
  final Directory cartella;

  static const int massimoByte = 2 * 1024 * 1024;

  bool _attiva = false;
  bool _inAttesa = false;
  DateTime? _ultimoFrame;
  int _frameTotali = 0;
  int _movimenti = 0;

  bool get attivaConfigurazione =>
      impostazioni.valore.booleano('videosorveglianza', 'attiva', false);

  File get _fileFrame => File('${cartella.path}/ultimo_frame.jpg');

  Future<void> avvia() async {
    await cartella.create(recursive: true);
    // `attiva` in configurazione e' solo lo stato di avvio: da fermo il
    // pacchetto parte spento, e si accende o si spegne dalla pagina
    // del tablet (privacy), non dal file.
    _attiva = attivaConfigurazione;
    _pubblica();
  }

  /// Accende o spegne la sorveglianza. Il tablet ricava da qui se deve
  /// mandare foto.
  Future<bool> imposta({bool? attiva, bool? inAttesa}) async {
    if (attiva != null) _attiva = attiva;
    if (inAttesa != null) _inAttesa = inAttesa;
    if (!_attiva) _inAttesa = false;
    _pubblica();
    return true;
  }

  /// L'ultima foto ricevuta dal tablet. 404 se non ce n'è una.
  Future<Response> ultimoFrame() async {
    final file = _fileFrame;
    if (!await file.exists()) {
      return Response.notFound('{"errore":"nessun frame"}',
          headers: const {'content-type': 'application/json'});
    }
    final bytes = await file.readAsBytes();
    return Response.ok(bytes, headers: {
      'content-type': 'image/jpeg',
      'content-length': '${bytes.length}',
      'cache-control': 'no-store',
    });
  }

  /// Una foto dal tablet. Si salva solo se è JPEG e non supera 2 MB.
  Future<int> riceviFrame(List<int> corpo) async {
    if (!_attiva) return 503;
    if (corpo.length > massimoByte) return 413;
    if (corpo.length < 3 || corpo[0] != 0xFF || corpo[1] != 0xD8) return 400;
    await cartella.create(recursive: true);
    await _fileFrame.writeAsBytes(corpo, flush: true);
    _ultimoFrame = DateTime.now();
    _frameTotali++;
    _pubblica();
    return 200;
  }

  /// Il tablet segnala un movimento. Il backend conta e aggiorna lo stato:
  /// il telefono legge tutto da qui, senza parlare con il tablet.
  Future<bool> movimento() async {
    if (!_attiva) return false;
    _movimenti++;
    _pubblica();
    return true;
  }

  void _pubblica() {
    gestore.aggiorna(
      gestore.stato.copyWith(
        videosorveglianza: {
          'stato': _attiva ? 'attiva' : 'spenta',
          'in_attesa': _inAttesa,
          if (_ultimoFrame != null)
            'ultimo_frame': _ultimoFrame!.toIso8601String(),
          'frame_totali': _frameTotali,
          'movimenti': _movimenti,
        },
      ),
    );
  }
}
