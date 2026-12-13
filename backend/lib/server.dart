import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'config.dart';
import 'griglia.dart';
import 'modulo_aspetto.dart';
import 'modulo_luci.dart';
import 'modulo_meteo.dart';
import 'modulo_musica.dart';
import 'modulo_videosorveglianza.dart';
import 'stato.dart';
import 'token.dart';

/// HTTP e WebSocket del backend.
///
/// `GET /salute` è libero, per la scoperta. Tutto il resto vuole il token,
/// tranne `POST /associa` nei primi dieci minuti.
class ServerLumen {
  ServerLumen({
    required this.gestore,
    required this.impostazioni,
    this.meteo,
    this.luci,
    this.aspetto,
    this.musica,
    this.videosorveglianza,
    this.token,
    this.richiedeToken = false,
    this.dopoSalvataggio,
  }) {
    _sottoscrizione = gestore.cambi.listen(_diffondi);
    handler = _costruisci();
  }

  final GestoreStato gestore;
  final Impostazioni impostazioni;
  final ModuloMeteo? meteo;
  final ModuloLuci? luci;
  final ModuloAspetto? aspetto;
  final Token? token;

  /// Falso solo per le prove in locale (`--senza-token`).
  final bool richiedeToken;

  /// Si assegna dopo: i comandi del telefono tornano al tablet.
  ModuloMusica? musica;

  final ModuloVideosorveglianza? videosorveglianza;

  /// Chiamata dopo una `PUT /config` riuscita, con la configurazione nuova e
  /// quella di prima: la usa chi deve riallineare lo stato.
  final Future<void> Function(Configurazione nuova, Configurazione prima)?
      dopoSalvataggio;

  final Set<_Cliente> _clienti = <_Cliente>{};
  late final StreamSubscription<Stato> _sottoscrizione;
  late final Handler handler;
  late final Handler _websocket = webSocketHandler((
    WebSocketChannel canale,
    String? protocollo,
  ) {
    _aggiungi(canale);
  });

  Handler _costruisci() {
    final router = Router()
      ..get('/salute', (Request richiesta) {
        return _json({'app': 'lumenos', 'versione': 1});
      })
      ..post('/associa', (Request richiesta) async {
        final modello = token;
        if (modello == null) {
          return _json({'errore': 'token non attivo'}, 503);
        }
        if (modello.esiste && !modello.inFinestraAssociazione) {
          return _json({'errore': 'finestra di associazione chiusa'}, 403);
        }
        final creato = await modello.crea();
        return _json({'token': creato});
      })
      ..get('/stato', (Request richiesta) {
        return _json(gestore.stato.versoJson());
      })
      ..get('/stato/aspetto', (Request richiesta) {
        return _json(gestore.stato.aspetto);
      })
      ..get('/stato/griglia', (Request richiesta) {
        return _json(gestore.stato.griglia);
      })
      ..get('/stato/orologio_home', (Request richiesta) {
        return _json(gestore.stato.orologioHome);
      })
      ..get('/config', (Request richiesta) {
        return _json(impostazioni.valore.versoJson());
      })
      ..put('/config', _salvaConfigurazione)
      ..put('/griglia', _salvaGriglia)
      ..get('/sfondo', (Request richiesta) async {
        final modulo = aspetto;
        if (modulo == null) {
          return _json({'errore': 'sfondo non disponibile'}, 503);
        }
        return modulo.risposta(richiesta);
      })
      ..post('/sfondo', (Request richiesta) async {
        final modulo = aspetto;
        if (modulo == null) {
          return _json({'errore': 'sfondo non disponibile'}, 503);
        }
        return modulo.carica(richiesta);
      })
      ..put('/luci/bridge', _salvaBridge)
      ..post('/luci/gruppo', (Request richiesta) {
        return _comandoLuci(richiesta, gruppo: true);
      })
      ..put('/luci', (Request richiesta) {
        return _comandoLuci(richiesta);
      })
      ..post('/luci/prova', (Request richiesta) async {
        final modulo = luci;
        if (modulo == null) {
          return _json({'errore': 'luci non disponibili'}, 503);
        }
        final partito = await modulo.prova();
        if (!partito) {
          return _json({'errore': 'bridge non raggiungibile'}, 503);
        }
        return _json(impostazioni.valore.versoJson()['luci']);
      })
      ..post('/luci/<id>', (Request richiesta, String id) {
        return _comandoLuci(richiesta, id: id);
      })
      ..post('/prova', (Request richiesta) async {
        final modulo = luci;
        if (modulo == null) {
          return _json({'errore': 'luci non disponibili'}, 503);
        }
        final partito = await modulo.prova();
        if (!partito) {
          return _json({'errore': 'bridge non configurato'}, 503);
        }
        return _json(gestore.stato.luci);
      })
      ..post('/meteo/aggiorna', (Request richiesta) async {
        final modulo = meteo;
        if (modulo == null) {
          return _json({'errore': 'meteo non disponibile'}, 503);
        }
        await modulo.aggiorna(forzato: true);
        return _json(gestore.stato.meteo);
      })
      ..get('/musica/elenco', (Request richiesta) async {
        final modulo = musica;
        if (modulo == null) {
          return _json({'errore': 'musica non disponibile'}, 503);
        }
        if (!modulo.attiva) return _json({'errore': 'musica spenta'}, 503);
        return _json(await modulo.elenco());
      })
      ..get('/musica/brano/<id>', (Request richiesta, String id) async {
        final modulo = musica;
        if (modulo == null) {
          return _json({'errore': 'musica non disponibile'}, 503);
        }
        return modulo.rispostaBrano(id, richiesta);
      })
      ..post('/musica/play', (Request richiesta) {
        return _comandoMusica(richiesta, 'play');
      })
      ..post('/musica/pausa', (Request richiesta) {
        return _comandoMusica(richiesta, 'pausa');
      })
      ..post('/musica/brano', (Request richiesta) {
        return _comandoMusica(richiesta, 'brano');
      })
      ..post('/musica/posizione', _posizioneMusica)
      ..get('/videosorveglianza/stato', (Request richiesta) {
        return _json(gestore.stato.videosorveglianza);
      })
      ..get('/videosorveglianza/frame', (Request richiesta) async {
        final modulo = videosorveglianza;
        if (modulo == null) {
          return _json({'errore': 'videosorveglianza non disponibile'}, 503);
        }
        return modulo.ultimoFrame();
      })
      ..post('/videosorveglianza/frame', _riceviFrame)
      ..put('/videosorveglianza/stato', _impostaVideosorveglianza)
      ..post('/videosorveglianza/movimento', (Request richiesta) async {
        final modulo = videosorveglianza;
        if (modulo == null) {
          return _json({'errore': 'videosorveglianza non disponibile'}, 503);
        }
        final partito = await modulo.movimento();
        if (!partito) return _json({'errore': 'videosorveglianza spenta'}, 503);
        return _json(gestore.stato.videosorveglianza);
      })
      ..get('/ws', _websocket)
      ..get('/stream', _websocket)
      ..all('/<ignorato|.*>', (Request richiesta) {
        return _json({'errore': 'non trovato'}, 404);
      });

    return const Pipeline()
        .addMiddleware(logRequests())
        .addMiddleware(_senzaCache())
        .addHandler(_conAutenticazione(router.call));
  }

  Handler _conAutenticazione(Handler interno) {
    final modello = token;
    if (modello == null || !richiedeToken) return interno;
    return (Request richiesta) async {
      final percorso = richiesta.url.path;
      if (percorso == 'salute' || percorso == 'associa') {
        return interno(richiesta);
      }
      if (!modello.valido(richiesta.headers['authorization'])) {
        return _json({'errore': 'token mancante o sbagliato'}, 401);
      }
      return interno(richiesta);
    };
  }

  Future<Response> _salvaConfigurazione(Request richiesta) async {
    final corpo = await _corpo(richiesta);
    if (corpo == null) {
      return _json({'errore': 'configurazione non valida'}, 400);
    }
    final nuova = Configurazione.daTesto(
      jsonEncode(corpo),
      percorso: impostazioni.percorso,
    );
    if (!nuova.valida) {
      return _json({'errore': 'configurazione non valida'}, 400);
    }
    final prima = impostazioni.valore;
    try {
      await impostazioni.scrivi(nuova);
    } on Object catch (errore) {
      return _json({'errore': 'scrittura non riuscita: $errore'}, 500);
    }
    await dopoSalvataggio?.call(impostazioni.valore, prima);
    return _json(impostazioni.valore.versoJson());
  }

  /// Indirizzo e nome utente del bridge Hue, scritti dal tablet.
  ///
  /// Scrive **solo** la sezione `luci`: meteo, aspetto e griglia restano come
  /// sono. `dopoSalvataggio` rilegge lo stato dal bridge appena i valori
  /// cambiano, così il tablet vede subito se il collegamento funziona.
  Future<Response> _salvaBridge(Request richiesta) async {
    final corpo = await _corpo(richiesta);
    if (corpo == null) {
      return _json({'errore': 'dati del bridge non validi'}, 400);
    }
    final ip = corpo['ip']?.toString().trim() ?? '';
    final username = corpo['username']?.toString().trim() ?? '';
    if (ip.isEmpty || username.isEmpty) {
      return _json({'errore': 'ip e username sono obbligatori'}, 400);
    }
    final porta = corpo['porta'] is num ? (corpo['porta'] as num).round() : 80;
    if (porta < 1 || porta > 65535) {
      return _json({'errore': 'porta non valida'}, 400);
    }

    final prima = impostazioni.valore;
    final dati =
        jsonDecode(jsonEncode(prima.versoJson())) as Map<String, Object?>;
    final luciCorrenti = dati['luci'] is Map
        ? Map<String, Object?>.from(dati['luci']! as Map)
        : <String, Object?>{};
    luciCorrenti['bridge_ip'] = ip;
    luciCorrenti['bridge_porta'] = porta;
    luciCorrenti['bridge_username'] = username;
    luciCorrenti['gruppo_id'] = corpo['gruppo_id']?.toString().trim() ?? '';
    luciCorrenti['gruppo_nome'] = corpo['gruppo_nome']?.toString().trim() ?? '';
    dati['luci'] = luciCorrenti;

    try {
      await impostazioni.scrivi(
        Configurazione.daTesto(
          jsonEncode(dati),
          percorso: impostazioni.percorso,
        ),
      );
    } on Object catch (errore) {
      return _json({'errore': 'scrittura non riuscita: $errore'}, 500);
    }
    await dopoSalvataggio?.call(impostazioni.valore, prima);
    return _json({'ok': true, 'luci': impostazioni.valore.versoJson()['luci']});
  }

  Future<Response> _salvaGriglia(Request richiesta) async {
    final corpo = await _corpo(richiesta);
    if (corpo == null) return _json({'errore': 'griglia non valida'}, 400);
    final esito = validaGriglia(corpo);
    if (!esito.valida) {
      return _json({'errore': esito.errore}, 400);
    }
    final prima = impostazioni.valore;
    final versione = prima.intero('griglia', 'versione', 0) + 1;
    final nuova = {...esito.griglia!, 'versione': versione};
    final dati =
        jsonDecode(jsonEncode(prima.versoJson())) as Map<String, Object?>;
    dati['griglia'] = nuova;
    try {
      await impostazioni.scrivi(
        Configurazione.daTesto(
          jsonEncode(dati),
          percorso: impostazioni.percorso,
        ),
      );
    } on Object catch (errore) {
      return _json({'errore': 'scrittura non riuscita: $errore'}, 500);
    }
    await gestore.aggiorna(gestore.stato.copyWith(griglia: nuova));
    return _json(nuova);
  }

  Future<Response> _comandoLuci(
    Request richiesta, {
    String? id,
    bool gruppo = false,
  }) async {
    final modulo = luci;
    if (modulo == null) return _json({'errore': 'luci non disponibili'}, 503);
    final dati = await _corpo(richiesta);
    if (dati == null) return _json({'errore': 'corpo non valido'}, 400);

    final acceso = dati['acceso'] is bool ? dati['acceso']! as bool : null;
    final luminosita =
        dati['luminosita'] is num ? (dati['luminosita']! as num).round() : null;
    final colore = dati['colore'] is String ? dati['colore']! as String : null;
    // Il corpo del tablet: {luce:"4"}. Altrimenti comanda il gruppo.
    final luce = gruppo ? null : (id ?? dati['luce']?.toString());

    final bool partito;
    if (luce != null) {
      partito = await modulo.comandoLuce(
        luce,
        acceso: acceso,
        luminosita: luminosita,
        colore: colore,
      );
    } else {
      partito = await modulo.comandoGruppo(
        acceso: acceso,
        luminosita: luminosita,
        colore: colore,
      );
    }
    if (!partito) return _json({'errore': 'bridge non configurato'}, 503);
    return _json(gestore.stato.luci);
  }

  Future<Response> _comandoMusica(Request richiesta, String azione) async {
    final modulo = musica;
    if (modulo == null) return _json({'errore': 'musica non disponibile'}, 503);
    final dati = await _corpo(richiesta);
    if (dati == null) return _json({'errore': 'corpo non valido'}, 400);
    final partito = await modulo.comando(azione, id: dati['id']?.toString());
    if (!partito) return _json({'errore': 'musica spenta'}, 503);
    return _json(gestore.stato.musica);
  }

  Future<Response> _posizioneMusica(Request richiesta) async {
    final modulo = musica;
    if (modulo == null) return _json({'errore': 'musica non disponibile'}, 503);
    final dati = await _corpo(richiesta);
    if (dati == null) return _json({'errore': 'corpo non valido'}, 400);
    final partito = await modulo.posizione(
      dati['id']?.toString(),
      dati['posizione'] is num ? (dati['posizione']! as num).round() : null,
      inRiproduzione: dati['in_riproduzione'] is bool
          ? dati['in_riproduzione']! as bool
          : null,
    );
    if (!partito) return _json({'errore': 'musica spenta'}, 503);
    return _json(gestore.stato.musica);
  }

  Future<Response> _riceviFrame(Request richiesta) async {
    final modulo = videosorveglianza;
    if (modulo == null) {
      return _json({'errore': 'videosorveglianza non disponibile'}, 503);
    }
    final corpo = <int>[];
    await for (final pezzo in richiesta.read()) {
      corpo.addAll(pezzo);
      if (corpo.length > ModuloVideosorveglianza.massimoByte) break;
    }
    final codice = await modulo.riceviFrame(corpo);
    if (codice == 200) return _json({'ok': true});
    final messaggio = switch (codice) {
      400 => 'foto non valida',
      413 => 'foto troppo grande',
      _ => 'videosorveglianza spenta',
    };
    return _json({'errore': messaggio}, codice);
  }

  Future<Response> _impostaVideosorveglianza(Request richiesta) async {
    final modulo = videosorveglianza;
    if (modulo == null) {
      return _json({'errore': 'videosorveglianza non disponibile'}, 503);
    }
    final dati = await _corpo(richiesta);
    if (dati == null) return _json({'errore': 'corpo non valido'}, 400);
    final partito = await modulo.imposta(
      attiva: dati['attiva'] is bool ? dati['attiva']! as bool : null,
      inAttesa: dati['in_attesa'] is bool ? dati['in_attesa']! as bool : null,
    );
    if (!partito) return _json({'errore': 'videosorveglianza non attiva'}, 503);
    return _json(gestore.stato.videosorveglianza);
  }

  Future<Map<String, Object?>?> _corpo(Request richiesta) async {
    try {
      final testo = await richiesta.readAsString();
      if (testo.isEmpty) return <String, Object?>{};
      final letto = jsonDecode(testo);
      if (letto is! Map) return null;
      return letto.map((chiave, valore) => MapEntry('$chiave', valore));
    } on FormatException {
      return null;
    }
  }

  /// Manda un messaggio a tutti i client. Lo usano i comandi della musica.
  void manda(Map<String, Object?> messaggio) {
    final testo = jsonEncode(messaggio);
    for (final cliente in List<_Cliente>.of(_clienti)) {
      cliente.manda(testo);
    }
  }

  void _aggiungi(WebSocketChannel canale) {
    final cliente = _Cliente(canale);
    _clienti.add(cliente);
    _log('WebSocket collegato: ${_clienti.length} client');
    cliente.manda(jsonEncode(gestore.stato.versoJson(conTipo: true)));
    canale.stream.listen(
      (_) {},
      onError: (Object _) => _togli(cliente),
      onDone: () => _togli(cliente),
      cancelOnError: true,
    );
  }

  void _togli(_Cliente cliente) {
    cliente.chiudi();
    _clienti.remove(cliente);
    _log('WebSocket chiuso: ${_clienti.length} client');
  }

  void _diffondi(Stato stato) {
    final testo = jsonEncode(stato.versoJson(conTipo: true));
    for (final cliente in List<_Cliente>.of(_clienti)) {
      cliente.manda(testo);
    }
  }

  Future<void> chiudi() async {
    await _sottoscrizione.cancel();
    for (final cliente in List<_Cliente>.of(_clienti)) {
      cliente.chiudi();
      await cliente.canale.sink.close();
    }
    _clienti.clear();
    await gestore.chiudi();
  }
}

/// Un client WebSocket. Se resta indietro di 8 messaggi si salta il più
/// vecchio: un tablet spento non mangia la RAM del backend.
class _Cliente {
  _Cliente(this.canale);

  final WebSocketChannel canale;
  final List<String> _inAttesa = <String>[];
  bool _chiuso = false;

  void manda(String testo) {
    if (_chiuso) return;
    if (_inAttesa.length >= 8) {
      _inAttesa.removeAt(0);
    }
    _inAttesa.add(testo);
    if (_inAttesa.length == 1) {
      Timer.run(_svuota);
    }
  }

  void _svuota() {
    while (_inAttesa.isNotEmpty && !_chiuso) {
      try {
        canale.sink.add(_inAttesa.removeAt(0));
      } catch (_) {
        chiudi();
      }
    }
  }

  void chiudi() {
    _chiuso = true;
    _inAttesa.clear();
  }
}

Response _json(Object? corpo, [int stato = 200]) => Response(
      stato,
      body: jsonEncode(corpo),
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );

void _log(String messaggio) {
  final adesso = DateTime.now().toIso8601String().substring(11, 19);
  stdout.writeln('$adesso $messaggio');
}

Middleware _senzaCache() {
  return (Handler interno) {
    return (Request richiesta) async {
      final risposta = await interno(richiesta);
      if (risposta.headers.containsKey('cache-control')) return risposta;
      return risposta.change(headers: {'cache-control': 'no-store'});
    };
  };
}
