import 'dart:io';

import 'package:flutter/services.dart';

/// Il file di configurazione del tablet, nella memoria privata dell'app.
///
/// Android tiene la memoria privata anche quando l'app si aggiorna: le scelte
/// (sfondo, carattere, griglia, orologio, luminosità) restano. Si perdono solo
/// disinstallando l'app o cambiando la firma dell'APK.
class ConfigLocale {
  const ConfigLocale._();

  static const MethodChannel _canale = MethodChannel('com.lumenos.screen/dati');

  /// Fuori da Android non c'è il canale: si resta sui valori iniziali.
  static bool get disponibile => Platform.isAndroid;

  /// Il testo salvato, o `null` se è la prima volta.
  static Future<String?> leggi() async {
    if (!disponibile) return null;
    try {
      return await _canale.invokeMethod<String>('leggi');
    } catch (_) {
      return null;
    }
  }

  /// Scrive il testo. Il file vecchio resta finché il nuovo è completo.
  static Future<void> scrivi(String testo) async {
    if (!disponibile) return;
    try {
      await _canale.invokeMethod<bool>('scrivi', testo);
    } catch (_) {
      // Un salvataggio mancato non deve rompere niente: si riproverà.
    }
  }
}
