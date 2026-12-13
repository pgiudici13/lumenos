import 'dart:convert';
import 'dart:io';

/// I valori di riserva. Il backend parte anche senza file di configurazione.
const Map<String, Object?> configurazionePredefinita = {
  'versione': 1,
  'orologio': {
    'fuso': 'Europe/Rome',
    'anno': false,
    'dimensione_home': 176,
    'peso_home': 200,
    'colore_home': '#F2F4F6',
    'allineamento_home': 'centro',
  },
  'meteo': {
    'latitudine': null,
    'longitudine': null,
    'luogo': 'Pavia',
    'intervallo_minuti': 12,
  },
  'luci': {
    'bridge_ip': '',
    'bridge_porta': 80,
    'bridge_username': '',
    'gruppo_id': '',
    'gruppo_nome': '',
    'luci': <Object?>[],
    'intervallo_stato_secondi': 10,
  },
  'aspetto': {
    'sfondo': '',
    'forma': '16:10',
    'hash_sfondo': '',
    'versione_sfondo': 0,
    'luminosita_schermo': 70,
    'riduci_movimento': false,
  },
  'griglia': {'versione': 0, 'slot': <Object?>[]},
  'musica': {'attiva': false},
  'videosorveglianza': {'attiva': false},
  'rete': {'porta': 8080},
};

/// La configurazione del backend: `config.json` unito ai valori di riserva.
///
/// Un campo sbagliato usa il suo valore di riserva, il resto resta. I campi
/// sconosciuti si tengono, così un aggiornamento non perde dati.
class Configurazione {
  Configurazione._(this.dati, this.percorso, {required this.valida});

  final Map<String, Object?> dati;
  final String percorso;

  /// Falso solo se il file non è un JSON leggibile. In quel caso `dati`
  /// contiene i valori di riserva.
  final bool valida;

  factory Configurazione.vuota() =>
      Configurazione._(_copia(configurazionePredefinita), '', valida: true);

  static Future<Configurazione> leggi(File file) async {
    if (!await file.exists()) {
      return Configurazione._(
        _copia(configurazionePredefinita),
        file.path,
        valida: true,
      );
    }
    final testo = await file.readAsString();
    return daTesto(testo, percorso: file.path);
  }

  static Configurazione daTesto(String testo, {String percorso = ''}) {
    try {
      final letto = jsonDecode(testo);
      if (letto is! Map) {
        return Configurazione._(
          _copia(configurazionePredefinita),
          percorso,
          valida: false,
        );
      }
      return Configurazione._(
        unisci(configurazionePredefinita, _mappa(letto)),
        percorso,
        valida: true,
      );
    } on FormatException {
      return Configurazione._(
        _copia(configurazionePredefinita),
        percorso,
        valida: false,
      );
    }
  }

  /// Unione profonda: `sopra` vince, i campi che mancano restano da `base`.
  static Map<String, Object?> unisci(
    Map<String, Object?> base,
    Map<String, Object?> sopra,
  ) {
    final risultato = <String, Object?>{};
    for (final voce in base.entries) {
      final valore = sopra[voce.key];
      if (voce.value is Map && valore is Map) {
        risultato[voce.key] = unisci(_mappa(voce.value), _mappa(valore));
      } else {
        risultato[voce.key] = valore ?? voce.value;
      }
    }
    for (final voce in sopra.entries) {
      risultato.putIfAbsent(voce.key, () => voce.value);
    }
    return risultato;
  }

  Map<String, Object?> versoJson() => dati;

  String testo(String gruppo, String campo, String riserva) {
    final valore = _campo(gruppo, campo);
    return valore is String ? valore : riserva;
  }

  int intero(String gruppo, String campo, int riserva) {
    final valore = _campo(gruppo, campo);
    if (valore is int) return valore;
    if (valore is num) return valore.round();
    return riserva;
  }

  double? numero(String gruppo, String campo) {
    final valore = _campo(gruppo, campo);
    if (valore is num) return valore.toDouble();
    return null;
  }

  bool booleano(String gruppo, String campo, bool riserva) {
    final valore = _campo(gruppo, campo);
    return valore is bool ? valore : riserva;
  }

  List<Object?> elenco(String gruppo, String campo) {
    final valore = _campo(gruppo, campo);
    return valore is List ? valore : const <Object?>[];
  }

  Object? _campo(String gruppo, String campo) {
    final valori = dati[gruppo];
    if (valori is Map) return valori[campo];
    return null;
  }
}

/// La configurazione corrente, in un posto solo: la leggono i moduli e la
/// scrive la rotta `PUT /config`.
class Impostazioni {
  Impostazioni(this._attuale, this.percorso);

  Configurazione _attuale;
  final String percorso;

  Configurazione get valore => _attuale;

  /// Scrittura atomica, poi la nuova configurazione diventa quella corrente.
  Future<void> scrivi(Configurazione nuova) async {
    if (percorso.isNotEmpty) {
      final testo = const JsonEncoder.withIndent('  ').convert(nuova.versoJson());
      await scriviAtomico(File(percorso), '$testo\n');
    }
    _attuale = nuova;
  }
}

int _contatoreTemporanei = 0;

/// Scrittura atomica: file temporaneo nella stessa cartella, poi rename.
/// Chi legge non vede mai un file a metà. Il nome del temporaneo è unico,
/// così due scritture vicine non si rubano il file.
Future<void> scriviAtomico(File file, String testo) async {
  final numero = _contatoreTemporanei++;
  final temporaneo = File('${file.path}.$numero.${pid}.tmp');
  try {
    await temporaneo.writeAsString(testo, flush: true);
    await temporaneo.rename(file.path);
  } on FileSystemException {
    if (await temporaneo.exists()) await temporaneo.delete();
    rethrow;
  }
}

Map<String, Object?> _mappa(Object? valore) {
  if (valore is Map) {
    return valore.map((chiave, contenuto) => MapEntry('$chiave', contenuto));
  }
  return <String, Object?>{};
}

Map<String, Object?> _copia(Map<String, Object?> origine) =>
    jsonDecode(jsonEncode(origine)) as Map<String, Object?>;
