import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';

/// Comparsa di un pannello, come da guida `liquid-glass`: opacità da 0 a 1,
/// 16 px dal basso, 480 ms con curva a molla, 100 ms fra un pannello e il
/// successivo. Con "riduci movimento" la durata è zero e il pannello è subito
/// al suo posto.
class Comparsa extends StatefulWidget {
  const Comparsa({
    super.key,
    required this.child,
    this.indice = 0,
    this.attiva = true,
  });

  final Widget child;

  /// Ordine di comparsa: ogni pannello parte 100 ms dopo il precedente.
  final int indice;

  final bool attiva;

  @override
  State<Comparsa> createState() => _ComparsaState();
}

class _ComparsaState extends State<Comparsa>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controllo;
  late final Animation<double> _curva;

  @override
  void initState() {
    super.initState();
    final durata = widget.attiva
        ? Stato().anim(Misure.comparsa)
        : Duration.zero;
    _controllo = AnimationController(duration: durata, vsync: this);
    _curva = CurvedAnimation(
      parent: _controllo,
      curve: CurveMovimento.comparsa,
    );
    final ritardo = Misure.cascata * widget.indice.clamp(0, 6);
    if (durata == Duration.zero) {
      _controllo.value = 1;
    } else if (ritardo == Duration.zero) {
      _controllo.forward();
    } else {
      Future<void>.delayed(ritardo, () {
        if (mounted) _controllo.forward();
      });
    }
  }

  @override
  void dispose() {
    _controllo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curva,
      child: widget.child,
      builder: (context, child) {
        final t = _curva.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, Misure.comparsaY * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}
