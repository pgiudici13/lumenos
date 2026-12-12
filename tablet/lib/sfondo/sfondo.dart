import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';

/// Sfondo dello schermo: un'immagine 1280 × 800 già sfocata, oppure il
/// gradiente locale. Cambio con dissolvenza incrociata di 600 ms e parallasse
/// di 24 px durante lo scorrimento.
///
/// La parallasse segue una sinusoide del giro delle tre pagine: è continua
/// anche quando si passa dall'ultima pagina alla prima, quindi lo sfondo non
/// salta e non lascia mai scoperto il bordo dello schermo (la barra nera).
///
/// Nella tappa del collegamento l'immagine arriva dal backend
/// (`/sfondo?v=<n>`); qui arriva da `assets/sfondo/`, con la stessa forma.
class Sfondo extends StatelessWidget {
  const Sfondo({super.key, required this.aspetto, this.controllo});

  final Aspetto aspetto;
  final PageController? controllo;

  /// 1.06 dà 38 px di margine su ogni lato: più della parallasse, così il
  /// bordo dell'immagine non entra mai nello schermo.
  static const double _scala = 1.06;
  static const double _parallasse = 24;

  /// Posizione nel ciclo delle tre pagine, così il parallasse non cresce con
  /// lo scorrimento in loop.
  static const double _pagine = 3;

  double _pagina() {
    final c = controllo;
    if (c == null || !c.hasClients) return 0;
    return (c.page ?? 0) % _pagine;
  }

  @override
  Widget build(BuildContext context) {
    final scena = AnimatedSwitcher(
      duration: Stato().anim(Misure.sfondo),
      switchInCurve: CurveMovimento.dissolvenza,
      switchOutCurve: CurveMovimento.dissolvenza,
      layoutBuilder: (attuale, precedenti) => Stack(
        fit: StackFit.expand,
        children: [
          ...precedenti,
          if (attuale != null) attuale,
        ],
      ),
      child: KeyedSubtree(
        key: ValueKey('${aspetto.nomeSfondo}-${aspetto.versioneSfondo}'),
        child: _Strato(nome: aspetto.nomeSfondo),
      ),
    );

    return RepaintBoundary(
      child: ColoredBox(
        color: Colori.base,
        child: AnimatedBuilder(
          animation: controllo ?? kAlwaysCompleteAnimation,
          // Il disegno sta dentro un `RepaintBoundary`: durante lo scorrimento
          // cambia solo la trasformazione del livello, non si ridisegnano
          // sfondo, velo e tinta a ogni frame.
          child: RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                scena,
                const IgnorePointer(child: _Velo()),
                // Tinta personale scelta nelle impostazioni: copre lo sfondo
                // solo quanto dice l'intensità.
                if (aspetto.tinta != 'nessuna')
                  IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: aspetto.intensitaTinta / 100,
                      duration: Stato().anim(Misure.stato),
                      curve: CurveMovimento.dissolvenza,
                      child: ColoredBox(color: Colori.tinta(aspetto.tinta)),
                    ),
                  ),
              ],
            ),
          ),
          builder: (context, child) {
            final fase = _pagina() / _pagine * 2 * math.pi;
            return Transform.translate(
              offset: Offset(math.sin(fase) * _parallasse, 0),
              child: Transform.scale(scale: _scala, child: child),
            );
          },
        ),
      ),
    );
  }
}

class _Strato extends StatelessWidget {
  const _Strato({required this.nome});

  final String nome;

  @override
  Widget build(BuildContext context) {
    if (nome == 'gradiente') return const _Gradiente();

    // `SizedBox.expand` tiene l'immagine a tutta tela anche mentre si carica
    // e anche se il file manca (in quel caso si vede il gradiente).
    return SizedBox.expand(
      child: Image.asset(
        'assets/sfondo/$nome.jpg',
        fit: BoxFit.cover,
        filterQuality: FilterQuality.low,
        gaplessPlayback: true,
        errorBuilder: (context, error, stack) => const _Gradiente(),
      ),
    );
  }
}

/// Sfondo di riserva: due macchie di colore desaturate. Nessuna sfocatura
/// calcolata qui: il gradiente è già morbido per costruzione.
class _Gradiente extends StatelessWidget {
  const _Gradiente();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.55, -0.35),
          radius: 1.1,
          colors: [Color(0xFF22303C), Color(0xFF121820), Color(0xFF07080C)],
          stops: [0, 0.55, 1],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.8, 0.9),
            radius: 1.2,
            colors: [Color(0x33231C12), Color(0x00000000)],
            stops: [0, 1],
          ),
        ),
      ),
    );
  }
}

/// Velo di leggerezza: 30 % in basso e in alto, più chiaro al centro. Il
/// backend applica lo stesso velo prima di sfocare.
class _Velo extends StatelessWidget {
  const _Velo();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x59080B10), Colori.veloSfondo, Color(0x6B080B10)],
          stops: [0, 0.5, 1],
        ),
      ),
    );
  }
}
