import 'dart:io';

import 'package:flutter/services.dart';

/// Il file che il telefono lascia sul tablet: `/sdcard/lumenos.json`.
///
/// Su Android il canale `com.lumenos.screen/sistema` chiede il permesso della
/// memoria, legge il file e poi lo cancella. Fuori da Android si legge il file
/// con `dart:io` (prove sul Mac).
class FileTelefono {
  const FileTelefono._();

  static const MethodChannel _canale =
      MethodChannel('com.lumenos.screen/sistema');

  static bool get disponibile => Platform.isAndroid;

  /// Chiede il permesso della memoria. Vero se si può leggere.
  static Future<bool> chiediPermesso() async {
    if (!disponibile) return true;
    try {
      final esito = await _canale.invokeMethod<bool>('permessoLettura');
      return esito ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Il testo del file, o `null` se non c'è. Su Android il file viene tolto.
  static Future<String?> leggi(String percorso) async {
    if (disponibile) {
      try {
        return await _canale.invokeMethod<String>('leggiFile', percorso);
      } on PlatformException {
        return null;
      } on MissingPluginException {
        return null;
      }
    }
    try {
      final file = File(percorso);
      if (!await file.exists()) return null;
      final testo = await file.readAsString();
      await file.delete();
      return testo;
    } on FileSystemException {
      return null;
    }
  }
}
