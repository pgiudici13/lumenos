import 'dart:ui';

import 'package:flutter/material.dart';

import '../tema/misure.dart';
import '../tema/movimento_schermo.dart';
import '../tema/vetro_corrente.dart';

/// Pannello di vetro, secondo `docs/LIQUID-GLASS.md`.
///
/// Strato per strato, dal fondo:
/// 1. **sfocatura leggera** di quello che sta dietro (`BackdropFilter`, sigma
///    6, solo da fermo): si deve sentire appena, non essere un effetto;
/// 2. tinta scura traslucida con il velo bianco già dentro, in **un solo
///    gradiente**: un livello in meno da disegnare per pannello;
/// 3. il contenuto;
/// 4. bordo di 1 px.
///
/// In movimento il filtro non entra proprio nell'albero: il pannello è solo
/// traslucido. È la differenza che si sente sul tablet, dove un
/// `BackdropFilter` che cambia sotto il dito costa frame.
///
/// "Vetro leggero" nelle impostazioni tiene `sigma` a 0 anche da fermo, e il
/// centro di controllo non sfoca mai: `senzaSfocatura: true`.
class Vetro extends StatelessWidget {
  const Vetro({
    super.key,
    required this.child,
    this.raggio = Raggi.pannello,
    this.piccolo = false,
    this.ombra = true,
    this.opaco = false,
    this.senzaSfocatura = false,
  });

  final Widget child;
  final double raggio;

  /// Vero per i controlli piccoli: vetro un po' più denso, così si stacca dal
  /// pannello che lo contiene.
  final bool piccolo;

  final bool ombra;

  /// Vetro denso, quasi pieno: per tendine e widget aperti, che devono staccarsi
  /// dal contenuto che resta dietro.
  final bool opaco;

  /// Vero per non sfocare mai, nemmeno da fermo: centro di controllo.
  final bool senzaSfocatura;

  /// Tinta con il velo bianco già composto: da tinta + velo (2 livelli) a uno.
  static final List<Color> _normale = [
    Color.alphaBlend(Colori.veloAlto, Colori.vetroAlto),
    Color.alphaBlend(Colori.veloBasso, Colori.vetroBasso),
  ];
  static final List<Color> _piccolo = [
    Color.alphaBlend(Colori.veloAlto, Colori.vetroPiccoloAlto),
    Color.alphaBlend(Colori.veloBasso, Colori.vetroPiccoloBasso),
  ];
  static final List<Color> _opaco = [
    Color.alphaBlend(Colori.veloAlto, Colori.vetroOpacoAlto),
    Color.alphaBlend(Colori.veloBasso, Colori.vetroOpacoBasso),
  ];

  List<Color> get _colori => opaco
      ? _opaco
      : piccolo
          ? _piccolo
          : _normale;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(raggio);

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          // Ombra ampia e tenue, come chiede la guida.
          boxShadow: ombra
              ? const [
                  BoxShadow(
                    color: Colori.ombra,
                    offset: Offset(0, 18),
                    blurRadius: 48,
                    spreadRadius: -12,
                  ),
                  BoxShadow(
                    color: Colori.ombraVicina,
                    offset: Offset(0, 2),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: senzaSfocatura
              ? _dentro(0)
              : ValueListenableBuilder<bool>(
                  valueListenable: MovimentoSchermo.inCorso,
                  builder: (context, muove, _) => _dentro(
                    muove
                        ? 0
                        : (piccolo
                            ? VetroCorrente.sfocatura * 0.6
                            : VetroCorrente.sfocatura),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _dentro(double sigma) {
    final radius = BorderRadius.circular(raggio);

    return Stack(
      children: [
        if (sigma > 0)
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: const SizedBox.expand(),
          ),
        // Tinta con il velo dentro: un solo livello.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _colori,
              ),
            ),
          ),
        ),
        // Contenuto.
        Positioned.fill(child: child),
        // Bordo.
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _BordoPainter(raggio: raggio)),
          ),
        ),
      ],
    );
  }
}

/// Bordo di 1 px con gradiente: chiaro in alto a sinistra, tenue in basso.
class _BordoPainter extends CustomPainter {
  const _BordoPainter({required this.raggio});

  final double raggio;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final esterno = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
      Radius.circular(raggio - 0.5),
    );

    canvas.drawRRect(
      esterno,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..isAntiAlias = true
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colori.bordoAlto, Colori.bordo, Colori.bordoBasso],
          stops: [0, 0.45, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_BordoPainter oldDelegate) => oldDelegate.raggio != raggio;
}

/// Separatore sottile fra due righe di una lista.
class Separatore extends StatelessWidget {
  const Separatore({super.key, this.rientro = 0});

  final double rientro;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: rientro, right: rientro),
      child: const SizedBox(
        height: 1,
        child: ColoredBox(color: Colori.separatore),
      ),
    );
  }
}
