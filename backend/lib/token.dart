import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// Il token dei client. Nasce al primo avvio con permessi `600`.
/// Ogni richiesta tranne `GET /salute` e `POST /associa` lo chiede.
class Token {
  Token(this._file, this._valore);

  final File _file;
  String? _valore;
  final DateTime _nato = DateTime.now();

  static const int _lunghezzaByte = 32;
  static const Duration finestra = Duration(minutes: 10);

  String? get valore => _valore;
  bool get esiste => _valore != null;

  /// Vero per 10 minuti dall'avvio: il tempo per associare il telefono.
  bool get inFinestraAssociazione =>
      !esiste || DateTime.now().difference(_nato) < finestra;

  static Future<Token> carica(File file) async {
    if (await file.exists()) {
      final letto = (await file.readAsString()).trim();
      if (letto.isNotEmpty) return Token(file, letto);
    }
    final token = Token(file, null);
    await token.crea();
    return token;
  }

  /// Genera un token nuovo, lo scrive e lo rende corrente.
  Future<String> crea() async {
    final casuale = Random.secure();
    final byte = List<int>.generate(_lunghezzaByte, (_) => casuale.nextInt(256));
    final nuovo = base64Url.encode(byte).replaceAll('=', '');
    await _file.parent.create(recursive: true);
    await _file.writeAsString(nuovo, flush: true);
    if (!Platform.isWindows) {
      await Process.run('chmod', ['600', _file.path]);
    }
    _valore = nuovo;
    return nuovo;
  }

  /// `Authorization: Bearer <token>`, confronto a tempo costante.
  bool valido(String? intestazione) {
    final atteso = _valore;
    if (atteso == null) return false;
    if (intestazione == null) return false;
    const prefisso = 'Bearer ';
    if (!intestazione.startsWith(prefisso)) return false;
    final offerto = intestazione.substring(prefisso.length).trim();
    return _uguale(offerto, atteso);
  }

  bool _uguale(String primo, String secondo) {
    if (primo.length != secondo.length) return false;
    var differenza = 0;
    for (var indice = 0; indice < primo.length; indice++) {
      differenza |= primo.codeUnitAt(indice) ^ secondo.codeUnitAt(indice);
    }
    return differenza == 0;
  }
}
