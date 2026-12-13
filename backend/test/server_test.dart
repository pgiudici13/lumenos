import 'dart:convert';
import 'dart:io';

import 'package:lumenos/config.dart';
import 'package:lumenos/server.dart';
import 'package:lumenos/stato.dart';
import 'package:lumenos/token.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late GestoreStato gestore;
  late Impostazioni impostazioni;
  late ServerLumen server;

  setUp(() {
    gestore = GestoreStato(iniziale: Stato.vuoto(), salva: (_) async {});
    impostazioni = Impostazioni(Configurazione.daTesto('{}'), '');
    server = ServerLumen(gestore: gestore, impostazioni: impostazioni);
  });

  tearDown(() async {
    await server.chiudi();
  });

  Future<Response> chiama(String metodo, String percorso, {String? corpo}) {
    return Future.value(
      server.handler(
        Request(
          metodo,
          Uri.parse('http://locale$percorso'),
          body: corpo,
        ),
      ),
    );
  }

  test('salute è libera e riconoscibile', () async {
    final risposta = await chiama('GET', '/salute');
    expect(risposta.statusCode, 200);
    final corpo = jsonDecode(await risposta.readAsString());
    expect(corpo, {'app': 'lumenos', 'versione': 1});
  });

  test('lo stato si legge anche a pezzi', () async {
    final tutto = jsonDecode(
      await (await chiama('GET', '/stato')).readAsString(),
    );
    expect(tutto['seq'], 0);
    expect(tutto['ora'], '');
    expect(tutto['griglia'], {'versione': 0, 'slot': <Object?>[]});

    final aspetto = jsonDecode(
      await (await chiama('GET', '/stato/aspetto')).readAsString(),
    );
    expect(aspetto['luminosita'], 70);

    final orologioHome = jsonDecode(
      await (await chiama('GET', '/stato/orologio_home')).readAsString(),
    );
    expect(orologioHome['dimensione'], 176);
  });

  test('GET /config restituisce la configurazione unita alle riserve', () async {
    final risposta = await chiama('GET', '/config');
    final corpo = jsonDecode(await risposta.readAsString());
    expect(corpo['meteo']['luogo'], 'Pavia');
    expect(corpo['musica']['attiva'], isFalse);
  });

  test('PUT /config con testo rotto dà 400 e non cambia niente', () async {
    final risposta = await chiama('PUT', '/config', corpo: 'non json');
    expect(risposta.statusCode, 400);
    expect(impostazioni.valore.testo('meteo', 'luogo', ''), 'Pavia');
  });

  test('PUT /config valida cambia la configurazione', () async {
    final risposta = await chiama(
      'PUT',
      '/config',
      corpo: '{"meteo":{"luogo":"Milano","latitudine":45.4}}',
    );
    expect(risposta.statusCode, 200);
    expect(impostazioni.valore.testo('meteo', 'luogo', ''), 'Milano');
    expect(impostazioni.valore.numero('meteo', 'latitudine'), 45.4);
    // I campi non inviati restano.
    expect(impostazioni.valore.intero('meteo', 'intervallo_minuti', 0), 12);
  });

  test('PUT /luci/bridge scrive solo la sezione luci', () async {
    final risposta = await chiama(
      'PUT',
      '/luci/bridge',
      corpo: jsonEncode({
        'ip': '192.168.1.50',
        'porta': 80,
        'username': 'abc',
        'gruppo_id': '3',
        'gruppo_nome': 'Soggiorno',
      }),
    );
    expect(risposta.statusCode, 200);
    expect(impostazioni.valore.testo('luci', 'bridge_ip', ''), '192.168.1.50');
    expect(impostazioni.valore.testo('luci', 'bridge_username', ''), 'abc');
    expect(impostazioni.valore.testo('luci', 'gruppo_id', ''), '3');
    // Il resto della configurazione non si tocca.
    expect(impostazioni.valore.testo('meteo', 'luogo', ''), 'Pavia');
  });

  test('PUT /luci/bridge vuole indirizzo e nome utente', () async {
    final vuota = await chiama(
      'PUT',
      '/luci/bridge',
      corpo: jsonEncode({'ip': '', 'username': ''}),
    );
    expect(vuota.statusCode, 400);

    final rotta = await chiama('PUT', '/luci/bridge', corpo: 'non json');
    expect(rotta.statusCode, 400);
  });

  test('una rotta sconosciuta dà 404', () async {
    final risposta = await chiama('GET', '/altro');
    expect(risposta.statusCode, 404);
  });

  test('PUT /griglia valida: versione più uno e stato aggiornato', () async {
    final risposta = await chiama(
      'PUT',
      '/griglia',
      corpo: jsonEncode({
        'slot': [
          {'slot': 1, 'widget': 'orario', 'dimensione': '2x1'},
          {'slot': 3, 'widget': 'luci', 'dimensione': '2x2'},
        ],
      }),
    );
    expect(risposta.statusCode, 200);
    expect(gestore.stato.griglia['versione'], 1);
    expect(impostazioni.valore.intero('griglia', 'versione', 0), 1);
  });

  test('PUT /griglia con sovrapposizione: 400 e niente cambia', () async {
    final risposta = await chiama(
      'PUT',
      '/griglia',
      corpo: jsonEncode({
        'slot': [
          {'slot': 1, 'widget': 'orario', 'dimensione': '2x1'},
          {'slot': 2, 'widget': 'meteo', 'dimensione': '1x1'},
        ],
      }),
    );
    expect(risposta.statusCode, 400);
    expect(gestore.stato.griglia['versione'], 0);
  });

  group('token', () {
    late Directory base;
    late ServerLumen conToken;

    setUp(() async {
      base = await Directory.systemTemp.createTemp('lumenos-server-token');
      conToken = ServerLumen(
        gestore: gestore,
        impostazioni: impostazioni,
        token: await Token.carica(File('${base.path}/segreto.txt')),
        richiedeToken: true,
      );
    });

    tearDown(() async {
      await conToken.chiudi();
      await base.delete(recursive: true);
    });

    Future<Response> chiedi(String percorso, {String? token}) {
      return Future.value(
        conToken.handler(
          Request(
            'GET',
            Uri.parse('http://locale$percorso'),
            headers: token == null ? null : {'authorization': 'Bearer $token'},
          ),
        ),
      );
    }

    test('salute resta libera', () async {
      expect((await chiedi('/salute')).statusCode, 200);
    });

    test('senza token: 401', () async {
      expect((await chiedi('/stato')).statusCode, 401);
    });

    test('token sbagliato: 401', () async {
      expect((await chiedi('/stato', token: 'sbagliato')).statusCode, 401);
    });

    test('token giusto: 200', () async {
      final buono = (await File('${base.path}/segreto.txt').readAsString()).trim();
      expect((await chiedi('/stato', token: buono)).statusCode, 200);
    });
  });
}
