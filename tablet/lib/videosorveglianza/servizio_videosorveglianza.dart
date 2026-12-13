import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// La fotocamera frontale per la videosorveglianza.
///
/// Il tablet parla con Android tramite il canale
/// `com.lumenos.screen/videosorveglianza`: niente librerie nuove, niente
/// permessi aggiunti in Dart. La foto arriva qui come JPEG; chi chiama la
/// manda al backend.
class ServizioVideosorveglianza {
  ServizioVideosorveglianza({MethodChannel? canale})
      : _canale = canale ?? const MethodChannel('com.lumenos.screen/videosorveglianza');

  final MethodChannel _canale;

  bool _inCorso = false;

  /// Vero se Android ha concesso il permesso della fotocamera.
  Future<bool> permesso() async {
    try {
      return await _canale.invokeMethod<bool>('permesso') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Chiede il permesso. Su Android 7 il sistema mostra la finestra: se
  /// l'utente dice di no, arriva `false` e non si forza niente.
  Future<bool> chiediPermesso() async {
    try {
      return await _canale.invokeMethod<bool>('chiediPermesso') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Una foto piccola dalla fotocamera frontale, o `null` se non si può.
  /// Una foto per volta: se una è già in corso, si restituisce `null`.
  Future<Uint8List?> foto() async {
    if (_inCorso) return null;
    _inCorso = true;
    try {
      final dati = await _canale.invokeListMethod<int>('fotoFrontale');
      if (dati == null || dati.isEmpty) return null;
      return Uint8List.fromList(dati);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    } finally {
      _inCorso = false;
    }
  }
}

/// Confronto semplice fra due foto JPEG già piccole: media delle differenze
/// fra i byte. Non è un algoritmo di visione: serve solo a dire «è cambiato
/// qualcosa» e a non mandare foto uguali in continuazione.
bool movimento(String? prima, String? seconda) {
  if (prima == null || seconda == null) return true;
  if (prima.length != seconda.length) return true;
  var differenza = 0;
  final passo = prima.length > 2000 ? prima.length ~/ 2000 : 1;
  var conteggio = 0;
  for (var i = 0; i < prima.length; i += passo) {
    differenza += (prima.codeUnitAt(i) - seconda.codeUnitAt(i)).abs();
    conteggio++;
  }
  if (conteggio == 0) return false;
  return differenza / conteggio > 6;
}

/// Manda una foto al backend. Il tablet non salva foto in locale: le manda
/// e basta. `null` se il backend ha risposto 2xx.
Future<String?> inviaFoto(
  String base,
  Map<String, String> intestazioni,
  Uint8List foto,
) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final richiesta = await client.postUrl(Uri.parse('$base/videosorveglianza/frame'));
    richiesta.headers.set('content-type', 'image/jpeg');
    for (final voce in intestazioni.entries) {
      richiesta.headers.set(voce.key, voce.value);
    }
    richiesta.contentLength = foto.length;
    richiesta.add(foto);
    final risposta = await richiesta.close().timeout(const Duration(seconds: 6));
    await risposta.drain<void>();
    if (risposta.statusCode < 200 || risposta.statusCode >= 300) {
      return 'errore ${risposta.statusCode}';
    }
    return null;
  } on Object catch (e) {
    return '$e';
  } finally {
    client.close();
  }
}
