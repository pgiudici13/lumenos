import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumenos/config.dart';
import 'package:lumenos/modulo_meteo.dart';
import 'package:lumenos/stato.dart';
import 'package:test/test.dart';

const String _rispostaValida = '''
{
  "current": {
    "temperature_2m": 7.4,
    "apparent_temperature": 5.1,
    "relative_humidity_2m": 82,
    "precipitation": 0.0,
    "surface_pressure": 1012.3,
    "weather_code": 2,
    "wind_speed_10m": 6.2
  },
  "daily": {
    "temperature_2m_min": [3.1],
    "temperature_2m_max": [9.8],
    "sunrise": ["2026-12-12T07:45"],
    "sunset": ["2026-12-12T16:41"]
  }
}
''';

void main() {
  late Directory cache;
  late GestoreStato gestore;

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('lumenos-meteo');
    gestore = GestoreStato(iniziale: Stato.vuoto(), salva: (_) async {});
  });

  tearDown(() async {
    await cache.delete(recursive: true);
  });

  Impostazioni impostazioniCon({double? lat, double? lon}) => Impostazioni(
    Configurazione.daTesto(
      jsonEncode({
        'meteo': {
          'latitudine': lat,
          'longitudine': lon,
          'luogo': 'Pavia',
        },
      }),
    ),
    '',
  );

  ModuloMeteo modulo(http.Client client, {double? lat = 45.18, double? lon = 9.15}) {
    return ModuloMeteo(
      gestore: gestore,
      impostazioni: impostazioniCon(lat: lat, lon: lon),
      cartellaCache: cache,
      client: client,
      adesso: () => DateTime.utc(2026, 12, 12, 21, 30),
    );
  }

  test('una risposta valida riempie lo stato', () async {
    final meteo = modulo(
      MockClient((richiesta) async {
        expect(richiesta.url.host, 'api.open-meteo.com');
        expect(richiesta.url.queryParameters['latitude'], '45.18');
        expect(richiesta.url.queryParameters['timezone'], 'Europe/Rome');
        return http.Response(_rispostaValida, 200);
      }),
    );
    addTearDown(meteo.ferma);

    await meteo.aggiorna();

    final stato = gestore.stato.meteo;
    expect(stato['stato'], 'ok');
    expect(stato['temperatura'], 7.4);
    expect(stato['percepita'], 5.1);
    expect(stato['min'], 3.1);
    expect(stato['max'], 9.8);
    expect(stato['umidita'], 82);
    expect(stato['vento'], 6.2);
    expect(stato['icona'], 'poco_nuvoloso');
    expect(stato['alba'], '07:45');
    expect(stato['tramonto'], '16:41');
    expect(stato['aggiornato'], '22:30');
    expect(gestore.stato.seq, 1);
  });

  test('senza coordinate non si chiama nessuno', () async {
    var chiamate = 0;
    final meteo = modulo(
      MockClient((richiesta) async {
        chiamate++;
        return http.Response(_rispostaValida, 200);
      }),
      lat: null,
      lon: null,
    );
    addTearDown(meteo.ferma);

    await meteo.aggiorna();

    expect(chiamate, 0);
    expect(gestore.stato.meteo['stato'], 'non_configurato');
    expect(gestore.stato.meteo['valido'], isFalse);
  });

  test('un errore tiene i dati vecchi', () async {
    var chiamata = 0;
    final meteo = modulo(
      MockClient((richiesta) async {
        chiamata++;
        if (chiamata == 1) return http.Response(_rispostaValida, 200);
        return http.Response('{}', 500);
      }),
    );
    addTearDown(meteo.ferma);

    await meteo.aggiorna();
    expect(gestore.stato.meteo['temperatura'], 7.4);

    await meteo.aggiorna();
    expect(gestore.stato.meteo['stato'], 'errore');
    expect(gestore.stato.meteo['temperatura'], 7.4);
  });

  test('la cache si rilegge dopo un riavvio', () async {
    final primo = modulo(
      MockClient((richiesta) async {
        return http.Response(_rispostaValida, 200);
      }),
    );
    addTearDown(primo.ferma);
    await primo.aggiorna();
    expect(File('${cache.path}/meteo.json').existsSync(), isTrue);

    final gestore2 = GestoreStato(iniziale: Stato.vuoto(), salva: (_) async {});
    final secondo = ModuloMeteo(
      gestore: gestore2,
      impostazioni: impostazioniCon(lat: null, lon: null),
      cartellaCache: cache,
      client: MockClient((richiesta) async {
        return http.Response('{}', 500);
      }),
    );
    addTearDown(secondo.ferma);

    await secondo.avvia();
    expect(gestore2.stato.meteo['temperatura'], 7.4);
  });

  test('i codici WMO diventano otto nomi', () {
    expect(nomeCondizione(0), 'sereno');
    expect(nomeCondizione(2), 'poco_nuvoloso');
    expect(nomeCondizione(3), 'nuvoloso');
    expect(nomeCondizione(45), 'nebbia');
    expect(nomeCondizione(61), 'pioggia');
    expect(nomeCondizione(81), 'rovesci');
    expect(nomeCondizione(75), 'neve');
    expect(nomeCondizione(96), 'temporale');
  });
}
