import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../stato/modelli.dart';
import 'configurazione_collegamento.dart';
import 'lettura_stato.dart';
import 'lettura_videosorveglianza.dart';

/// Come il tablet parla con il backend: stato dal WebSocket, comandi via
/// HTTP. Il tablet **non** parla con Hue: manda `PUT /luci` al backend.
abstract class ClienteBackend {
  /// Tenta il collegamento. Vero solo se il backend ha risposto davvero.
  Future<bool> collega();

  /// Lo stato che arriva dal backend: ora, meteo, luci, griglia e aspetto.
  Stream<StatoSchermo> get stati;

  /// Vero quando il WebSocket è aperto, falso quando cade.
  Stream<bool> get connessione;

  /// Un comando al backend: percorso e corpo JSON. `null` se è andato a
  /// buon fine, un messaggio d'errore altrimenti.
  Future<String?> comando(String percorso, Map<String, Object?> corpo);

  /// Prova del collegamento al bridge: il backend rilegge la mappa e
  /// comanda le luci una alla volta. `null` se la prova e' riuscita.
  Future<String?> provaBridge();

  /// La configurazione del backend, per riempire i campi del bridge.
  Future<Map<String, Object?>?> configurazione();

  void chiudi();
}

/// Il client di prova: nessuna rete, nessun finto collegamento.
class ClienteFinto implements ClienteBackend {
  ClienteFinto();

  final List<({String percorso, Map<String, Object?> corpo})> coda = [];

  @override
  Future<bool> collega() async => false;

  @override
  Stream<StatoSchermo> get stati => const Stream<StatoSchermo>.empty();

  @override
  Stream<bool> get connessione => const Stream<bool>.empty();

  @override
  Future<String?> comando(String percorso, Map<String, Object?> corpo) async {
    coda.add((percorso: percorso, corpo: corpo));
    return null;
  }

  @override
  Future<String?> provaBridge() async {
    coda.add((percorso: '/luci/prova', corpo: const {}));
    return null;
  }

  @override
  Future<Map<String, Object?>?> configurazione() async => null;

  @override
  void chiudi() {}
}

/// Il client vero: un WebSocket per lo stato e richieste HTTP per i comandi.
///
/// Se il collegamento cade, riprova ogni 5 s per un minuto, poi ogni 30 s.
/// Niente popup: lo schermo mostra "Backend non raggiungibile".
class ClienteWebSocket implements ClienteBackend {
  ClienteWebSocket({
    ConfigurazioneCollegamento? config,
    StatoSchermo Function()? base,
  }) : config = config ?? ConfigurazioneCollegamento.corrente,
       _base = base;

  final ConfigurazioneCollegamento config;
  final StatoSchermo Function()? _base;

  final StreamController<StatoSchermo> _stati =
      StreamController<StatoSchermo>.broadcast();
  final StreamController<bool> _connessione =
      StreamController<bool>.broadcast();

  WebSocketChannel? _canale;
  Timer? _riprova;
  int? _ultimaSeq;
  bool _chiuso = false;
  bool _inCollegamento = false;
  int _tentativi = 0;
  StatoSchermo? _ultimo;

  @override
  Stream<StatoSchermo> get stati => _stati.stream;

  @override
  Stream<bool> get connessione => _connessione.stream;

  @override
  Future<bool> collega() async {
    if (_chiuso) return false;
    if (_canale != null) return true;
    if (_inCollegamento) return false;
    _inCollegamento = true;
    _riprova?.cancel();

    try {
      final canale = IOWebSocketChannel.connect(
        Uri.parse(config.ws),
        headers: config.intestazioni,
        connectTimeout: const Duration(seconds: 5),
      );
      await canale.ready.timeout(const Duration(seconds: 6));
      _canale = canale;
      _tentativi = 0;
      _connessione.add(true);
      canale.stream.listen(
        _messaggio,
        onError: (Object _) => _perso(),
        onDone: _perso,
        cancelOnError: true,
      );
      return true;
    } on Object {
      _connessione.add(false);
      _perso();
      return false;
    } finally {
      _inCollegamento = false;
    }
  }

  void _messaggio(dynamic messaggio) {
    try {
      final letto = jsonDecode('$messaggio');
      if (letto is! Map) return;
      final json = letto.map((chiave, valore) => MapEntry('$chiave', valore));
      // Comando musica dal telefono: il backend lo inoltra qui.
      if (json['tipo'] == 'comando_musica') return;
      // Stato videosorveglianza dal backend: se è spenta, il tablet
      // non manda foto.
      if (json['tipo'] == 'videosorveglianza') {
        final stato = json['videosorveglianza'];
        if (stato is Map) {
          final base = _ultimo ?? _base?.call();
          if (base != null) {
            final nuovo = base.copyWith(
              videosorveglianza: leggiVideosorveglianza(
                stato.map((c, v) => MapEntry('$c', v)),
                base.videosorveglianza,
              ),
            );
            _ultimo = nuovo;
            _stati.add(nuovo);
          }
        }
        return;
      }
      final base = _ultimo ?? _base?.call();
      if (base == null) return;
      // Un messaggio con seq più basso di quello già visto è vecchio.
      final seq = json['seq'] is num ? (json['seq']! as num).round() : null;
      if (seq != null && _ultimaSeq != null && seq < _ultimaSeq!) return;
      if (seq != null) _ultimaSeq = seq;
      final nuovo = leggiStato(json, base);
      _ultimo = nuovo;
      _stati.add(nuovo);
    } on Object {
      // Un messaggio rovinato non ferma lo schermo.
    }
  }

  void _perso() {
    _canale = null;
    _connessione.add(false);
    if (_chiuso) return;
    _tentativi++;
    final attesa = _tentativi <= 12
        ? const Duration(seconds: 5)
        : const Duration(seconds: 30);
    _riprova?.cancel();
    _riprova = Timer(attesa, collega);
  }

  @override
  Future<String?> comando(String percorso, Map<String, Object?> corpo) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final indirizzo = Uri.parse('${config.base}$percorso');
      final richiesta = (percorso == '/videosorveglianza/stato' ||
              percorso == '/luci' ||
              percorso == '/luci/bridge' ||
              percorso == '/luci/gruppo')
          ? await client.putUrl(indirizzo)
          : await client.postUrl(indirizzo);
      richiesta.headers.set('content-type', 'application/json');
      for (final voce in config.intestazioni.entries) {
        richiesta.headers.set(voce.key, voce.value);
      }
      richiesta.write(jsonEncode(corpo));
      // Il salvataggio del bridge può attendere il bridge (fino a ~8 s):
      // il timeout qui è più lungo, così la conferma arriva davvero.
      final attesa = percorso == '/luci/bridge'
          ? const Duration(seconds: 12)
          : const Duration(seconds: 5);
      final risposta = await richiesta.close().timeout(attesa);
      await risposta.drain<void>();
      if (risposta.statusCode < 200 || risposta.statusCode >= 300) {
        return 'errore ${risposta.statusCode}';
      }
      return null;
    } on Object catch (e) {
      // Comando perso: lo stato vero arriva dal prossimo messaggio.
      return '$e';
    } finally {
      client.close();
    }
  }

  @override
  Future<String?> provaBridge() => comando('/luci/prova', const {});

  @override
  Future<Map<String, Object?>?> configurazione() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final richiesta = await client.getUrl(Uri.parse('${config.base}/config'));
      for (final voce in config.intestazioni.entries) {
        richiesta.headers.set(voce.key, voce.value);
      }
      final risposta = await richiesta.close().timeout(
        const Duration(seconds: 5),
      );
      if (risposta.statusCode != 200) {
        await risposta.drain<void>();
        return null;
      }
      final letto = jsonDecode(await risposta.transform(utf8.decoder).join());
      if (letto is! Map) return null;
      return letto.map((chiave, valore) => MapEntry('$chiave', valore));
    } on Object {
      return null;
    } finally {
      client.close();
    }
  }

  @override
  void chiudi() {
    _chiuso = true;
    _riprova?.cancel();
    _canale?.sink.close();
    _canale = null;
    _stati.close();
    _connessione.close();
  }
}
