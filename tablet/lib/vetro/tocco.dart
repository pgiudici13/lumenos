import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';

/// Tocco con conferma visiva: il controllo scende a 0.98 per 120 ms, come da
/// guida. Usa solo `Transform.scale` (nessun cambio di layout).
class Tocco extends StatefulWidget {
  const Tocco({
    super.key,
    required this.child,
    this.onTocco,
    this.scala = 0.98,
    this.attivo = true,
    this.etichetta,
  });

  final Widget child;
  final VoidCallback? onTocco;
  final double scala;
  final bool attivo;
  final String? etichetta;

  @override
  State<Tocco> createState() => _ToccoState();
}

class _ToccoState extends State<Tocco> {
  bool _premuto = false;

  void _giu() {
    if (!widget.attivo || widget.onTocco == null) return;
    setState(() => _premuto = true);
  }

  void _su() {
    if (!_premuto) return;
    setState(() => _premuto = false);
    widget.onTocco?.call();
  }

  void _annulla() {
    if (!_premuto) return;
    setState(() => _premuto = false);
  }

  @override
  Widget build(BuildContext context) {
    final scala = _premuto ? widget.scala : 1.0;

    return Semantics(
      button: widget.onTocco != null,
      label: widget.etichetta,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _giu(),
        onTapUp: (_) => _su(),
        onTapCancel: _annulla,
        child: AnimatedScale(
          scale: scala,
          duration: Stato().anim(Misure.pressione),
          curve: CurveMovimento.uscita,
          child: widget.child,
        ),
      ),
    );
  }
}
