import 'dart:io';

import 'package:flutter/services.dart';

/// Il sensore di luce ambiente del tablet, in lux.
///
/// Non serve nessuna libreria: `MainActivity.kt` legge `TYPE_LIGHT` e lo manda
/// su un canale di eventi. Fuori da Android il flusso è vuoto, così i test e
/// gli altri sistemi non si accorgono di niente.
class LuceAmbiente {
  const LuceAmbiente._();

  static const EventChannel _canale =
      EventChannel('com.lumenos.screen/luce');

  /// I lux misurati adesso. Il primo valore può arrivare dopo qualche decimo
  /// di secondo: fino ad allora non si cambia niente.
  static Stream<double> lux() {
    if (!Platform.isAndroid) return const Stream<double>.empty();
    return _canale.receiveBroadcastStream().map((evento) {
      return (evento as num).toDouble();
    }).handleError((_) {
      // Nessun sensore, oppure il canale non risponde: si resta fermi.
    });
  }
}
