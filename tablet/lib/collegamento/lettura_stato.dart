import '../stato/modelli.dart';
import 'lettura_videosorveglianza.dart';

/// Dal JSON del backend al modello dello schermo.
///
/// Il tablet non calcola niente: prende i valori già pronti. Quello che il
/// backend non manda (carattere, disposizione della griglia, tinta) resta
/// com'è: sono scelte locali del tablet.
StatoSchermo leggiStato(Map<String, Object?> json, StatoSchermo base) {
  final meteo = json['meteo'];
  final luci = json['luci'];
  final musica = json['musica'];
  final aspetto = json['aspetto'];
  final videosorveglianza = json['videosorveglianza'];

  final luogo = meteo is Map && meteo['luogo'] is String
      ? meteo['luogo']! as String
      : base.luogo;

  return base.copyWith(
    ora: _testo(json['ora'], base.ora),
    data: _testo(json['data'], base.data),
    luogo: luogo,
    meteo: meteo is Map ? _meteo(meteo, base.meteo) : base.meteo,
    luci: luci is Map ? _luci(luci, base.luci) : base.luci,
    musica: musica is Map ? _musica(musica, base.musica) : base.musica.copyWith(attiva: false),
    aspetto: aspetto is Map ? _aspetto(aspetto, base.aspetto) : base.aspetto,
    videosorveglianza: videosorveglianza is Map
        ? leggiVideosorveglianza(videosorveglianza, base.videosorveglianza)
        : base.videosorveglianza.copyWith(stato: 'spenta'),
    backendRaggiungibile: true,
  );
}

Meteo _meteo(Map<Object?, Object?> valori, Meteo base) {
  return Meteo(
    temperatura: _numero(valori['temperatura']) ?? base.temperatura,
    min: _numero(valori['min']) ?? base.min,
    max: _numero(valori['max']) ?? base.max,
    vento: _numero(valori['vento']) ?? base.vento,
    icona: valori['icona'] is String
        ? IconaMeteo.daNome(valori['icona']! as String)
        : base.icona,
    aggiornato: _testo(valori['aggiornato'], base.aggiornato),
    valido: valori['valido'] is bool ? valori['valido']! as bool : base.valido,
    percepita: _numero(valori['percepita']) ?? base.percepita,
    umidita: _numero(valori['umidita']) ?? base.umidita,
    precipitazioni: _numero(valori['pioggia']) ?? base.precipitazioni,
    pressione: _numero(valori['pressione']) ?? base.pressione,
    alba: _testo(valori['alba'], base.alba),
    tramonto: _testo(valori['tramonto'], base.tramonto),
  );
}

Luci _luci(Map<Object?, Object?> valori, Luci base) {
  final singole = <Luce>[];
  final elenco = valori['singole'];
  if (elenco is List) {
    for (final voce in elenco) {
      if (voce is! Map) continue;
      singole.add(
        Luce(
          id: '${voce['id'] ?? ''}',
          nome: '${voce['nome'] ?? 'Luce'}',
          acceso: voce['acceso'] == true,
          luminosita: _intero(voce['luminosita']) ?? 0,
          colore: '${voce['colore'] ?? 'caldo'}',
        ),
      );
    }
  }
  return Luci(
    acceso: valori['acceso'] == true,
    luminosita: _intero(valori['luminosita']) ?? 0,
    stato: _testo(valori['stato'], base.stato),
    // Se il backend dice «non configurato», niente luci: non si mostrano
    // quelle di prova. Vero vale anche per un elenco vuoto.
    singole: singole,
  );
}

Musica _musica(Map<Object?, Object?> valori, Musica base) {
  final attiva = valori['stato'] == 'ok';
  return Musica(
    attiva: attiva,
    brano: _testo(valori['brano'], base.brano),
    artista: _testo(valori['artista'], base.artista),
    inRiproduzione:
        valori['in_riproduzione'] is bool
            ? valori['in_riproduzione']! as bool
            : base.inRiproduzione,
    posizione: Duration(seconds: _intero(valori['posizione']) ?? 0),
    durata: Duration(seconds: _intero(valori['durata']) ?? 0),
    volume: base.volume,
    branoId: _testo(valori['brano_id'], base.branoId),
  );
}

Aspetto _aspetto(Map<Object?, Object?> valori, Aspetto base) {
  return base.copyWith(
    versioneSfondo: _intero(valori['versione_sfondo']) ?? base.versioneSfondo,
  );
}

String _testo(Object? valore, String riserva) =>
    valore is String && valore.isNotEmpty ? valore : riserva;

double? _numero(Object? valore) {
  if (valore is num) return valore.toDouble();
  return null;
}

int? _intero(Object? valore) {
  if (valore is num) return valore.round();
  return null;
}
