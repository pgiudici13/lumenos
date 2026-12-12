import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Orologio analogico: solo linee su un quadrante vuoto.
///
/// Niente vetro, niente ombra, niente sfocatura: il quadrante è un contorno
/// sottile, le tacche sono linee chiare e le lancette sono due segmenti con il
/// perno. È disegnato con un `CustomPainter` (una sola passata di pixel).
///
/// L'ora arriva dallo stato, che cambia allo scatto del minuto: nessun
/// movimento in loop, solo un ridisegno al minuto con le lancette animate verso
/// la posizione nuova.
class OrologioAnalogico extends StatelessWidget {
  const OrologioAnalogico({
    super.key,
    required this.ora,
    required this.diametro,
    required this.colore,
    this.spessore = FontWeight.w200,
    this.famiglia = '',
  });

  final String ora;
  final double diametro;
  final Color colore;
  final FontWeight spessore;

  /// Non usato dal disegno: c'è per coerenza con gli altri formati.
  final String famiglia;

  @override
  Widget build(BuildContext context) {
    final pezzi = ora.split(':');
    final ore = int.tryParse(pezzi.first) ?? 0;
    final minuti = pezzi.length > 1 ? (int.tryParse(pezzi.last) ?? 0) : 0;

    return SizedBox(
      width: diametro,
      height: diametro,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: ore % 12 + minuti / 60),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, posizioneOre, _) {
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(end: minuti.toDouble()),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, posizioneMinuti, _) {
              return CustomPaint(
                painter: _Quadrante(
                  ore: posizioneOre,
                  minuti: posizioneMinuti,
                  colore: colore,
                  spessore: spessore == FontWeight.w200 ? 3 : 5,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _Quadrante extends CustomPainter {
  const _Quadrante({
    required this.ore,
    required this.minuti,
    required this.colore,
    required this.spessore,
  });

  final double ore;
  final double minuti;
  final Color colore;
  final double spessore;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final raggio = math.min(size.width, size.height) / 2 - 1;

    // Contorno: 1 px, non un pannello di vetro.
    canvas.drawCircle(
      centro,
      raggio,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = colore.withValues(alpha: 0.22),
    );

    // Tacche: 60, quelle delle ore più lunghe e più chiare.
    for (var i = 0; i < 60; i++) {
      final angolo = i * math.pi / 30 - math.pi / 2;
      final ora = i % 5 == 0;
      final lunghezza = ora ? raggio * 0.085 : raggio * 0.032;
      final inizio = centro +
          Offset(math.cos(angolo), math.sin(angolo)) * (raggio - 10 - lunghezza);
      final fine =
          centro + Offset(math.cos(angolo), math.sin(angolo)) * (raggio - 10);
      canvas.drawLine(
        inizio,
        fine,
        Paint()
          ..strokeWidth = ora ? 2 : 1
          ..strokeCap = StrokeCap.round
          ..color = ora
              ? colore.withValues(alpha: 0.5)
              : colore.withValues(alpha: 0.18),
      );
    }

    _lancetta(
      canvas,
      centro,
      angolo: ore * math.pi / 6 - math.pi / 2,
      lunghezza: raggio * 0.5,
      larghezza: spessore + 1,
      colore: colore.withValues(alpha: 0.9),
    );
    _lancetta(
      canvas,
      centro,
      angolo: minuti * math.pi / 30 - math.pi / 2,
      lunghezza: raggio * 0.76,
      larghezza: spessore,
      colore: colore.withValues(alpha: 0.72),
    );

    canvas.drawCircle(
      centro,
      spessore + 2,
      Paint()..color = colore.withValues(alpha: 0.9),
    );
  }

  void _lancetta(
    Canvas canvas,
    Offset centro, {
    required double angolo,
    required double lunghezza,
    required double larghezza,
    required Color colore,
  }) {
    final fine =
        centro + Offset(math.cos(angolo), math.sin(angolo)) * lunghezza;
    canvas.drawLine(
      centro,
      fine,
      Paint()
        ..strokeWidth = larghezza
        ..strokeCap = StrokeCap.round
        ..color = colore,
    );
  }

  @override
  bool shouldRepaint(_Quadrante oldDelegate) =>
      oldDelegate.ore != ore ||
      oldDelegate.minuti != minuti ||
      oldDelegate.colore != colore ||
      oldDelegate.spessore != spessore;
}
