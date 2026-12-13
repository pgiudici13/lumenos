import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'modulo_orologio.dart';
import 'stato.dart';

/// Nomi fissi delle condizioni. L'icona la disegna il tablet.
const Map<String, String> _nomiCondizioni = {
  'sereno': 'sereno',
  'poco_nuvoloso': 'poco_nuvoloso',
  'nuvoloso': 'nuvoloso',
  'nebbia': 'nebbia',
  'pioggia': 'pioggia',
  'rovesci': 'rovesci',
  'neve': 'neve',
  'temporale': 'temporale',
};

/// `weather_code` WMO → uno degli otto nomi.
String nomeCondizione(int codice) {
  if (codice == 0) return _nomiCondizioni['sereno']!;
  if (codice == 1 || codice == 2) return _nomiCondizioni['poco_nuvoloso']!;
  if (codice == 3) return _nomiCondizioni['nuvoloso']!;
  if (codice == 45 || codice == 48) return _nomiCondizioni['nebbia']!;
  if (codice >= 95) return _nomiCondizioni['temporale']!;
  if (codice == 51 ||
      codice == 53 ||
      codice == 55 ||
      codice == 56 ||
      codice == 57 ||
      codice == 61 ||
      codice == 63 ||
      codice == 65 ||
      codice == 66 ||
      codice == 67) {
    return _nomiCondizioni['pioggia']!;
  }
  if (codice == 80 || codice == 81 || codice == 82) {
    return _nomiCondizioni['rovesci']!;
  }
  if (codice == 71 ||
      codice == 73 ||
      codice == 75 ||
      codice == 77 ||
      codice == 85 ||
      codice == 86) {
    return _nomiCondizioni['neve']!;
  }
  return _nomiCondizioni['nuvoloso']!;
}

/// Meteo da Open-Meteo. Nessuna chiave, una sola richiesta in corso.
///
/// Se la richiesta fallisce si tengono i dati vecchi e si riprova dopo 2, poi
/// 5, poi 15 minuti. Il tablet non parla mai con Open-Meteo.
class ModuloMeteo {
  ModuloMeteo({
    required this.gestore,
    required this.impostazioni,
    required this.cartellaCache,
    http.Client? client,
    DateTime Function()? adesso,
  }) : _client = client ?? http.Client(),
       _adesso = adesso ?? DateTime.now;

  final GestoreStato gestore;
  final Impostazioni impostazioni;
  final Directory cartellaCache;
  final http.Client _client;
  final DateTime Function() _adesso;

  Timer? _timer;
  bool _inCorso = false;
  int _errori = 0;

  static const List<Duration> _ritardi = [
    Duration(minutes: 2),
    Duration(minutes: 5),
    Duration(minutes: 15),
  ];

  File get _cache => File('${cartellaCache.path}/meteo.json');

  Future<void> avvia() async {
    await _leggiCache();
    await aggiorna();
  }

  void ferma() {
    _timer?.cancel();
  }

  /// Una richiesta alla volta: se il timer scatta durante una richiesta, si
  /// salta il giro.
  Future<void> aggiorna({bool forzato = false}) async {
    _timer?.cancel();
    if (_inCorso) return;

    final latitudine = impostazioni.valore.numero('meteo', 'latitudine');
    final longitudine = impostazioni.valore.numero('meteo', 'longitudine');
    if (latitudine == null || longitudine == null) {
      // Senza coordinate non si chiama nessuno. I dati vecchi restano: il
      // tablet li mostra dichiarandoli vecchi.
      final attuale = gestore.stato.meteo;
      _scriviStato({
        ...attuale,
        'stato': 'non_configurato',
        'valido': attuale['valido'] == true,
        'luogo': attuale['luogo'] ??
            impostazioni.valore.testo('meteo', 'luogo', ''),
      });
      _pianifica(Duration(minutes: 12));
      return;
    }

    _inCorso = true;
    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '$latitudine',
        'longitude': '$longitudine',
        'current':
            'temperature_2m,apparent_temperature,relative_humidity_2m,'
            'precipitation,surface_pressure,weather_code,wind_speed_10m',
        'daily': 'temperature_2m_min,temperature_2m_max,sunrise,sunset',
        'timezone': 'Europe/Rome',
        'forecast_days': '1',
      });
      final risposta = await _client
          .get(uri, headers: const {'accept': 'application/json'})
          .timeout(const Duration(seconds: 8));
      if (risposta.statusCode != 200) {
        throw http.ClientException('stato ${risposta.statusCode}');
      }
      final corpo = jsonDecode(risposta.body);
      if (corpo is! Map) throw const FormatException('risposta non valida');
      await _leggi(
        corpo.map((chiave, valore) => MapEntry('$chiave', valore)),
      );
      _errori = 0;
      _pianifica(_intervallo());
    } catch (errore) {
      _log('Meteo non aggiornato: $errore');
      final attuale = gestore.stato.meteo;
      _scriviStato({
        ...attuale,
        'stato': 'errore',
        if (attuale['valido'] != true) 'valido': false,
      });
      _pianifica(_ritardi[_errori < _ritardi.length ? _errori : _ritardi.length - 1]);
      _errori++;
    } finally {
      _inCorso = false;
    }
  }

  Duration _intervallo() {
    final minuti = impostazioni.valore.intero('meteo', 'intervallo_minuti', 12);
    return Duration(minutes: minuti < 5 ? 5 : minuti);
  }

  void _pianifica(Duration attesa) {
    _timer?.cancel();
    _timer = Timer(attesa, () => aggiorna());
  }

  Future<void> _leggi(Map<String, Object?> corpo) async {
    final current = _mappa(corpo['current']);
    final daily = _mappa(corpo['daily']);
    final codice = _intero(current['weather_code']);
    final nuovo = <String, Object?>{
      'stato': 'ok',
      'valido': true,
      'luogo': impostazioni.valore.testo('meteo', 'luogo', ''),
      'temperatura': _numero(current['temperature_2m']),
      'percepita': _numero(current['apparent_temperature']),
      'umidita': _intero(current['relative_humidity_2m']),
      'pioggia': _numero(current['precipitation']) ?? 0,
      'pressione': _numero(current['surface_pressure']),
      'vento': _numero(current['wind_speed_10m']),
      'min': _numero(_primo(daily['temperature_2m_min'])),
      'max': _numero(_primo(daily['temperature_2m_max'])),
      'codice': codice ?? 3,
      'icona': nomeCondizione(codice ?? 3),
      'alba': _ora(_primo(daily['sunrise'])),
      'tramonto': _ora(_primo(daily['sunset'])),
      'aggiornato': oraLocale(inOraRoma(_adesso())),
    };
    _scriviStato(nuovo);
    await _salvaCache(nuovo);
  }

  void _scriviStato(Map<String, Object?> meteo) {
    gestore.aggiorna(gestore.stato.copyWith(meteo: meteo));
  }

  Future<void> _salvaCache(Map<String, Object?> meteo) async {
    try {
      await cartellaCache.create(recursive: true);
      await scriviAtomico(_cache, jsonEncode(meteo));
    } on FileSystemException catch (errore) {
      _log('Cache del meteo non scritta: ${errore.message}');
    }
  }

  /// All'avvio si serve subito l'ultima risposta valida, anche se vecchia.
  Future<void> _leggiCache() async {
    if (!await _cache.exists()) return;
    try {
      final letto = jsonDecode(await _cache.readAsString());
      if (letto is Map) {
        _scriviStato(
          letto.map((chiave, valore) => MapEntry('$chiave', valore)),
        );
      }
    } on FormatException {
      _log('Cache del meteo illeggibile: la ignoro.');
    }
  }
}

Map<String, Object?> _mappa(Object? valore) {
  if (valore is Map) {
    return valore.map((chiave, contenuto) => MapEntry('$chiave', contenuto));
  }
  return <String, Object?>{};
}

Object? _primo(Object? elenco) {
  if (elenco is List && elenco.isNotEmpty) return elenco.first;
  return null;
}

double? _numero(Object? valore) {
  if (valore is num) return double.parse(valore.toStringAsFixed(1));
  return null;
}

int? _intero(Object? valore) {
  if (valore is num) return valore.round();
  return null;
}

/// Da `2026-12-12T07:45` a `07:45`.
String? _ora(Object? valore) {
  if (valore is! String) return null;
  final istante = DateTime.tryParse(valore);
  if (istante == null) return null;
  return oraLocale(istante);
}

void _log(String messaggio) {
  final adesso = DateTime.now().toIso8601String().substring(11, 19);
  stdout.writeln('$adesso $messaggio');
}
