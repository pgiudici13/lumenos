import 'dart:io';

import 'package:flutter/services.dart';

/// Le app di Android, aperte da LumenOS.
///
/// L'app è il launcher del tablet: dalle sue tendine si devono poter aprire
/// anche le impostazioni del sistema. Non serve nessuna libreria: il canale
/// parla con `MainActivity.kt`, che lancia gli intenti di sistema.
class SistemaAndroid {
  const SistemaAndroid._();

  static const MethodChannel _canale =
      MethodChannel('com.lumenos.screen/sistema');

  /// Vero solo su Android: nei test e sui desktop non c'è nessuno che
  /// risponde, e la chiamata deve restituire "no" senza far rumore.
  static bool get disponibile => Platform.isAndroid;

  /// Apre un'app di sistema. Nomi ammessi: `impostazioni`, `wifi`, `display`,
  /// `info`. Risponde `false` se non si apre.
  static Future<bool> apri(String nome) async {
    if (!disponibile) return false;
    try {
      final esito = await _canale.invokeMethod<bool>('apri', {'nome': nome});
      return esito ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
