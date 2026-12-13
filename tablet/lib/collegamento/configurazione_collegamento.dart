import 'dart:io';

import 'file_telefono.dart';

/// Dove sta il backend per questo tablet.
///
/// Il tablet non legge la configurazione del backend: riceve solo indirizzo e
/// token. Il telefono li manda una volta, con il file `/sdcard/lumenos.json`
/// (o con il codice QR, quando ci sarà). Il file si cancella dopo la lettura.
class ConfigurazioneCollegamento {
  const ConfigurazioneCollegamento({
    required this.base,
    this.token = '',
  });

  static const String percorsoFile = '/sdcard/lumenos.json';

  /// Indirizzo prenotato nel router, da `docs/PIATTAFORMA.md`.
  static const ConfigurazioneCollegamento predefinita =
      ConfigurazioneCollegamento(base: 'http://192.168.99.150:8080');

  /// Per le prove, senza file sul tablet:
  /// `flutter build apk --dart-define=LUMENOS_URL=... --dart-define=LUMENOS_TOKEN=...`
  static const String _urlCompilato = String.fromEnvironment('LUMENOS_URL');
  static const String _tokenCompilato = String.fromEnvironment('LUMENOS_TOKEN');

  /// Quella in uso. `main` la sostituisce con `carica()` prima di avviare.
  static ConfigurazioneCollegamento corrente = predefinita;

  /// `http://host:porta`, senza barra finale.
  final String base;

  /// Vuoto: il backend in prova gira con `--senza-token`.
  final String token;

  String get ws {
    final senzaBarra = base.endsWith('/')
        ? base.substring(0, base.length - 1)
        : base;
    return '${senzaBarra.replaceFirst('http', 'ws')}/ws';
  }

  Map<String, String> get intestazioni =>
      token.isEmpty ? const {} : {'authorization': 'Bearer $token'};

  /// Legge il file lasciato dal telefono e poi lo cancella. Se il file non
  /// c'è, prova le variabili d'ambiente (prove sul Mac) e infine l'indirizzo
  /// predefinito.
  static Future<ConfigurazioneCollegamento> carica() async {
    final daFile = await _daFile();
    final trovata = daFile ?? _daAmbiente() ?? _daCompilazione() ?? predefinita;
    corrente = trovata;
    return trovata;
  }

  static Future<ConfigurazioneCollegamento?> _daFile() async {
    try {
      // Su Android serve il permesso della memoria: si chiede la prima volta.
      if (FileTelefono.disponibile) {
        if (!await FileTelefono.chiediPermesso()) return null;
        final testo = await FileTelefono.leggi(percorsoFile);
        if (testo == null) return null;
        return _leggi(testo);
      }
      final file = File(percorsoFile);
      if (!await file.exists()) return null;
      final testo = await file.readAsString();
      await file.delete();
      return _leggi(testo);
    } on Object {
      return null;
    }
  }

  static ConfigurazioneCollegamento? _daAmbiente() {
    try {
      final base = Platform.environment['LUMENOS_URL'];
      if (base == null || base.isEmpty) return null;
      return ConfigurazioneCollegamento(
        base: base,
        token: Platform.environment['LUMENOS_TOKEN'] ?? '',
      );
    } on Object {
      return null;
    }
  }

  static ConfigurazioneCollegamento? _daCompilazione() {
    if (_urlCompilato.isEmpty) return null;
    return const ConfigurazioneCollegamento(
      base: _urlCompilato,
      token: _tokenCompilato,
    );
  }

  static ConfigurazioneCollegamento? _leggi(String testo) {
    // Piccolo lettore JSON: il tablet non ha altre librerie.
    final base = RegExp(r'"url"\s*:\s*"([^"]+)"').firstMatch(testo);
    if (base == null) return null;
    final token = RegExp(r'"token"\s*:\s*"([^"]*)"').firstMatch(testo);
    return ConfigurazioneCollegamento(
      base: base.group(1)!,
      token: token?.group(1) ?? '',
    );
  }
}
