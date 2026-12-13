import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'stato.dart';

/// Luci Philips Hue, API v1, solo rete locale.
///
/// Il tablet e il telefono non parlano mai con il bridge: mandano i comandi
/// qui, e questo modulo traduce per il bridge.
class ModuloLuci {
  ModuloLuci({
    required this.gestore,
    required this.impostazioni,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final GestoreStato gestore;
  final Impostazioni impostazioni;
  final http.Client _client;

  Timer? _giro;
  Timer? _riprova;
  bool _inCorso = false;
  final List<_Comando> _coda = <_Comando>[];

  static const Duration _attesa = Duration(seconds: 2);

  bool get configurato {
    final config = impostazioni.valore;
    return config.testo('luci', 'bridge_ip', '').isNotEmpty &&
        config.testo('luci', 'bridge_username', '').isNotEmpty;
  }

  Future<void> avvia() async {
    if (!configurato) {
      _scrivi(_vuoto('non_configurato'));
    } else {
      _aggiornaLista();
      await leggiStato();
    }
    _pianificaGiro();
    _riprova =
        Timer.periodic(const Duration(seconds: 5), (_) => _riprovaCoda());
  }

  /// Dopo un salvataggio del bridge: se prima non era configurato, o se
  /// l'indirizzo è cambiato, lo stato va riallineato subito. Se esce vuoto,
  /// si dichiara `non_configurato`, mai `errore` con valori vecchi.
  Future<void> dopoConfigurazione() async {
    if (!configurato) {
      _scrivi(_vuoto('non_configurato'));
      return;
    }
    // Se il nome utente salvato non esiste sul bridge, il backend prova a
    // crearne uno vero: `POST /api` con il bridge che attende il pulsante
    // (link button) entro 30 secondi. Così dal tablet basta salvare un nome
    // qualsiasi dopo aver premuto il pulsante, e qui viene scritto il nome
    // reale restituito dal bridge.
    if (!await _utenteValido()) {
      await _creaUtente();
    }
    await _aggiornaLista(forza: true);
    await leggiStato();
  }

  /// Vero se il bridge accetta il nome utente configurato.
  Future<bool> _utenteValido() async {
    try {
      final risposta = await _client.get(_uri(['lights'])).timeout(_attesa);
      if (risposta.statusCode != 200) return false;
      final letto = jsonDecode(risposta.body);
      if (letto is List && letto.isNotEmpty && letto.first is Map) {
        return (letto.first as Map)['error'] == null;
      }
      return letto is Map;
    } on Object {
      return false;
    }
  }

  /// Chiede un nome utente nuovo al bridge e lo salva in configurazione.
  /// Funziona solo se il pulsante tondo sul bridge è stato premuto da poco.
  Future<void> _creaUtente() async {
    final config = impostazioni.valore;
    final ip = config.testo('luci', 'bridge_ip', '');
    final porta = config.intero('luci', 'bridge_porta', 80);
    if (ip.isEmpty) return;
    try {
      final risposta = await _client
          .post(
            Uri.parse('http://$ip:$porta/api'),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({'devicetype': 'lumenos#minipc'}),
          )
          .timeout(const Duration(seconds: 4));
      if (risposta.statusCode != 200) return;
      final letto = jsonDecode(risposta.body);
      if (letto is! List || letto.isEmpty || letto.first is! Map) return;
      final prima = letto.first as Map;
      final errore = prima['error'];
      if (errore != null) {
        final descrizione =
            errore is Map ? '${errore['description'] ?? errore}' : '$errore';
        _log(
            'Nome utente Hue non creato: $descrizione; premi il pulsante sul bridge e riprova entro 30 secondi.');
        return;
      }
      final successo = prima['success'];
      final username = successo is Map ? '${successo['username'] ?? ''}' : '';
      if (username.isEmpty) return;
      final dati =
          jsonDecode(jsonEncode(config.versoJson())) as Map<String, Object?>;
      final sezione = dati['luci'] is Map
          ? Map<String, Object?>.from(dati['luci']! as Map)
          : <String, Object?>{};
      sezione['bridge_username'] = username;
      dati['luci'] = sezione;
      await impostazioni.scrivi(
        Configurazione.daTesto(jsonEncode(dati),
            percorso: impostazioni.percorso),
      );
      _log('Nome utente Hue creato e salvato dal backend.');
    } on Object catch (e) {
      _log('Creazione nome utente Hue fallita: $e');
    }
  }

  /// Prende la mappa dal bridge e la salva in configurazione
  /// (sezione `luci`, campo `luci`: id e nome di ogni luce). Senza
  /// `forza` si usa la mappa gia' salvata, se c'e'; con `forza` si
  /// rilegge sempre: cosi' il collegamento e la prova vedono la
  /// mappa vera e completa del bridge.
  Future<void> _aggiornaLista({bool forza = false}) async {
    if (!configurato) return;
    if (!forza && _luciConfigurate().isNotEmpty) return;
    try {
      final risposta = await _client.get(_uri(['lights'])).timeout(_attesa);
      if (risposta.statusCode != 200) return;
      final letto = jsonDecode(risposta.body);
      if (letto is! Map) return;
      await _salvaMappa(letto.map((chiave, valore) => MapEntry('$chiave', valore)));
    } on Object catch (errore) {
      _log('Elenco luci non preso dal bridge: $errore');
    }
  }

  /// Scrive id e nome di ogni luce del bridge nella configurazione.
  Future<void> _salvaMappa(Map<String, Object?> letto) async {
      final nomi = <Object?>[
        for (final voce in letto.entries)
          {
            'id': '${voce.key}',
            'nome': '${(voce.value as Map?)?['name'] ?? 'Luce ${voce.key}'}'
          },
      ]..sort(
          (primo, secondo) =>
              int.tryParse('${(primo as Map)['id'] ?? 0}')!.compareTo(
            int.tryParse('${(secondo as Map)['id'] ?? 0}')!,
          ),
        );
      if (nomi.isEmpty) return;
      final dati = jsonDecode(jsonEncode(impostazioni.valore.versoJson()))
          as Map<String, Object?>;
      final sezione = dati['luci'] is Map
          ? Map<String, Object?>.from(dati['luci']! as Map)
          : <String, Object?>{};
      sezione['luci'] = nomi;
      dati['luci'] = sezione;
      await impostazioni.scrivi(
        Configurazione.daTesto(
          jsonEncode(dati),
          percorso: impostazioni.percorso,
        ),
      );
      _log('Mappa luci salvata dal bridge: ${nomi.length} luci.');
  }

  void ferma() {
    _giro?.cancel();
    _riprova?.cancel();
  }

  void _pianificaGiro() {
    _giro?.cancel();
    final secondi = impostazioni.valore.intero(
      'luci',
      'intervallo_stato_secondi',
      10,
    );
    _giro = Timer.periodic(
      Duration(seconds: secondi < 5 ? 5 : secondi),
      (_) => leggiStato(),
    );
  }

  /// Legge lo stato delle luci dal bridge. Un errore non ferma il servizio:
  /// lo stato diventa `errore` e si tengono gli ultimi valori.
  Future<void> leggiStato() async {
    if (!configurato || _inCorso) return;
    _inCorso = true;
    try {
      final risposta = await _client.get(_uri(['lights'])).timeout(_attesa);
      if (risposta.statusCode != 200) {
        throw http.ClientException('stato ${risposta.statusCode}');
      }
      final letto = jsonDecode(risposta.body);
      if (letto is! Map) throw const FormatException('risposta non valida');
      _leggi(letto.map((chiave, valore) => MapEntry('$chiave', valore)));
    } catch (errore) {
      _log('Luci non lette: $errore');
      final attuale = _attuale();
      _scrivi(attuale.copia(stato: 'errore'));
    } finally {
      _inCorso = false;
    }
  }

  void _leggi(Map<String, Object?> luci) {
    final singole = <_Luce>[];
    final configurate = _luciConfigurate();
    final id = configurate.isEmpty
        ? luci.keys.toList(growable: false)
        : configurate.map((luce) => luce.id).toList(growable: false);
    for (final identificativo in id) {
      final luce = luci[identificativo];
      if (luce is! Map) continue;
      final stato = luce['state'];
      if (stato is! Map<Object?, Object?>) continue;
      final acceso = stato['on'] == true;
      final bri = stato['bri'];
      final nome = _nomeLuce(identificativo);
      singole.add(
        _Luce(
          id: identificativo,
          nome: nome,
          acceso: acceso,
          luminosita: acceso && bri is num ? _percentuale(bri.round()) : 0,
          colore: _colore(stato),
        ),
      );
    }
    _scrivi(
      _Luci(
        acceso: singole.any((luce) => luce.acceso),
        luminosita: _luminositaGruppo(singole),
        stato: 'ok',
        singole: singole,
      ),
    );
  }

  /// Comando al gruppo: la stessa luminosità su tutte e tre.
  /// Vero se il comando è partito; falso se il bridge non è configurato.
  Future<bool> comandoGruppo({
    bool? acceso,
    int? luminosita,
    String? colore,
  }) async {
    if (!configurato) return false;
    final attuale = _attuale();
    final nuovoAcceso = acceso ?? attuale.acceso;
    final nuovaLuminosita = (luminosita ?? attuale.luminosita).clamp(0, 100);
    final nuovoColore = (colore != null && _colori.containsKey(colore))
        ? colore
        : attuale.singole.isEmpty
            ? null
            : attuale.singole.first.colore;
    final singole = attuale.singole
        .map(
          (luce) => luce.copia(
            acceso: nuovoAcceso,
            luminosita: nuovoAcceso ? nuovaLuminosita : luce.luminosita,
            colore: nuovoColore ?? luce.colore,
          ),
        )
        .toList(growable: false);
    _scrivi(
      attuale.copia(
        acceso: nuovoAcceso,
        luminosita: nuovaLuminosita,
        stato: 'ok',
        singole: singole,
      ),
    );
    final gruppo = impostazioni.valore.testo('luci', 'gruppo_id', '');
    if (gruppo.isNotEmpty) {
      await _invia(
        ['groups', gruppo, 'action'],
        _corpoComando(nuovoAcceso, nuovaLuminosita, nuovoColore),
      );
    } else {
      // Senza gruppo scritto si comanda luce per luce. Se la singole e'
      // vuota si rilegge la mappa dal bridge e si riprova.
      if (singole.isEmpty) {
        await _aggiornaLista(forza: true);
        await leggiStato();
      }
      final daComandare = singole.isNotEmpty ? singole : _attuale().singole;
      for (final luce in daComandare) {
        await _invia(
          ['lights', luce.id, 'state'],
          _corpoComando(nuovoAcceso, nuovaLuminosita, nuovoColore),
        );
      }
    }
    return true;
  }

  /// Comando a una luce sola.
  Future<bool> comandoLuce(
    String id, {
    bool? acceso,
    int? luminosita,
    String? colore,
  }) async {
    if (!configurato) return false;
    final attuale = _attuale();
    final singole = attuale.singole.map((luce) {
      if (luce.id != id) return luce;
      final nuovoAcceso = acceso ?? luce.acceso;
      return luce.copia(
        acceso: nuovoAcceso,
        luminosita: (luminosita ?? luce.luminosita).clamp(0, 100),
        colore: (colore != null && _colori.containsKey(colore))
            ? colore
            : luce.colore,
      );
    }).toList(growable: false);
    _scrivi(
      attuale.copia(
        acceso: singole.any((luce) => luce.acceso),
        luminosita: _luminositaGruppo(singole),
        stato: 'ok',
        singole: singole,
      ),
    );
    // Anche se la luce non è ancora nello stato, il comando parte: il bridge
    // sa quale luce è.
    final trovate = singole.where((luce) => luce.id == id);
    final accesoVero =
        trovate.isNotEmpty ? trovate.first.acceso : (acceso ?? true);
    final luminositaVera = trovate.isNotEmpty
        ? trovate.first.luminosita
        : (luminosita ?? 100).clamp(0, 100);
    final coloreVero = trovate.isNotEmpty
        ? trovate.first.colore
        : (colore != null && _colori.containsKey(colore) ? colore : 'caldo');
    await _invia(
      ['lights', id, 'state'],
      _corpoComando(accesoVero, luminositaVera, coloreVero),
    );
    return true;
  }

  /// Il corpo di un comando Hue: on/off, luminosità e, se c'è, il colore.
  /// `caldo` è la temperatura di colore 2700 K (`ct` 370) senza saturazione:
  /// così il comando non cambia la tinta di una luce che ne ha già una.
  Map<String, Object?> _corpoComando(
    bool acceso,
    int luminosita,
    String? colore,
  ) {
    final corpo = <String, Object?>{
      'on': acceso,
      if (acceso) 'bri': _daPercentuale(luminosita),
    };
    if (acceso && colore != null && _colori.containsKey(colore)) {
      final (hue, sat, ct) = _colori[colore]!;
      if (colore == 'caldo') {
        corpo['ct'] = ct;
        corpo['sat'] = 0;
      } else if (colore == 'bianco') {
        corpo['ct'] = ct;
        corpo['sat'] = 0;
      } else {
        corpo['hue'] = hue;
        corpo['sat'] = sat;
      }
    }
    return corpo;
  }

  /// Prova del collegamento: rilegge la mappa, comanda le luci una alla
  /// volta (mai sul gruppo Hue) e le riporta com'erano. Vero se il bridge
  /// risponde e la mappa e' stata salvata.
  Future<bool> prova() async {
    if (!configurato) return false;
    await _aggiornaLista(forza: true);
    final mappa = _luciConfigurate();
    await leggiStato();
    // Se il bridge non risponde, lo stato resta 'errore': la prova e' falsata.
    if (_attuale().stato != 'ok' || mappa.isEmpty) return false;
    final prima = <String, _Luce>{for (final l in _attuale().singole) l.id: l};
    try {
      for (final luce in mappa) {
        final eraAccesa = prima[luce.id]?.acceso ?? false;
        await _invia(['lights', luce.id, 'state'], {'on': !eraAccesa});
      }
      await Future<void>.delayed(const Duration(milliseconds: 700));
      for (final luce in mappa) {
        final eraAccesa = prima[luce.id]?.acceso ?? false;
        await _invia(['lights', luce.id, 'state'], {'on': eraAccesa});
      }
    } catch (errore) {
      _log('Prova del bridge fallita: $errore');
      return false;
    }
    await leggiStato();
    return _attuale().stato == 'ok';
  }

  Future<void> _invia(
    List<String> percorso,
    Map<String, Object?> corpo, {
    int tentativi = 0,
  }) async {
    try {
      final risposta = await _client
          .put(
            _uri(percorso),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode(corpo),
          )
          .timeout(_attesa);
      if (risposta.statusCode != 200) {
        throw http.ClientException('stato ${risposta.statusCode}');
      }
      final letto = jsonDecode(risposta.body);
      if (letto is List && letto.isNotEmpty && letto.first is Map) {
        final prima = (letto.first as Map)['error'];
        if (prima != null) throw http.ClientException('$prima');
      }
    } on Object catch (errore) {
      _log('Comando non arrivato al bridge: $errore');
      if (_coda.length < 20) {
        _coda.add(_Comando(percorso, corpo)..tentativi = tentativi);
      }
    }
  }

  void _riprovaCoda() {
    if (_coda.isEmpty || !configurato) return;
    final adesso = List<_Comando>.of(_coda);
    _coda.clear();
    for (final comando in adesso) {
      if (comando.tentativi >= 3) {
        _log('Comando perso dopo 3 tentativi: ${comando.percorso.join('/')}');
        continue;
      }
      _invia(
        comando.percorso,
        comando.corpo,
        tentativi: comando.tentativi + 1,
      );
    }
  }

  Uri _uri(List<String> pezzi) {
    final config = impostazioni.valore;
    final ip = config.testo('luci', 'bridge_ip', '');
    final utente = config.testo('luci', 'bridge_username', '');
    final porta = config.intero('luci', 'bridge_porta', 80);
    return Uri.parse('http://$ip:$porta/api/$utente/${pezzi.join('/')}');
  }

  List<({String id, String nome})> _luciConfigurate() {
    final elenco = impostazioni.valore.elenco('luci', 'luci');
    final risultato = <({String id, String nome})>[];
    for (final voce in elenco) {
      if (voce is! Map) continue;
      final id = voce['id'];
      if (id == null) continue;
      final nome = voce['nome'];
      risultato.add((
        id: '$id',
        nome: nome is String && nome.isNotEmpty ? nome : 'Luce $id',
      ));
    }
    return risultato;
  }

  String _nomeLuce(String id) {
    for (final luce in _luciConfigurate()) {
      if (luce.id == id) return luce.nome;
    }
    return 'Luce $id';
  }

  _Luci _attuale() {
    final luci = gestore.stato.luci;
    final singole = luci['singole'];
    return _Luci(
      acceso: luci['acceso'] == true,
      luminosita:
          luci['luminosita'] is num ? (luci['luminosita']! as num).round() : 0,
      stato: luci['stato'] is String ? luci['stato']! as String : 'errore',
      singole: singole is List
          ? singole
              .whereType<Map<Object?, Object?>>()
              .map(
                (voce) => _Luce(
                  id: '${voce['id']}',
                  nome: '${voce['nome'] ?? 'Luce'}',
                  acceso: voce['acceso'] == true,
                  luminosita: voce['luminosita'] is num
                      ? (voce['luminosita']! as num).round()
                      : 0,
                  colore: '${voce['colore'] ?? 'caldo'}',
                ),
              )
              .toList(growable: false)
          : const <_Luce>[],
    );
  }

  void _scrivi(_Luci luci) {
    gestore.aggiorna(
      gestore.stato.copyWith(
        luci: {
          'acceso': luci.acceso,
          'luminosita': luci.luminosita,
          'stato': luci.stato,
          'singole': luci.singole
              .map(
                (luce) => {
                  'id': luce.id,
                  'nome': luce.nome,
                  'acceso': luce.acceso,
                  'luminosita': luce.luminosita,
                  'colore': luce.colore,
                },
              )
              .toList(growable: false),
        },
      ),
    );
  }

  _Luci _vuoto(String stato) => _Luci(
        acceso: false,
        luminosita: 0,
        stato: stato,
        singole: const <_Luce>[],
      );
}

/// I sei nomi di colore del tablet, tradotti in valori Hue v1.
/// `caldo` = 2700 K, `bianco` = 5000 K circa, il resto è tinta_rgb.
const Map<String, (int, int, int)> _colori = {
  'caldo': (0, 0, 370),
  'bianco': (0, 0, 200),
  'arancio': (7840, 254, 0),
  'blu': (46920, 254, 0),
  'rosa': (56100, 254, 0),
  'verde': (25500, 254, 0),
};

int _daPercentuale(int percentuale) {
  if (percentuale <= 0) return 1;
  return (1 + percentuale * 253 / 100).round();
}

int _percentuale(int bri) {
  if (bri <= 1) return 0;
  final valore = ((bri - 1) * 100 / 253).round();
  return valore.clamp(0, 100);
}

int _luminositaGruppo(List<_Luce> singole) {
  final accese = singole.where((luce) => luce.acceso).toList(growable: false);
  if (accese.isEmpty) return 0;
  final somma = accese.fold<int>(0, (totale, luce) => totale + luce.luminosita);
  return (somma / accese.length).round();
}

/// Il nome del colore che il tablet sa disegnare.
String _colore(Map<Object?, Object?> stato) {
  final saturazione = stato['sat'];
  final ct = stato['ct'];
  final sat = saturazione is num ? saturazione.round() : 0;
  if (sat < 30) {
    if (ct is num && ct >= 4000) return 'bianco';
    return 'caldo';
  }
  final hue = stato['hue'];
  if (hue is! num) return 'caldo';
  final gradi = hue * 360 / 65535;
  if (gradi >= 15 && gradi < 50) return 'arancio';
  if (gradi >= 50 && gradi < 160) return 'verde';
  if (gradi >= 160 && gradi < 260) return 'blu';
  if (gradi >= 260 && gradi < 330) return 'rosa';
  return 'caldo';
}

class _Luce {
  const _Luce({
    required this.id,
    required this.nome,
    required this.acceso,
    required this.luminosita,
    this.colore = 'caldo',
  });

  final String id;
  final String nome;
  final bool acceso;
  final int luminosita;
  final String colore;

  _Luce copia({bool? acceso, int? luminosita, String? colore}) => _Luce(
        id: id,
        nome: nome,
        acceso: acceso ?? this.acceso,
        luminosita: luminosita ?? this.luminosita,
        colore: colore ?? this.colore,
      );
}

class _Luci {
  const _Luci({
    required this.acceso,
    required this.luminosita,
    required this.stato,
    required this.singole,
  });

  final bool acceso;
  final int luminosita;
  final String stato;
  final List<_Luce> singole;

  _Luci copia({
    bool? acceso,
    int? luminosita,
    String? stato,
    List<_Luce>? singole,
  }) =>
      _Luci(
        acceso: acceso ?? this.acceso,
        luminosita: luminosita ?? this.luminosita,
        stato: stato ?? this.stato,
        singole: singole ?? this.singole,
      );
}

class _Comando {
  _Comando(this.percorso, this.corpo);

  final List<String> percorso;
  final Map<String, Object?> corpo;
  int tentativi = 0;
}

void _log(String messaggio) {
  final adesso = DateTime.now().toIso8601String().substring(11, 19);
  stdout.writeln('$adesso $messaggio');
}
