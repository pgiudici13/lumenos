import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';
import '../tema/movimento_schermo.dart';
import '../vetro/comparsa.dart';
import '../vetro/pillola.dart';
import '../vetro/pulsante_tondo.dart';
import '../vetro/vetro.dart';
import '../widget/registro.dart';

/// Griglia widget: 12 tile, 4 colonne × 3 righe.
///
/// Un tocco su un pannello apre il widget. Una pressione lunga su un punto
/// vuoto entra in **modifica**: si trascina un widget per spostarlo e si usa
/// il pulsante ⤢ per cambiare misura. Lasciandolo sopra un altro widget i due
/// **si scambiano di posto**. Un tocco fuori esce.
///
/// Le misure sono solo 1×1, 2×1, 1×2 e 2×2: niente mezze tile.
class GrigliaPage extends StatefulWidget {
  const GrigliaPage({
    super.key,
    required this.dati,
    required this.onEspandi,
    this.onModifica,
  });

  final StatoSchermo dati;

  /// Il widget toccato e il rettangolo della sua tile: la scheda si apre
  /// partendo da lì, non dal centro dello schermo.
  final void Function(VoceGriglia voce, Rect origine) onEspandi;

  /// Avvisa quando si entra o si esce dalla modifica: la pagina ferma lo
  /// scorrimento verticale, che altrimenti sposta tutto.
  final ValueChanged<bool>? onModifica;

  @override
  State<GrigliaPage> createState() => GridPageState();
}

class GridPageState extends State<GrigliaPage>
    with SingleTickerProviderStateMixin {
  static const List<String> _misure = ['1x1', '2x1', '2x2', '1x2'];

  bool _modifica = false;
  int? _slotInMano;

  /// Lo spostamento del dito sta in un `ValueNotifier`: trascinando si
  /// ridisegna solo il pannello in mano, non tutti e sei.
  final ValueNotifier<Offset> _spostamento = ValueNotifier(Offset.zero);

  /// Assestamento dopo il rilascio: il pannello scivola dal punto in cui il
  /// dito l'ha lasciato alla tile, senza saltare indietro.
  late final AnimationController _assesta;
  String? _assestaWidget;
  Offset _baseAssesta = Offset.zero;

  bool get inModifica => _modifica;

  @override
  void initState() {
    super.initState();
    _assesta = AnimationController(vsync: this, duration: Misure.stato)
      ..addStatusListener((stato) {
        if (stato == AnimationStatus.completed && mounted) {
          setState(() => _assestaWidget = null);
        }
      });
  }

  @override
  void dispose() {
    _spostamento.dispose();
    _assesta.dispose();
    super.dispose();
  }

  void entraInModifica() {
    if (_modifica) return;
    setState(() => _modifica = true);
    widget.onModifica?.call(true);
  }

  void esciDallaModifica() {
    if (!_modifica) return;
    setState(() {
      _modifica = false;
      _slotInMano = null;
    });
    _spostamento.value = Offset.zero;
    widget.onModifica?.call(false);
  }

  /// Dove sta la tile del widget sullo schermo: la scheda aperta parte da lì.
  Rect rectPer(VoceGriglia voce) => Rect.fromLTWH(
        Misure.margine + voce.colonna * Misure.passoX,
        Misure.corpoInizio + voce.riga * Misure.passoY,
        voce.colonne == 2 ? Misure.slotL * 2 + Misure.canalino : Misure.slotL,
        voce.righe == 2 ? Misure.slotA * 2 + Misure.canalino : Misure.slotA,
      );

  String _prossimaMisura(VoceGriglia voce) {
    final i = _misure.indexOf(voce.dimensione);
    return _misure[(i < 0 ? 0 : i + 1) % _misure.length];
  }

  void _inizio(VoceGriglia voce) {
    _spostamento.value = Offset.zero;
    setState(() => _slotInMano = voce.slot);
  }

  void _muovi(DragUpdateDetails dettagli) {
    MovimentoSchermo.tocca();
    _spostamento.value += dettagli.delta;
  }

  void _fine(VoceGriglia voce) {
    final x = Misure.margine + voce.colonna * Misure.passoX + _spostamento.value.dx;
    final y =
        Misure.corpoInizio + voce.riga * Misure.passoY + _spostamento.value.dy;

    final colonna = ((x - Misure.margine) / Misure.passoX)
        .round()
        .clamp(0, 4 - voce.colonne);
    final riga =
        ((y - Misure.corpoInizio) / Misure.passoY).round().clamp(0, 3 - voce.righe);
    final slot = riga * 4 + colonna + 1;
    final lasciato = _spostamento.value;

    setState(() {
      _slotInMano = null;
      _spostamento.value = Offset.zero;
      _assestaWidget = voce.widget;
      _baseAssesta = lasciato;
    });
    MovimentoSchermo.fermo();
    if (slot != voce.slot) Stato().spostaVoce(voce, slot);
    if (lasciato != Offset.zero) _assesta.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final voci = widget.dati.griglia.voci;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: _modifica ? null : entraInModifica,
      onTap: _modifica ? esciDallaModifica : null,
      child: Stack(
        children: [
          for (var i = 0; i < voci.length; i++)
            if (voci[i].widget != 'vuoto')
              AnimatedPositioned(
                // I pannelli scivolano nella posizione nuova; quello in mano
                // sta esattamente sotto il dito.
                duration: voci[i].slot == _slotInMano
                    ? Duration.zero
                    : Stato().anim(Misure.stato),
                curve: CurveMovimento.uscita,
                left: Misure.margine + voci[i].colonna * Misure.passoX,
                top: Misure.corpoInizio + voci[i].riga * Misure.passoY,
                width: voci[i].colonne == 2
                    ? Misure.slotL * 2 + Misure.canalino
                    : Misure.slotL,
                height: voci[i].righe == 2
                    ? Misure.slotA * 2 + Misure.canalino
                    : Misure.slotA,
                child: _inMano(voci, i),
              ),
          if (_modifica)
            // Il suggerimento sta sotto l'indicatore, dove non copre nessuna
            // tile; "Fine" esce dalla modifica.
            Positioned(
              left: 0,
              right: 0,
              bottom: 8,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        'Trascina un widget sopra un altro: si scambiano di posto',
                        style: Testi.didascalia(Colori.testo64),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Pillola(
                      testo: 'Fine',
                      icona: Icons.check,
                      attivo: false,
                      onTocco: esciDallaModifica,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _inMano(List<VoceGriglia> voci, int i) {
    final voce = voci[i];
    final inMano = voce.slot == _slotInMano;

    // L'albero non cambia quando il dito afferra un pannello: se comparisse un
    // widget in più sopra il pannello, Flutter ricostruirebbe il suo
    // `GestureDetector` a gesto iniziato e il trascinamento si fermerebbe lì.
    return AnimatedBuilder(
      animation: Listenable.merge([_spostamento, _assesta]),
      child: Comparsa(
        indice: i,
        child: _Pannello(
          voce: voce,
          dati: widget.dati,
          modifica: _modifica,
          onApri: () => widget.onEspandi(voce, rectPer(voce)),
          onInizio: () => _inizio(voce),
          onMuovi: _muovi,
          onFine: () => _fine(voce),
          onRidimensiona: () =>
              Stato().ridimensionaVoce(voce, _prossimaMisura(voce)),
          inMano: inMano,
        ),
      ),
      builder: (context, child) {
        var offset = Offset.zero;
        if (inMano) {
          offset = _spostamento.value;
        } else if (_assestaWidget != null && voce.widget == _assestaWidget) {
          // Dal punto lasciato dal dito alla tile, in 220 ms.
          final t = CurveMovimento.uscita.transform(_assesta.value);
          offset = _baseAssesta * (1 - t);
        }
        return Transform.translate(offset: offset, child: child);
      },
    );
  }
}

class _Pannello extends StatelessWidget {
  const _Pannello({
    required this.voce,
    required this.dati,
    required this.modifica,
    required this.onApri,
    required this.onInizio,
    required this.onMuovi,
    required this.onFine,
    required this.onRidimensiona,
    required this.inMano,
  });

  final VoceGriglia voce;
  final StatoSchermo dati;
  final bool modifica;
  final VoidCallback onApri;
  final VoidCallback onInizio;
  final ValueChanged<DragUpdateDetails> onMuovi;
  final VoidCallback onFine;
  final VoidCallback onRidimensiona;
  final bool inMano;

  @override
  Widget build(BuildContext context) {
    final dimensione = Size(
      voce.colonne == 2 ? Misure.slotL * 2 + Misure.canalino : Misure.slotL,
      voce.righe == 2 ? Misure.slotA * 2 + Misure.canalino : Misure.slotA,
    );

    final contenuto = Vetro(
      raggio: Raggi.pannello,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: costruisciWidget(voce, dati, dimensione),
      ),
    );

    if (!modifica) {
      return RepaintBoundary(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onApri,
          child: contenuto,
        ),
      );
    }

    return RepaintBoundary(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) => onInizio(),
        onPanUpdate: onMuovi,
        onPanEnd: (_) => onFine(),
        child: Transform.scale(
          scale: inMano ? 1.03 : 1,
          child: Stack(
            children: [
              Positioned.fill(child: contenuto),
              // Bordo chiaro che dice "sono in modifica"; in mano è più forte.
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Raggi.pannello),
                      border: Border.all(
                        color: inMano ? Colori.accesaBordo : Colori.bordoAlto,
                        width: inMano ? 2 : 1,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: PulsanteTondo(
                  icona: Icons.aspect_ratio,
                  diametro: 44,
                  etichetta: 'Cambia misura',
                  onTocco: onRidimensiona,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
