import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumenos/config.dart';
import 'package:lumenos/modulo_luci.dart';
import 'package:lumenos/server.dart';
import 'package:lumenos/stato.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

const String _luci = '''
{
  "4": {"state": {"on": true, "bri": 102, "hue": 10000, "sat": 200}},
  "5": {"state": {"on": false, "bri": 0}},
  "6": {"state": {"on": true, "bri": 254, "hue": 47000, "sat": 200}}
}
''';

const String _configLuci = '''
{"luci": {
  "bridge_ip": "192.168.99.42",
  "bridge_username": "chiave",
  "gruppo_id": "3",
  "luci": [
    {"id": "4", "nome": "Sinistra"},
    {"id": "5", "nome": "Centro"},
    {"id": "6", "nome": "Destra"}
  ]
}}
''';

void main() {
  late GestoreStato gestore;

  setUp(() {
    gestore = GestoreStato(iniziale: Stato.vuoto(), salva: (_) async {});
  });

  Impostazioni impostazioni([String testo = _configLuci]) =>
      Impostazioni(Configurazione.daTesto(testo), '');

  test('legge le tre luci dal bridge', () async {
    final modulo = ModuloLuci(
      gestore: gestore,
      impostazioni: impostazioni(),
      client: MockClient((richiesta) async {
        expect(
          richiesta.url.toString(),
          'http://192.168.99.42/api/chiave/lights',
        );
        return http.Response(_luci, 200);
      }),
    );

    await modulo.leggiStato();

    final stato = gestore.stato.luci;
    expect(stato['stato'], 'ok');
    expect(stato['acceso'], isTrue);
    expect(stato['luminosita'], 70); // media di 40 e 100
    final singole = stato['singole']! as List<Object?>;
    expect(singole, hasLength(3));
    final prima = singole.first! as Map<String, Object?>;
    expect(prima['id'], '4');
    expect(prima['nome'], 'Sinistra');
    expect(prima['acceso'], isTrue);
    expect(prima['luminosita'], 40);
    expect(prima['colore'], 'verde');
  });

  test('comando al gruppo: bri giusto e stato aggiornato subito', () async {
    Map<String, Object?>? inviato;
    String? percorso;
    final modulo = ModuloLuci(
      gestore: gestore,
      impostazioni: impostazioni(),
      client: MockClient((richiesta) async {
        if (richiesta.method == 'PUT') {
          percorso = richiesta.url.path;
          inviato = jsonDecode(richiesta.body) as Map<String, Object?>;
          return http.Response('[{"success":{}}]', 200);
        }
        return http.Response(_luci, 200);
      }),
    );

    final partito = await modulo.comandoGruppo(acceso: true, luminosita: 40);

    expect(partito, isTrue);
    expect(percorso, '/api/chiave/groups/3/action');
    expect(inviato, {'on': true, 'bri': 102});
    expect(gestore.stato.luci['luminosita'], 40);
    expect(gestore.stato.luci['acceso'], isTrue);
  });

  test('luce spenta: niente bri nel comando', () async {
    Map<String, Object?>? inviato;
    final modulo = ModuloLuci(
      gestore: gestore,
      impostazioni: impostazioni(),
      client: MockClient((richiesta) async {
        if (richiesta.method == 'PUT') {
          inviato = jsonDecode(richiesta.body) as Map<String, Object?>;
          return http.Response('[{"success":{}}]', 200);
        }
        return http.Response(_luci, 200);
      }),
    );

    await modulo.comandoLuce('4', acceso: false);

    expect(inviato, {'on': false});
  });

  test('errore del bridge: stato errore, nessun crash', () async {
    final modulo = ModuloLuci(
      gestore: gestore,
      impostazioni: impostazioni(),
      client: MockClient((richiesta) async {
        return http.Response('{}', 500);
      }),
    );

    await modulo.leggiStato();

    expect(gestore.stato.luci['stato'], 'errore');
  });

  test('senza bridge configurato non parte nessuna richiesta', () async {
    var chiamate = 0;
    final modulo = ModuloLuci(
      gestore: gestore,
      impostazioni: impostazioni('{"luci":{"bridge_ip":""}}'),
      client: MockClient((richiesta) async {
        chiamate++;
        return http.Response(_luci, 200);
      }),
    );

    expect(modulo.configurato, isFalse);
    expect(await modulo.comandoGruppo(acceso: true), isFalse);
    await modulo.leggiStato();
    expect(chiamate, 0);
  });

  test('prova: comanda luce per luce, mai sul gruppo', () async {
    final percorsi = <String>[];
    final modulo = ModuloLuci(
      gestore: gestore,
      impostazioni: impostazioni(),
      client: MockClient((richiesta) async {
        percorsi.add(richiesta.url.path);
        if (richiesta.method == 'PUT') {
          return http.Response('[{"success":{}}]', 200);
        }
        return http.Response(_luci, 200);
      }),
    );

    expect(await modulo.prova(), isTrue);
    expect(
      percorsi.where((percorso) => percorso.contains('/groups/')),
      isEmpty,
      reason: 'la prova non deve mai usare il gruppo Hue',
    );
    expect(
      percorsi.where((percorso) => percorso.endsWith('/state')),
      hasLength(6),
    );
    expect(gestore.stato.luci['stato'], 'ok');
  });

  test('prova con bridge irraggiungibile: falsa, nessun comando', () async {
    final percorsi = <String>[];
    final modulo = ModuloLuci(
      gestore: gestore,
      impostazioni: impostazioni(),
      client: MockClient((richiesta) async {
        percorsi.add(richiesta.url.path);
        return http.Response('{}', 500);
      }),
    );

    expect(await modulo.prova(), isFalse);
    expect(
      percorsi.where((percorso) => percorso.endsWith('/state')),
      isEmpty,
    );
  });

  test('rotta POST /luci/prova: senza bridge da 503 e non 400', () async {
    final modulo = ModuloLuci(
      gestore: gestore,
      impostazioni: impostazioni('{"luci":{"bridge_ip":""}}'),
      client: MockClient((richiesta) async => http.Response('{}', 500)),
    );
    final server = ServerLumen(
      gestore: gestore,
      impostazioni: modulo.impostazioni,
      luci: modulo,
    );
    final risposta = await server.handler(
      Request('POST', Uri.parse('http://locale/luci/prova')),
    );
    expect(risposta.statusCode, 503);
    final corpo = jsonDecode(await risposta.readAsString());
    expect(corpo['errore'], 'bridge non raggiungibile');
    await server.chiudi();
  });
}
