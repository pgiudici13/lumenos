import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';

import '../collegamento/cliente_backend.dart';
import '../dati_finti.dart';
import '../salvataggio/config_locale.dart';
import '../salvataggio/copia_configurazione.dart';
import '../tema/font_corrente.dart';
import '../tema/vetro_corrente.dart';
import 'modelli.dart';

export 'modelli.dart';

/// Stato dello schermo. In questa tappa i dati sono finti; nella tappa del
/// collegamento arrivano dal WebSocket del backend. Le schermate leggono
/// soltanto da qui, quindi il passaggio sarà un cambio di sorgente.
class Stato extends ChangeNotifier {
  Stato._();

  static final Stato _istanza = Stato._();
  factory Stato() => _istanza;

  StatoSchermo _dati = DatiFinti.statoIniziale();
  StatoSchermo get dati => _dati;

  /// Chi parla con il backend. `main` mette il client vero; nei test resta
  /// `ClienteFinto`, che non usa la rete.
  ClienteBackend cliente = ClienteFinto();

  StreamSubscription<StatoSchermo>? _stati;
  StreamSubscription<bool>? _connessione;

  /// Luminosità e volume mentre il dito trascina il cursore.
  ///
  /// Il cursore li aggiorna a ogni movimento e chi ne ha bisogno ascolta solo
  /// questi due: la tendina non si ricostruisce da capo per ogni pixel. Lo
  /// stato vero si chiude al rilascio (`impostaLuminosita` senza `avvisa:
  /// false`), con un solo avviso a tutta l'app.
  final ValueNotifier<int> luminosita = ValueNotifier<int>(
    DatiFinti.statoIniziale().aspetto.luminosita,
  );
  final ValueNotifier<int> volume = ValueNotifier<int>(
    DatiFinti.statoIniziale().musica.volume,
  );


  /// Prova il collegamento al backend. Senza backend la risposta è "no" e lo
  /// schermo resta "Backend scollegato": nessun finto collegamento.
  Future<bool> collega() async {
    _stati ??= cliente.stati.listen(_daBackend);
    _connessione ??= cliente.connessione.listen(_connessioneCambiata);
    final collegato = await cliente.collega();
    if (!collegato) {
      _aggiorna(
        _dati.copyWith(
          backendRaggiungibile: false,
          luci: _dati.luci.copyWith(stato: 'scollegato'),
        ),
      );
    }
    return collegato;
  }

  /// Uno stato nuovo dal backend. Non passa da `_aggiorna`: le scelte locali
  /// del tablet non si riscrivono per un messaggio di stato.
  void _daBackend(StatoSchermo nuovo) {
    final adesso = DateTime.now();
    _dati = nuovo.copyWith(
      backendRaggiungibile: true,
      ultimoAggiornamento:
          '${adesso.hour.toString().padLeft(2, '0')}:'
          '${adesso.minute.toString().padLeft(2, '0')}',
    );
    notifyListeners();
  }

  void _connessioneCambiata(bool collegato) {
    if (_dati.backendRaggiungibile == collegato) return;
    // Quando cade il collegamento lo stato delle luci è «scollegato»;
    // quando torna, è il prossimo messaggio del backend a dire «ok» o
    // «errore» (mai «ok» finto qui).
    _aggiorna(
      _dati.copyWith(
        backendRaggiungibile: collegato,
        luci: collegato
            ? _dati.luci
            : _dati.luci.copyWith(stato: 'scollegato'),
      ),
    );
  }

  /// Rimette tutto come all'avvio: carattere, sfondo, tinta, griglia,
  /// orologio, vetro scuro. Il pulsante "Ripristina tutto" delle impostazioni.
  void ripristina() {
    FontCorrente.famiglia = 'Inter';
    VetroCorrente.sfocatura = VetroCorrente.pieno;
    final iniziale = DatiFinti.statoIniziale();
    luminosita.value = iniziale.aspetto.luminosita;
    volume.value = iniziale.musica.volume;
    _aggiorna(iniziale);
  }

  Timer? _orologio;

  void _aggiorna(StatoSchermo nuovi) {
    _dati = nuovi;
    notifyListeners();
    _programmaSalvataggio();
  }

  // ------------------------------------------------------------- salvataggio

  /// L'ultima configurazione scritta, in JSON: se non cambia, non si scrive.
  String? _ultimaCopia;
  Timer? _salvataggio;

  /// Rilegge le scelte salvate sul tablet. Si chiama prima di `runApp`.
  Future<void> caricaConfigurazione() async {
    final testo = await ConfigLocale.leggi();
    if (testo == null || testo.isEmpty) return;
    try {
      final json = jsonDecode(testo);
      if (json is! Map) return;
      final nuovi = CopiaConfigurazione.importa({
        for (final e in json.entries) '${e.key}': e.value,
      }, _dati);
      FontCorrente.famiglia = nuovi.famiglia;
      VetroCorrente.sfocatura = nuovi.aspetto.vetroLeggero
          ? VetroCorrente.leggero
          : VetroCorrente.pieno;
      _dati = nuovi;
      luminosita.value = nuovi.aspetto.luminosita;
      volume.value = nuovi.musica.volume;
      _ultimaCopia = jsonEncode(CopiaConfigurazione.esporta(nuovi));
      notifyListeners();
    } catch (_) {
      // Un file rovinato non deve fermare il tablet: restano i valori iniziali.
    }
  }

  /// Scrive la configurazione dopo un attimo: dieci tocchi, una scrittura.
  void _programmaSalvataggio() {
    if (!ConfigLocale.disponibile) return;
    final copia = jsonEncode(CopiaConfigurazione.esporta(_dati));
    if (copia == _ultimaCopia) return;
    _ultimaCopia = copia;
    _salvataggio?.cancel();
    _salvataggio = Timer(const Duration(milliseconds: 400), () {
      ConfigLocale.scrivi(copia);
    });
  }

  /// Durata corretta per "riduci movimento": a zero tutte le durate.
  Duration anim(Duration durata) {
    return _dati.aspetto.riduciMovimento ? Duration.zero : durata;
  }

  // ---------------------------------------------------------------- orologio

  /// Aggiorna l'ora allo scatto del minuto, come farà il backend.
  void avviaOrologio() {
    _aggiornaOrologio();
    final adesso = DateTime.now();
    final prossimo = DateTime(
      adesso.year,
      adesso.month,
      adesso.day,
      adesso.hour,
      adesso.minute,
    ).add(const Duration(minutes: 1));
    _orologio = Timer(prossimo.difference(adesso), () {
      _aggiornaOrologio();
      _orologio = Timer.periodic(
        const Duration(minutes: 1),
        (_) => _aggiornaOrologio(),
      );
    });
  }

  void _aggiornaOrologio() {
    final adesso = DateTime.now();
    final ora =
        '${adesso.hour.toString().padLeft(2, '0')}:${adesso.minute.toString().padLeft(2, '0')}';
    final data = formattaData(adesso);
    if (ora == _dati.ora && data == _dati.data) return;
    _aggiorna(_dati.copyWith(ora: ora, data: data));
  }

  // ------------------------------------------------------------------- luci

  void impostaGruppo({bool? acceso, int? luminosita}) {
    final gruppo = _dati.luci;
    final nuovoAcceso = acceso ?? gruppo.acceso;
    final nuovaLuminosita = (luminosita ?? gruppo.luminosita).clamp(1, 100);
    // Il gruppo comanda tutte e tre: una sola scrittura, stato coerente.
    // Il tablet parla solo con il backend (`/luci/gruppo`): mai con Hue.
    cliente.comando('/luci/gruppo', {
      'acceso': nuovoAcceso,
      'luminosita': nuovaLuminosita,
    });
    final singole = gruppo.singole
        .map(
          (l) => l.copyWith(
            acceso: nuovoAcceso,
            luminosita: nuovoAcceso ? nuovaLuminosita : l.luminosita,
          ),
        )
        .toList(growable: false);
    _aggiorna(
      _dati.copyWith(
        luci: gruppo.copyWith(
          acceso: nuovoAcceso,
          luminosita: nuovaLuminosita,
          singole: singole,
        ),
      ),
    );
  }

  void impostaLuce(String id, {bool? acceso, int? luminosita, String? colore}) {
    cliente.comando('/luci', {
      'luce': id,
      if (acceso != null) 'acceso': acceso,
      if (luminosita != null) 'luminosita': luminosita,
      if (colore != null) 'colore': colore,
    });
    final gruppo = _dati.luci;
    final singole = gruppo.singole.map((l) {
      if (l.id != id) return l;
      final nuovoAcceso = acceso ?? l.acceso;
      return l.copyWith(
        acceso: nuovoAcceso,
        luminosita: (luminosita ?? l.luminosita).clamp(1, 100),
        colore: colore ?? l.colore,
      );
    }).toList(growable: false);
    final accese = singole.where((l) => l.acceso).toList(growable: false);
    _aggiorna(
      _dati.copyWith(
        luci: gruppo.copyWith(
          singole: singole,
          acceso: accese.isNotEmpty,
          luminosita: accese.isEmpty
              ? gruppo.luminosita
              : accese.first.luminosita,
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ meteo

  /// Il meteo lo prende il backend, non il tablet: qui si chiede solo un
  /// aggiornamento. Senza collegamento non succede niente, e lo stato resta
  /// "non raggiungibile" finché il backend non risponde davvero.
  void aggiornaMeteo() {
    if (!_dati.backendRaggiungibile) return;
    // Un comando vero al backend: sarà lui a chiamare Open-Meteo.
    cliente.comando('/meteo/aggiorna', const {});
  }

  // ----------------------------------------------------------------- musica

  void alternaMusica() {
    final m = _dati.musica;
    if (!m.attiva) return;
    _aggiorna(_dati.copyWith(musica: m.copyWith(inRiproduzione: !m.inRiproduzione)));
  }

  void branoPrecedente() {
    final m = _dati.musica;
    if (!m.attiva) return;
    _aggiorna(_dati.copyWith(musica: m.copyWith(posizione: Duration.zero)));
  }

  void branoSeguente() {
    final m = _dati.musica;
    if (!m.attiva) return;
    _aggiorna(
      _dati.copyWith(
        musica: m.copyWith(inRiproduzione: true, posizione: Duration.zero),
      ),
    );
  }

  // ----------------------------------------------------------------- sfondo

  /// In questa tappa la scelta è locale: quando il backend c'è, questa stessa
  /// chiamata diventa una `PUT /config` dal telefono.
  void prossimoSfondo() {
    const nomi = DatiFinti.sfondi;
    final attuale = nomi.indexOf(_dati.aspetto.nomeSfondo);
    impostaSfondo(nomi[(attuale + 1) % nomi.length]);
  }

  void impostaSfondo(String nome) {
    if (nome == _dati.aspetto.nomeSfondo) return;
    _aggiorna(
      _dati.copyWith(
        aspetto: _dati.aspetto.copyWith(
          nomeSfondo: nome,
          versioneSfondo: _dati.aspetto.versioneSfondo + 1,
        ),
      ),
    );
  }

  /// Vetro pieno o leggero: con quello leggero non si sfoca niente, è la via
  /// di uscita se il tablet fatica.
  void alternaVetro() {
    final leggero = !_dati.aspetto.vetroLeggero;
    VetroCorrente.sfocatura =
        leggero ? VetroCorrente.leggero : VetroCorrente.pieno;
    _aggiorna(_dati.copyWith(aspetto: _dati.aspetto.copyWith(vetroLeggero: leggero)));
  }

  /// Luminosità dello schermo, 10–100 %: è il velo scuro sopra tutto.
  ///
  /// Con `avvisa: false` (durante il trascinamento) cambiano solo lo stato e il
  /// suo `ValueNotifier`: niente ricostruzione di tutta l'app.
  void impostaLuminosita(int valore, {bool avvisa = true}) {
    final v = valore.clamp(10, 100);
    if (v == _dati.aspetto.luminosita) return;
    _dati = _dati.copyWith(aspetto: _dati.aspetto.copyWith(luminosita: v));
    luminosita.value = v;
    if (avvisa) {
      notifyListeners();
      _programmaSalvataggio();
    }
  }

  /// Volume dell'audio, 0–100 %.
  void impostaVolume(int valore, {bool avvisa = true}) {
    final v = valore.clamp(0, 100);
    if (v == _dati.musica.volume) return;
    _dati = _dati.copyWith(musica: _dati.musica.copyWith(volume: v));
    volume.value = v;
    if (avvisa) {
      notifyListeners();
      _programmaSalvataggio();
    }
  }

  void impostaColoreLuce(String id, String colore) {
    // Il colore va al backend, che lo traduce per il bridge: il tablet
    // non accende mai una luce da sé.
    impostaLuce(id, colore: colore);
  }

  /// Colore di tutte le luci, con una sola chiamata al backend.
  void impostaColoreTutte(String colore) {
    final singole = _dati.luci.singole
        .map((l) => l.copyWith(colore: colore))
        .toList(growable: false);
    cliente.comando('/luci/gruppo', {'colore': colore});
    _aggiorna(
      _dati.copyWith(
        luci: _dati.luci.copyWith(singole: singole),
      ),
    );
  }

  // ---------------------------------------------------------------- griglia

  /// Slot occupati da un widget.
  static List<int> celle(int slot, int colonne, int righe) {
    final c0 = (slot - 1) % 4;
    final r0 = (slot - 1) ~/ 4;
    return [
      for (var r = r0; r < r0 + righe; r++)
        for (var c = c0; c < c0 + colonne; c++) r * 4 + c + 1,
    ];
  }

  static bool _dentro(int slot, int colonne, int righe) {
    final c = (slot - 1) % 4;
    final r = (slot - 1) ~/ 4;
    return c + colonne <= 4 && r + righe <= 3;
  }

  static bool _libero(
    List<VoceGriglia> voci,
    int escluso,
    int slot,
    int colonne,
    int righe,
  ) {
    if (!_dentro(slot, colonne, righe)) return false;
    final occupate = <int>{};
    for (final v in voci) {
      if (v.slot == escluso) continue;
      occupate.addAll(celle(v.slot, v.colonne, v.righe));
    }
    return celle(slot, colonne, righe).every((c) => !occupate.contains(c));
  }

  /// Sposta un widget in un altro punto della griglia.
  void spostaVoce(VoceGriglia voce, int slot) {
    final voci = spostaVoci(_dati.griglia.voci, voce, slot);
    if (voci == null) return;
    _aggiorna(
      _dati.copyWith(
        griglia: Griglia(versione: _dati.griglia.versione + 1, voci: voci),
      ),
    );
  }

  /// La regola dello scambio, senza toccare lo stato: la usa la griglia e la
  /// provano i test.
  ///
  /// Se il punto è occupato i widget **si scambiano di posto**, come le icone
  /// di iOS: il trascinato va dove è stato lasciato, chi era lì prende il posto
  /// lasciato libero, o la tile libera più vicina se la sua misura non ci sta.
  /// Restituisce `null` se il punto è fuori griglia o se non c'è spazio per
  /// tutti: in quel caso il widget torna dov'era.
  static List<VoceGriglia>? spostaVoci(
    List<VoceGriglia> voci,
    VoceGriglia voce,
    int slot,
  ) {
    if (slot == voce.slot) return null;
    if (!_dentro(slot, voce.colonne, voce.righe)) return null;

    final celleBersaglio = celle(slot, voce.colonne, voce.righe).toSet();
    final spostati = voci
        .where(
          (v) =>
              !identical(v, voce) &&
              celle(v.slot, v.colonne, v.righe).any(celleBersaglio.contains),
        )
        .toList(growable: false);

    // Si segue l'oggetto, non lo slot: dopo il primo scambio due widget
    // possono stare sullo stesso slot e lo slot non basta più a distinguerli.
    final risultato = [
      for (final v in voci)
        identical(v, voce) ? _conSlot(v, slot) : v,
    ];
    if (spostati.isEmpty) return risultato;

    for (final vecchio in spostati) {
      final indice = risultato.indexWhere((v) => identical(v, vecchio));
      if (indice < 0) return null;
      final libero = _liberoIndice(
        risultato,
        indice,
        voce.slot,
        vecchio.colonne,
        vecchio.righe,
      );
      final destinazione = libero
          ? voce.slot
          : _tileLibera(
              risultato,
              indice,
              vecchio.colonne,
              vecchio.righe,
              slot,
            );
      if (destinazione == null) return null;
      risultato[indice] = _conSlot(vecchio, destinazione);
    }
    return risultato;
  }

  static VoceGriglia _conSlot(VoceGriglia voce, int slot) => VoceGriglia(
        slot: slot,
        widget: voce.widget,
        dimensione: voce.dimensione,
        titolo: voce.titolo,
      );

  /// Vero se il rettangolo è libero, senza contare la voce all'indice
  /// [escluso].
  static bool _liberoIndice(
    List<VoceGriglia> voci,
    int escluso,
    int slot,
    int colonne,
    int righe,
  ) {
    if (!_dentro(slot, colonne, righe)) return false;
    final occupate = <int>{};
    for (var i = 0; i < voci.length; i++) {
      if (i == escluso) continue;
      occupate.addAll(celle(voci[i].slot, voci[i].colonne, voci[i].righe));
    }
    return celle(slot, colonne, righe).every((c) => !occupate.contains(c));
  }

  /// La tile libera più vicina a [vicino], senza contare la voce all'indice
  /// [escluso].
  static int? _tileLibera(
    List<VoceGriglia> voci,
    int escluso,
    int colonne,
    int righe,
    int vicino,
  ) {
    int? migliore;
    var distanza = double.infinity;
    for (var slot = 1; slot <= 12; slot++) {
      if (!_dentro(slot, colonne, righe)) continue;
      if (!_liberoIndice(voci, escluso, slot, colonne, righe)) continue;
      final d = _distanza(slot, vicino);
      if (d < distanza) {
        migliore = slot;
        distanza = d;
      }
    }
    return migliore;
  }

  static double _distanza(int a, int b) {
    final dx = ((a - 1) % 4) - ((b - 1) % 4);
    final dy = ((a - 1) ~/ 4) - ((b - 1) ~/ 4);
    return (dx * dx + dy * dy).toDouble();
  }

  /// Cambia la misura di un widget (1×1, 2×1, 1×2, 2×2), se ci sta.
  void ridimensionaVoce(VoceGriglia voce, String dimensione) {
    if (dimensione == voce.dimensione) return;
    final nuova = VoceGriglia(
      slot: voce.slot,
      widget: voce.widget,
      dimensione: dimensione,
      titolo: voce.titolo,
    );
    if (!_libero(
      _dati.griglia.voci,
      voce.slot,
      voce.slot,
      nuova.colonne,
      nuova.righe,
    )) {
      return;
    }
    final voci = _dati.griglia.voci
        .map((v) => v.slot == voce.slot ? nuova : v)
        .toList(growable: false);
    _aggiorna(
      _dati.copyWith(
        griglia: Griglia(versione: _dati.griglia.versione + 1, voci: voci),
      ),
    );
  }

  // ------------------------------------------------------- personalizzazione

  void impostaFamiglia(String famiglia) {
    if (famiglia == _dati.famiglia) return;
    FontCorrente.famiglia = famiglia;
    _aggiorna(_dati.copyWith(famiglia: famiglia));
  }

  void impostaDisposizione(String nome) {
    if (nome == _dati.disposizione) return;
    _aggiorna(
      _dati.copyWith(
        disposizione: nome,
        griglia: Griglia(
          versione: _dati.griglia.versione + 1,
          voci: PresetGriglia.costruisci(nome),
        ),
      ),
    );
  }

  void impostaOrologio({
    double? dimensione,
    int? peso,
    String? allineamento,
    String? famiglia,
    FormatoOrologio? formato,
    bool? ore24,
    double? centroX,
    double? centroY,
    double? scala,
  }) {
    final o = _dati.orologio;
    _aggiorna(
      _dati.copyWith(
        orologio: OrologioHome(
          dimensione: (dimensione ?? o.dimensione).clamp(64, 176),
          peso: peso ?? o.peso,
          colore: o.colore,
          allineamento: allineamento ?? o.allineamento,
          famiglia: famiglia ?? o.famiglia,
          formato: formato ?? o.formato,
          ore24: ore24 ?? o.ore24,
          centroX: (centroX ?? o.centroX).clamp(320.0, 960.0),
          centroY: (centroY ?? o.centroY).clamp(180.0, 640.0),
          scala: (scala ?? o.scala).clamp(0.6, 2.0),
        ),
      ),
    );
  }

  /// Sposta il blocco della Home (orologio, data, luogo) senza toccare altro.
  void spostaOrologio(double x, double y) {
    impostaOrologio(centroX: x, centroY: y);
  }

  void scalaOrologio(double scala) => impostaOrologio(scala: scala);

  void impostaColoreOrologio(Color colore) {
    final o = _dati.orologio;
    if (o.colore == colore) return;
    _aggiorna(_dati.copyWith(orologio: o.copyWith(colore: colore)));
  }

  /// Rimette l'orologio al centro, misura normale.
  void orologioAlCentro() {
    impostaOrologio(centroX: 640, centroY: 300, scala: 1);
  }

  // ------------------------------------------------------- tinta dello sfondo

  void impostaTinta(String nome) {
    if (nome == _dati.aspetto.tinta) return;
    _aggiorna(
      _dati.copyWith(
        aspetto: _dati.aspetto.copyWith(
          tinta: nome,
          intensitaTinta: nome == 'nessuna' ? 0 : _dati.aspetto.intensitaTinta,
        ),
      ),
    );
  }

  void impostaIntensitaTinta(int valore) {
    final v = valore.clamp(0, 60);
    if (v == _dati.aspetto.intensitaTinta) return;
    _aggiorna(_dati.copyWith(aspetto: _dati.aspetto.copyWith(intensitaTinta: v)));
  }

  void alternaMovimento() {
    final a = _dati.aspetto;
    _aggiorna(
      _dati.copyWith(
        aspetto: Aspetto(
          versioneSfondo: a.versioneSfondo,
          nomeSfondo: a.nomeSfondo,
          luminosita: a.luminosita,
          riduciMovimento: !a.riduciMovimento,
          tinta: a.tinta,
          intensitaTinta: a.intensitaTinta,
          vetroLeggero: a.vetroLeggero,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _orologio?.cancel();
    _salvataggio?.cancel();
    super.dispose();
  }
}

const List<String> _giorni = [
  'lunedì',
  'martedì',
  'mercoledì',
  'giovedì',
  'venerdì',
  'sabato',
  'domenica',
];

const List<String> _mesi = [
  'gennaio',
  'febbraio',
  'marzo',
  'aprile',
  'maggio',
  'giugno',
  'luglio',
  'agosto',
  'settembre',
  'ottobre',
  'novembre',
  'dicembre',
];

/// Data in italiano: "venerdì 11 dicembre".
String formattaData(DateTime d) {
  return '${_giorni[d.weekday - 1]} ${d.day} ${_mesi[d.month - 1]}';
}


