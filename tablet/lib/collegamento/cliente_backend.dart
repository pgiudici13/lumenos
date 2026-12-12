import 'dart:async';

import '../stato/modelli.dart';

/// Indirizzi del backend, da `docs/PIATTAFORMA.md` e `docs/FUNZIONI.md`.
///
/// Il tablet non legge la configurazione e non parla mai con il bridge Hue:
/// manda i comandi al backend, che parla con Hue. Questi indirizzi sono
/// l'unica cosa che serve al momento del collegamento.
class Indirizzi {
  const Indirizzi._();

  static const String host = '192.168.99.150';
  static const int porta = 8080;

  static String get base => 'http://$host:$porta';
  static String get stato => '$base/stato';
  static String get ws => 'ws://$host:$porta/ws';
  static String get config => '$base/config';
  static String get sfondo => '$base/sfondo';
  static String get luci => '$base/luci';
  static String get meteo => '$base/meteo';
}

/// Come il tablet parla con il backend. Una sola porta d'ingresso per lo
/// stato e per i comandi: la tappa 3 sostituisce `ClienteFinto` con
/// `ClienteWebSocket` e il resto dell'app non cambia.
///
/// Il tablet **non** parla con Hue: `comandoLuci` diventa una `PUT /luci` al
/// backend, che traduce per il bridge.
abstract class ClienteBackend {
  /// Tenta il collegamento. Vero solo se il backend ha risposto davvero.
  Future<bool> collega();

  /// Lo stato che arriva dal backend: ora, meteo, luci, griglia e aspetto.
  Stream<StatoSchermo> get stati;

  /// Un comando al backend: percorso e corpo JSON.
  Future<void> comando(String percorso, Map<String, Object?> corpo);

  void chiudi();
}

/// Il client di oggi: nessuna rete, nessun finto collegamento.
///
/// `collega` risponde sempre "no", perché il backend non esiste ancora: il
/// tablet non finge mai di essere connesso. I comandi non partono e restano
/// nell'elenco `coda`, così una prova può controllare che cosa *sarebbe*
/// partito.
class ClienteFinto implements ClienteBackend {
  ClienteFinto();

  final List<({String percorso, Map<String, Object?> corpo})> coda = [];

  @override
  Future<bool> collega() async => false;

  @override
  Stream<StatoSchermo> get stati => const Stream<StatoSchermo>.empty();

  @override
  Future<void> comando(String percorso, Map<String, Object?> corpo) async {
    coda.add((percorso: percorso, corpo: corpo));
  }

  @override
  void chiudi() {}
}
