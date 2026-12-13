import 'package:flutter/material.dart';

/// Icone del meteo: otto nomi fissi, da `FUNZIONI.md`.
enum IconaMeteo {
  sereno,
  pocoNuvoloso,
  nuvoloso,
  nebbia,
  pioggia,
  rovesci,
  neve,
  temporale;

  static IconaMeteo daNome(String nome) {
    return IconaMeteo.values.firstWhere(
      (i) => i.name == nome || i.name == _normalizza(nome),
      orElse: () => IconaMeteo.nuvoloso,
    );
  }

  static String _normalizza(String nome) {
    return nome
        .replaceAll('_', '')
        .toLowerCase();
  }
}

@immutable
class Meteo {
  const Meteo({
    required this.temperatura,
    required this.min,
    required this.max,
    required this.vento,
    required this.icona,
    required this.aggiornato,
    required this.valido,
    this.percepita = 0,
    this.umidita = 0,
    this.precipitazioni = 0,
    this.pressione = 0,
    this.alba = '—',
    this.tramonto = '—',
  });

  final double temperatura;
  final double min;
  final double max;

  /// Vento in m/s.
  final double vento;
  final IconaMeteo icona;
  final String aggiornato;
  final bool valido;

  /// Temperatura percepita, in gradi.
  final double percepita;

  /// Umidità in percentuale.
  final double umidita;

  /// Pioggia in mm/h.
  final double precipitazioni;

  /// Pressione in hPa.
  final double pressione;

  /// Ora di alba e tramonto, "07:14".
  final String alba;
  final String tramonto;

  Meteo copyWith({String? aggiornato, bool? valido}) => Meteo(
        temperatura: temperatura,
        min: min,
        max: max,
        vento: vento,
        icona: icona,
        aggiornato: aggiornato ?? this.aggiornato,
        valido: valido ?? this.valido,
        percepita: percepita,
        umidita: umidita,
        precipitazioni: precipitazioni,
        pressione: pressione,
        alba: alba,
        tramonto: tramonto,
      );
}

@immutable
class Luce {
  const Luce({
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

  /// Nome del colore della lampadina: `caldo`, `bianco`, `arancio`, `blu`,
  /// `rosa`, `verde`.
  final String colore;

  Luce copyWith({bool? acceso, int? luminosita, String? colore}) => Luce(
        id: id,
        nome: nome,
        acceso: acceso ?? this.acceso,
        luminosita: luminosita ?? this.luminosita,
        colore: colore ?? this.colore,
      );
}

@immutable
class Luci {
  const Luci({
    required this.acceso,
    required this.luminosita,
    required this.stato,
    required this.singole,
  });

  final bool acceso;
  final int luminosita;

  /// `ok`, `errore` (bridge non raggiungibile), `non_configurato`.
  final String stato;
  final List<Luce> singole;

  bool get collegato => stato == 'ok';

  Luci copyWith({
    bool? acceso,
    int? luminosita,
    String? stato,
    List<Luce>? singole,
  }) {
    return Luci(
      acceso: acceso ?? this.acceso,
      luminosita: luminosita ?? this.luminosita,
      stato: stato ?? this.stato,
      singole: singole ?? this.singole,
    );
  }
}

/// Una voce della griglia widget, da `FUNZIONI.md` §5.
@immutable
class VoceGriglia {
  const VoceGriglia({
    required this.slot,
    required this.widget,
    required this.dimensione,
    this.titolo,
  });

  /// Da 1 a 12, riga per riga.
  final int slot;

  /// `orario`, `meteo`, `luci`, `musica`, `data`, `temperatura`, `titolo`, `vuoto`.
  final String widget;

  /// `1x1`, `2x1`, `1x2`, `2x2`.
  final String dimensione;

  final String? titolo;

  int get colonne => dimensione.startsWith('2') ? 2 : 1;
  int get righe => dimensione.endsWith('2') ? 2 : 1;
  int get colonna => (slot - 1) % 4;
  int get riga => (slot - 1) ~/ 4;
}

@immutable
class Griglia {
  const Griglia({required this.versione, required this.voci});

  final int versione;
  final List<VoceGriglia> voci;
}

/// Come si disegna l'orologio della Home.
///
/// `orizzontale` = "13:47" su una riga, `verticale` = ore sopra i minuti,
/// `analogico` = quadrante con le lancette.
enum FormatoOrologio {
  orizzontale,
  verticale,
  inLinea,
  esteso,
  analogico;

  static const List<FormatoOrologio> tutti = [
    orizzontale,
    verticale,
    inLinea,
    esteso,
    analogico,
  ];

  static const Map<String, String> etichette = {
    'orizzontale': 'Orizzontale',
    'verticale': 'Verticale',
    'inLinea': 'In linea',
    'esteso': 'Esteso',
    'analogico': 'Analogico',
  };

  static FormatoOrologio daNome(String nome) {
    return FormatoOrologio.values.firstWhere(
      (f) => f.name == nome,
      orElse: () => FormatoOrologio.orizzontale,
    );
  }
}

@immutable
class OrologioHome {
  const OrologioHome({
    required this.dimensione,
    required this.peso,
    required this.colore,
    required this.allineamento,
    this.famiglia = '',
    this.formato = FormatoOrologio.orizzontale,
    this.ore24 = true,
    this.centroX = 640,
    this.centroY = 300,
    this.scala = 1,
  });

  /// Punto in cui sta il centro del blocco (orologio, data, luogo), in dp.
  /// Si sposta trascinando l'orologio nella modifica della Home.
  final double centroX;
  final double centroY;

  /// Ingrandimento del blocco: da 0,6 a 2. Come lo "stretch" di iOS, si tira
  /// l'angolo in basso a destra.
  final double scala;

  /// Altezza dei numeri, 64–176. Nel quadrante analogico è il diametro diviso
  /// due: 176 vuol dire un cerchio da 352.
  final double dimensione;
  final int peso;
  final Color colore;

  /// `centro` o `sinistra`.
  final String allineamento;

  /// Carattere del solo orologio; stringa vuota = quello scelto per lo
  /// schermo. Così l'orologio può avere un carattere suo.
  final String famiglia;

  final FormatoOrologio formato;

  /// Vero per 13–24, falso per 1–12 con AM/PM.
  final bool ore24;

  bool get aSinistra => allineamento == 'sinistra';

  /// Diametro del quadrante analogico.
  double get diametro => dimensione * 2;

  FontWeight get grassetto {
    if (peso <= 200) return FontWeight.w200;
    if (peso >= 400) return FontWeight.w400;
    return FontWeight.w300;
  }

  OrologioHome copyWith({
    double? dimensione,
    int? peso,
    Color? colore,
    String? allineamento,
    String? famiglia,
    FormatoOrologio? formato,
    bool? ore24,
    double? centroX,
    double? centroY,
    double? scala,
  }) {
    return OrologioHome(
      dimensione: dimensione ?? this.dimensione,
      peso: peso ?? this.peso,
      colore: colore ?? this.colore,
      allineamento: allineamento ?? this.allineamento,
      famiglia: famiglia ?? this.famiglia,
      formato: formato ?? this.formato,
      ore24: ore24 ?? this.ore24,
      centroX: centroX ?? this.centroX,
      centroY: centroY ?? this.centroY,
      scala: scala ?? this.scala,
    );
  }
}

@immutable
class Aspetto {
  const Aspetto({
    required this.versioneSfondo,
    required this.nomeSfondo,
    required this.luminosita,
    required this.riduciMovimento,
    this.tinta = 'nessuna',
    this.intensitaTinta = 0,
    this.vetroLeggero = false,
  });

  final int versioneSfondo;
  final String nomeSfondo;

  /// 10–100 %.
  final int luminosita;

  final bool riduciMovimento;

  /// Colore personale sopra lo sfondo: `nessuna`, `ambra`, `menta`, `blu`,
  /// `viola`.
  final String tinta;

  /// Quanto copre la tinta: 0–60 %.
  final int intensitaTinta;

  /// Vetro leggero: niente sfocatura, per quando il tablet fatica.
  final bool vetroLeggero;

  Aspetto copyWith({
    int? versioneSfondo,
    String? nomeSfondo,
    int? luminosita,
    String? tinta,
    int? intensitaTinta,
    bool? vetroLeggero,
    bool? riduciMovimento,
  }) {
    return Aspetto(
      versioneSfondo: versioneSfondo ?? this.versioneSfondo,
      nomeSfondo: nomeSfondo ?? this.nomeSfondo,
      luminosita: luminosita ?? this.luminosita,
      riduciMovimento: riduciMovimento ?? this.riduciMovimento,
      tinta: tinta ?? this.tinta,
      intensitaTinta: intensitaTinta ?? this.intensitaTinta,
      vetroLeggero: vetroLeggero ?? this.vetroLeggero,
    );
  }
}

@immutable
class Musica {
  const Musica({
    required this.attiva,
    required this.brano,
    required this.artista,
    required this.inRiproduzione,
    required this.posizione,
    required this.durata,
    this.volume = 60,
    this.branoId = '',
  });

  final bool attiva;
  final String brano;
  final String artista;
  final bool inRiproduzione;
  final Duration posizione;
  final Duration durata;

  /// Volume dell'audio, 0–100 %. Lo cambia il centro di controllo.
  final int volume;

  /// Id del brano nel backend: serve a chiedere la posizione giusta.
  final String branoId;

  Musica copyWith({bool? attiva, bool? inRiproduzione, Duration? posizione, int? volume, String? branoId}) =>
      Musica(
        attiva: attiva ?? this.attiva,
        brano: brano,
        artista: artista,
        inRiproduzione: inRiproduzione ?? this.inRiproduzione,
        posizione: posizione ?? this.posizione,
        durata: durata,
        volume: volume ?? this.volume,
        branoId: branoId ?? this.branoId,
      );
}

/// Videosorveglianza: stato dal backend, foto dal tablet.
/// `spenta` = non attiva, `attiva` = il tablet sta mandando foto.
@immutable
class Videosorveglianza {
  const Videosorveglianza({
    this.stato = 'spenta',
    this.inAttesa = false,
    this.ultimoFrame = '',
    this.frameTotali = 0,
    this.movimenti = 0,
  });

  final String stato;
  final bool inAttesa;
  final String ultimoFrame;
  final int frameTotali;
  final int movimenti;

  bool get attiva => stato == 'attiva';
  bool get spenta => stato == 'spenta';

  Videosorveglianza copyWith({
    String? stato,
    bool? inAttesa,
    String? ultimoFrame,
    int? frameTotali,
    int? movimenti,
  }) =>
      Videosorveglianza(
        stato: stato ?? this.stato,
        inAttesa: inAttesa ?? this.inAttesa,
        ultimoFrame: ultimoFrame ?? this.ultimoFrame,
        frameTotali: frameTotali ?? this.frameTotali,
        movimenti: movimenti ?? this.movimenti,
      );
}

/// Tutto quello che il tablet deve disegnare. Immutabile: un cambio produce un
/// nuovo stato, così il confronto è immediato.
@immutable
class StatoSchermo {
  const StatoSchermo({
    required this.ora,
    required this.data,
    required this.luogo,
    required this.meteo,
    required this.luci,
    required this.griglia,
    required this.orologio,
    required this.aspetto,
    required this.musica,
    this.videosorveglianza = const Videosorveglianza(),
    required this.backendRaggiungibile,
    required this.famiglia,
    required this.disposizione,
    required this.ultimoAggiornamento,
  });

  final String ora;
  final String data;
  final String luogo;
  final Meteo meteo;
  final Luci luci;
  final Griglia griglia;
  final OrologioHome orologio;
  final Aspetto aspetto;
  final Musica musica;
  final Videosorveglianza videosorveglianza;
  final bool backendRaggiungibile;

  /// Carattere scelto: `Inter`, `Manrope`, `Sora`.
  final String famiglia;

  /// Nome della disposizione della griglia.
  final String disposizione;

  /// Ora dell'ultimo aggiornamento, mostrata nel centro di controllo.
  final String ultimoAggiornamento;

  StatoSchermo copyWith({
    String? ora,
    String? data,
    String? luogo,
    Meteo? meteo,
    Luci? luci,
    Griglia? griglia,
    OrologioHome? orologio,
    Aspetto? aspetto,
    Musica? musica,
    Videosorveglianza? videosorveglianza,
    bool? backendRaggiungibile,
    String? famiglia,
    String? disposizione,
    String? ultimoAggiornamento,
  }) {
    return StatoSchermo(
      ora: ora ?? this.ora,
      data: data ?? this.data,
      luogo: luogo ?? this.luogo,
      meteo: meteo ?? this.meteo,
      luci: luci ?? this.luci,
      griglia: griglia ?? this.griglia,
      orologio: orologio ?? this.orologio,
      aspetto: aspetto ?? this.aspetto,
      musica: musica ?? this.musica,
      videosorveglianza: videosorveglianza ?? this.videosorveglianza,
      backendRaggiungibile: backendRaggiungibile ?? this.backendRaggiungibile,
      famiglia: famiglia ?? this.famiglia,
      disposizione: disposizione ?? this.disposizione,
      ultimoAggiornamento: ultimoAggiornamento ?? this.ultimoAggiornamento,
    );
  }
}
