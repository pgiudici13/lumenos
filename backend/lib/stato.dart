import 'dart:async';

/// Lo stato intero. Immutabile: un cambio produce un nuovo `Stato`, con `seq`
/// più uno. Il client scarta un messaggio con `seq` più basso.
class Stato {
  const Stato({
    this.seq = 0,
    this.ora = '',
    this.data = '',
    this.meteo = const {'valido': false},
    this.luci = const {'stato': 'non_configurato'},
    this.aspetto = const {
      'versione_sfondo': 0,
      'luminosita': 70,
      'riduci_movimento': false,
    },
    this.griglia = const {'versione': 0, 'slot': <Object?>[]},
    this.orologioHome = const {
      'dimensione': 176,
      'peso': 200,
      'colore': '#F2F4F6',
      'allineamento': 'centro',
    },
    this.musica = const {'stato': 'non_configurato'},
    this.videosorveglianza = const {'stato': 'spenta'},
  });

  final int seq;
  final String ora;
  final String data;
  final Map<String, Object?> meteo;
  final Map<String, Object?> luci;
  final Map<String, Object?> aspetto;
  final Map<String, Object?> griglia;
  final Map<String, Object?> orologioHome;
  final Map<String, Object?> musica;
  final Map<String, Object?> videosorveglianza;

  static Stato vuoto() => const Stato();

  factory Stato.daJson(Map<String, Object?> json) {
    Map<String, Object?> gruppo(String nome, Map<String, Object?> riserva) {
      final valore = json[nome];
      if (valore is Map) {
        return valore.map((chiave, contenuto) => MapEntry('$chiave', contenuto));
      }
      return riserva;
    }

    return Stato(
      seq: json['seq'] is int ? json['seq']! as int : 0,
      ora: json['ora'] is String ? json['ora']! as String : '',
      data: json['data'] is String ? json['data']! as String : '',
      meteo: gruppo('meteo', const {'valido': false}),
      luci: gruppo('luci', const {'stato': 'non_configurato'}),
      aspetto: gruppo('aspetto', const {
        'versione_sfondo': 0,
        'luminosita': 70,
        'riduci_movimento': false,
      }),
      griglia: gruppo('griglia', const {'versione': 0, 'slot': <Object?>[]}),
      orologioHome: gruppo('orologio_home', const {}),
      musica: gruppo('musica', const {'stato': 'non_configurato'}),
      videosorveglianza:
          gruppo('videosorveglianza', const {'stato': 'spenta'}),
    );
  }

  Stato conSeq(int nuovoSeq) => Stato(
    seq: nuovoSeq,
    ora: ora,
    data: data,
    meteo: meteo,
    luci: luci,
    aspetto: aspetto,
    griglia: griglia,
    orologioHome: orologioHome,
    musica: musica,
    videosorveglianza: videosorveglianza,
  );

  Stato copyWith({
    int? seq,
    String? ora,
    String? data,
    Map<String, Object?>? meteo,
    Map<String, Object?>? luci,
    Map<String, Object?>? aspetto,
    Map<String, Object?>? griglia,
    Map<String, Object?>? orologioHome,
    Map<String, Object?>? musica,
    Map<String, Object?>? videosorveglianza,
  }) => Stato(
    seq: seq ?? this.seq,
    ora: ora ?? this.ora,
    data: data ?? this.data,
    meteo: meteo ?? this.meteo,
    luci: luci ?? this.luci,
    aspetto: aspetto ?? this.aspetto,
    griglia: griglia ?? this.griglia,
    orologioHome: orologioHome ?? this.orologioHome,
    musica: musica ?? this.musica,
    videosorveglianza: videosorveglianza ?? this.videosorveglianza,
  );

  /// Il messaggio WebSocket intero. `tipo` si mette solo sul WebSocket:
  /// `GET /stato` restituisce gli stessi campi senza il tipo.
  Map<String, Object?> versoJson({bool conTipo = false}) => {
    if (conTipo) 'tipo': 'stato',
    'seq': seq,
    'ora': ora,
    'data': data,
    'meteo': meteo,
    'luci': luci,
    'aspetto': aspetto,
    'griglia': griglia,
    'orologio_home': orologioHome,
    'musica': musica,
    'videosorveglianza': videosorveglianza,
  };
}

/// Tiene lo stato corrente, lo salva su disco e lo manda ai client.
/// Un solo punto di scrittura: non ci sono lock.
class GestoreStato {
  GestoreStato({required Stato iniziale, required this.salva})
    : _stato = iniziale;

  final Future<void> Function(Stato stato) salva;
  final StreamController<Stato> _cambi = StreamController<Stato>.broadcast();

  Stato _stato;
  Stato get stato => _stato;
  Stream<Stato> get cambi => _cambi.stream;

  /// Le scritture vanno in fila: due cambi vicini non scrivono insieme lo
  /// stesso file. `salva` gestisce i suoi errori da sé.
  Future<void> _scritture = Future<void>.value();

  /// Applica il nuovo stato, con `seq` più uno. Se non cambia niente, non fa
  /// nulla: niente messaggi inutili ai client.
  Future<void> aggiorna(Stato nuovo, {bool forza = false}) async {
    if (!forza && _stato.versoJson().toString() == nuovo.versoJson().toString()) {
      return;
    }
    _stato = nuovo.conSeq(_stato.seq + 1);
    final daSalvare = _stato;
    _scritture = _scritture
        .then((_) => salva(daSalvare))
        .catchError((Object errore) {
          // Il chiamante ha già registrato l'errore.
        });
    _cambi.add(_stato);
    await _scritture;
  }

  Future<void> chiudi() => _cambi.close();
}
