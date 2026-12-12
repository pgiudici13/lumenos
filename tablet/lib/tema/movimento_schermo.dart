import 'dart:async';

import 'package:flutter/foundation.dart';

/// Dice se qualcosa sullo schermo si sta muovendo adesso: uno scorrimento, un
/// trascinamento, un cambio di pagina.
///
/// Serve al vetro: mentre lo schermo si muove la sfocatura si spegne e il
/// pannello diventa solo traslucido. Un `BackdropFilter` che cambia sotto il
/// dito costa frame; fermo, la sfocatura torna e il vetro è pieno.
///
/// Non è uno stato dell'app: nessuno lo salva. È un segnale breve, che si
/// spegne da solo 160 ms dopo l'ultimo movimento.
class MovimentoSchermo {
  const MovimentoSchermo._();

  /// Vero mentre lo schermo si muove.
  static final ValueNotifier<bool> inCorso = ValueNotifier<bool>(false);

  static Timer? _timer;

  /// Da chiamare a ogni movimento: dito, scorrimento, animazione.
  static void tocca() {
    if (!inCorso.value) inCorso.value = true;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 160), _ferma);
  }

  /// Da chiamare quando il movimento è finito. La sfocatura torna dopo un
  /// attimo: se lo scorrimento riparte non si vede accendere e spegnere.
  static void fermo() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 180), _ferma);
  }

  static void _ferma() {
    if (inCorso.value) inCorso.value = false;
  }
}
