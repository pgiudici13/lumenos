import 'dart:async';

import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';

/// Barra di luminosità: si tocca il punto scelto, non si trascina.
/// Il riempimento si muove in 200 ms; la barra è alta 24 px, quindi il
/// ridisegno resta minuscolo.
class BarraTocco extends StatelessWidget {
  const BarraTocco({
    super.key,
    required this.larghezza,
    required this.valore,
    required this.onTocca,
    this.altezza = 24,
    this.sensibile = 40,
    this.colorePieno = Colori.accesa,
    this.coloreVuoto = Colori.vetroPiccolo,
    this.attiva = true,
  });

  final double larghezza;

  /// Percentuale, 0–100.
  final double valore;
  final ValueChanged<double> onTocca;
  final double altezza;

  /// Area sensibile verticale: più alta della barra, così il dito la prende.
  final double sensibile;

  final Color colorePieno;
  final Color coloreVuoto;
  final bool attiva;

  void _tocco(Offset posizione) {
    if (!attiva) return;
    final x = posizione.dx.clamp(0.0, larghezza);
    onTocca((x / larghezza * 100).clamp(1.0, 100.0));
  }

  @override
  Widget build(BuildContext context) {
    final raggio = altezza / 2;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tocco(d.localPosition),
      child: SizedBox(
        width: larghezza,
        height: sensibile,
        child: Center(
          child: SizedBox(
            width: larghezza,
            height: altezza,
            child: _Riempimento(
              raggio: raggio,
              valore: valore,
              attiva: attiva,
              colorePieno: colorePieno,
              coloreVuoto: coloreVuoto,
              durata: Stato().anim(Misure.stato),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra verticale: si tocca un punto e si trascina il dito, come i cursori
/// di Android. Il riempimento parte dal basso.
///
/// Il riempimento che si vede è **locale**: segue il dito subito, senza
/// aspettare lo stato. Allo stato va un comando al massimo ogni 60 ms: durante
/// un trascinamento lungo non si ridisegna tutta la tendina per ogni pixel.
class BarraVerticale extends StatefulWidget {
  const BarraVerticale({
    super.key,
    required this.larghezza,
    required this.altezza,
    required this.valore,
    required this.onTocca,
    this.onRilascia,
    this.attiva = true,
    this.colorePieno = Colori.testo92,
    this.coloreVuoto = Colori.vetroPiccolo,
  });

  final double larghezza;
  final double altezza;

  /// Percentuale, 0–100.
  final double valore;
  final ValueChanged<double> onTocca;

  /// Fine del gesto: qui si chiude il valore vero, con un solo avviso allo
  /// stato invece di uno per ogni pixel.
  final VoidCallback? onRilascia;

  final bool attiva;
  final Color colorePieno;
  final Color coloreVuoto;

  @override
  State<BarraVerticale> createState() => _BarraVerticaleState();
}

class _BarraVerticaleState extends State<BarraVerticale> {
  /// Il valore che si vede: nasce dallo stato e poi segue il dito.
  late final ValueNotifier<double> _vivo =
      ValueNotifier<double>(widget.valore);

  Timer? _pausa;
  double? _inSospeso;
  bool _trascino = false;

  @override
  void didUpdateWidget(covariant BarraVerticale vecchio) {
    super.didUpdateWidget(vecchio);
    // Da fuori (ripristino, altro comando) il valore cambia: si segue, ma non
    // mentre il dito sta trascinando.
    if (!_trascino && widget.valore != _vivo.value) {
      _vivo.value = widget.valore;
    }
  }

  @override
  void dispose() {
    _pausa?.cancel();
    _vivo.dispose();
    super.dispose();
  }

  double _daPosizione(Offset posizione) {
    final y = posizione.dy.clamp(0.0, widget.altezza);
    return (100 - y / widget.altezza * 100).clamp(0.0, 100.0);
  }

  void _aggiorna(Offset posizione) {
    if (!widget.attiva) return;
    final valore = _daPosizione(posizione);
    _vivo.value = valore;
    _inSospeso = valore;
    if (_pausa == null) _invia();
  }

  void _invia() {
    final valore = _inSospeso;
    if (valore == null) return;
    _inSospeso = null;
    widget.onTocca(valore);
    _pausa = Timer(const Duration(milliseconds: 90), () {
      _pausa = null;
      if (_inSospeso != null) _invia();
    });
  }

  void _fine() {
    _trascino = false;
    _invia();
    widget.onRilascia?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _aggiorna(d.localPosition),
      onVerticalDragStart: (d) {
        _trascino = true;
        _aggiorna(d.localPosition);
      },
      onVerticalDragUpdate: (d) => _aggiorna(d.localPosition),
      onVerticalDragEnd: (_) => _fine(),
      onVerticalDragCancel: _fine,
      child: SizedBox(
        width: widget.larghezza,
        height: widget.altezza,
        // Il riempimento ha un livello suo: muovendolo non si ridisegna il
        // pannello intero che lo contiene.
        child: RepaintBoundary(
          child: ValueListenableBuilder<double>(
            valueListenable: _vivo,
            builder: (context, valore, _) => _Riempimento(
              raggio: widget.larghezza / 2,
              verticale: true,
              valore: valore,
              attiva: widget.attiva,
              colorePieno: widget.colorePieno,
              coloreVuoto: widget.coloreVuoto,
              durata: Duration.zero,
            ),
          ),
        ),
      ),
    );
  }
}

/// Il riempimento di una barra, orizzontale o verticale: un solo posto, così le
/// due barre si muovono allo stesso modo (200 ms, curva d'uscita).
class _Riempimento extends StatelessWidget {
  const _Riempimento({
    required this.raggio,
    required this.valore,
    required this.attiva,
    required this.colorePieno,
    required this.coloreVuoto,
    this.verticale = false,
    this.durata = Misure.stato,
  });

  final double raggio;
  final double valore;
  final bool attiva;
  final Color colorePieno;
  final Color coloreVuoto;

  /// Vero per le barre che crescono dal basso in alto.
  final bool verticale;

  /// Durata dell'animazione: zero quando il valore segue il dito.
  final Duration durata;

  /// Il riempimento alla percentuale data, senza animazione: la strada veloce
  /// quando il valore segue il dito.
  Widget _pieno(double t) {
    if (t <= 0) return const SizedBox.shrink();
    return FractionallySizedBox(
      alignment: verticale ? Alignment.bottomCenter : Alignment.centerLeft,
      widthFactor: verticale ? 1 : t,
      heightFactor: verticale ? t : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: attiva ? colorePieno : Colori.spenta,
          borderRadius: BorderRadius.circular(raggio),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = (valore / 100).clamp(0.0, 1.0);

    // A durata zero non serve un `TweenAnimationBuilder`: senza controller non
    // si accoda un frame in più a ogni passata del dito.
    if (durata == Duration.zero) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: coloreVuoto,
          borderRadius: BorderRadius.circular(raggio),
        ),
        child: _pieno(t),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: coloreVuoto,
        borderRadius: BorderRadius.circular(raggio),
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: t),
        duration: durata,
        curve: CurveMovimento.uscita,
        builder: (context, animato, _) => _pieno(animato),
      ),
    );
  }
}
