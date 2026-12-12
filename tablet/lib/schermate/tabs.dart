import 'dart:async';

import 'package:flutter/material.dart';

import '../sfondo/sfondo.dart';
import '../stato/stato.dart';
import '../tema/misure.dart';
import '../tema/movimento_schermo.dart';
import 'cassetto.dart';
import 'centro_controllo.dart';
import 'griglia.dart';
import 'home.dart';
import 'impostazioni_pagina.dart';
import 'luci.dart';
import 'widget_espanso.dart';

/// Le tre pagine dello schermo: Home, griglia widget, luci.
/// Scorrimento orizzontale in loop: dopo l'ultima si torna alla prima.
///
/// Trascinando verso il basso si apre il centro di controllo. Trascinando
/// verso l'alto si apre il **cassetto delle app**: le app di LumenOS, la
/// cartella delle app di Android e la via per le impostazioni. Il cassetto si
/// chiude con la X in alto a destra.
///
/// Lo scorrimento verso l'alto è spento quando qualcosa è aperto o quando una
/// pagina è in modifica: lì il dito serve a spostare i widget, non a cambiare
/// schermata.
class TabsPage extends StatefulWidget {
  const TabsPage({super.key});

  @override
  State<TabsPage> createState() => _TabsPageState();
}

class _TabsPageState extends State<TabsPage> with TickerProviderStateMixin {
  static const List<String> _titoli = ['', 'Widget', 'Luci'];

  /// Pagine virtuali: si parte nel mezzo, così il loop non ha bordi.
  /// 50001 è un multiplo esatto di 3: la prima pagina è la Home.
  static const int _partenza = 50001;
  static const int _pagineVirtuali = 100000;

  final PageController _controllo = PageController(initialPage: _partenza);
  final GlobalKey<HomePageState> _home = GlobalKey<HomePageState>();

  late final AnimationController _tendinaControllo;
  late final AnimationController _espanso;

  int _indice = _partenza;
  int get _pagina => _indice % _titoli.length;

  bool _tendinaAttiva = false;
  double _trascinatoSu = 0;
  bool _modificaGriglia = false;
  bool _modificaHome = false;
  bool _pannelloOrologio = false;
  VoceGriglia? _voceEspansa;

  /// Da dove parte la scheda del widget: la tile che è stata toccata.
  Rect? _origineEspanso;

  /// La scheda è arrivata e sta ferma. Solo allora il vetro si sfoca: mai a
  /// metà strada, mai mentre si apre o si chiude.
  bool _espansoFermo = false;
  Timer? _pausaEspanso;

  double _trascinatoEspanso = 0;


  @override
  void initState() {
    super.initState();
    _tendinaControllo = AnimationController(
      vsync: this,
      duration: Misure.pagina,
    );
    _espanso = AnimationController(vsync: this, duration: Misure.comparsa)
      ..addStatusListener(_statoEspanso);
  }

  @override
  void dispose() {
    _pausaEspanso?.cancel();
    _controllo.dispose();
    _tendinaControllo.dispose();
    _espanso.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- tendine

  bool get _tendinaAperta => _tendinaControllo.value > 0;

  /// Vero quando il dito deve solo sistemare quello che è aperto.
  bool get _bloccato =>
      _voceEspansa != null ||
      _modificaGriglia ||
      _modificaHome ||
      _pannelloOrologio;

  void _inizioVerticale(DragStartDetails dettagli) {
    if (_bloccato) {
      _trascinatoEspanso = 0;
      return;
    }
    _tendinaControllo.stop();
    _tendinaAttiva = _tendinaControllo.value > 0;
    _trascinatoSu = 0;
  }

  void _aggiornaVerticale(DragUpdateDetails dettagli) {
    if (_bloccato) {
      // Con un widget aperto, trascinare verso il basso lo richiude.
      if (_voceEspansa != null && dettagli.delta.dy > 0) {
        _trascinatoEspanso += dettagli.delta.dy;
      }
      return;
    }

    MovimentoSchermo.tocca();
    final dy = dettagli.delta.dy;

    if (_tendinaAperta || _tendinaAttiva) {
      _tendinaControllo.value =
          (_tendinaControllo.value + dy / CentroControllo.altezza)
              .clamp(0.0, 1.0);
      return;
    }

    if (dy > 0.5) {
      _tendinaAttiva = true;
      _tendinaControllo.value =
          (_tendinaControllo.value + dy / CentroControllo.altezza)
              .clamp(0.0, 1.0);
    } else if (dy < -0.5) {
      // Verso l'alto: si conta, e al rilascio si apre la pagina.
      _trascinatoSu -= dy;
    }
  }

  void _fineVerticale(DragEndDetails dettagli) {
    if (_voceEspansa != null) {
      if (_trascinatoEspanso > 90) _chiudiEspanso();
      _trascinatoEspanso = 0;
      return;
    }
    if (_bloccato) return;

    final velocita = dettagli.velocity.pixelsPerSecond.dy;

    if (_tendinaAperta || _tendinaAttiva) {
      final durata = Stato().anim(Misure.pagina);
      final apri = velocita > 250 ||
          (_tendinaControllo.value > 0.3 && velocita > -250);
      if (apri) {
        _tendinaControllo.animateTo(1,
            duration: durata, curve: CurveMovimento.uscita);
      } else {
        _tendinaControllo.animateTo(0,
            duration: durata, curve: CurveMovimento.uscita);
      }
      _tendinaAttiva = false;
      return;
    }

    // Scorrimento verso l'alto: solo se non c'è niente aperto e nessuna
    // pagina in modifica. Basta un dito deciso, non serve tutto lo schermo.
    final su = _trascinatoSu;
    _trascinatoSu = 0;
    MovimentoSchermo.fermo();
    if (su > 80 || velocita < -700) _apriCassetto();
  }

  // ------------------------------------------------------------ cassetto app

  /// Apre la tendina delle app come pagina intera, con la sua entrata.
  void _apriCassetto() {
    MovimentoSchermo.fermo();
    _tendinaControllo.value = 0;
    _tendinaAttiva = false;

    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: Stato().anim(const Duration(milliseconds: 320)),
        reverseTransitionDuration:
            Stato().anim(const Duration(milliseconds: 260)),
        pageBuilder: (context, animazione, secondaria) {
          return ListenableBuilder(
            listenable: Stato(),
            builder: (context, _) => CassettoApp(
              dati: Stato().dati,
              onChiudi: () => Navigator.of(context).maybePop(),
              onImpostazioni: (sezione) {
                Navigator.of(context).pop();
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _apriImpostazioni(sezione);
                });
              },
              onVaiPagina: (pagina) {
                Navigator.of(context).pop();
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _vaiAllaPagina(pagina);
                });
              },
            ),
          );
        },
        transitionsBuilder: (context, animazione, secondaria, child) {
          // Sale dal basso: è la stessa direzione del gesto che l'ha aperta.
          final curva = CurveTween(curve: Curves.easeOutCubic);
          final entrata = curva.animate(animazione);
          return FadeTransition(
            opacity: entrata,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.08),
                end: Offset.zero,
              ).animate(entrata),
              child: child,
            ),
          );
        },
      ),
    );
  }

  /// Porta la pagina principale a un indice preciso, in modo animato.
  void _vaiAllaPagina(int pagina) {
    final base = _indice - _indice % _titoli.length;
    final destinazione = base + pagina;
    if (destinazione == _indice) return;
    _controllo.animateToPage(
      destinazione,
      duration: Stato().anim(Misure.pagina),
      curve: CurveMovimento.uscita,
    );
  }

  // ------------------------------------------------------------ impostazioni

  /// Apre le impostazioni come pagina intera, sulla sezione scelta.
  void _apriImpostazioni(int sezione) {
    MovimentoSchermo.fermo();
    _tendinaControllo.value = 0;
    _tendinaAttiva = false;

    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: Stato().anim(const Duration(milliseconds: 320)),
        reverseTransitionDuration:
            Stato().anim(const Duration(milliseconds: 260)),
        pageBuilder: (context, animazione, secondaria) {
          return ListenableBuilder(
            listenable: Stato(),
            builder: (context, _) => ImpostazioniPagina(
              dati: Stato().dati,
              sezioneIniziale: sezione,
              onChiudi: () => Navigator.of(context).pop(),
              onModificaHome: () {
                Navigator.of(context).pop();
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _home.currentState?.entraInModifica();
                });
              },
            ),
          );
        },
        transitionsBuilder: (context, animazione, secondaria, child) {
          final curva = CurveTween(curve: Curves.easeOutCubic);
          final entrata = curva.animate(animazione);
          return FadeTransition(
            opacity: entrata,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(entrata),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _chiudiTendina() {
    _tendinaControllo.animateTo(
      0,
      duration: Stato().anim(Misure.pagina),
      curve: CurveMovimento.uscita,
    );
  }

  // -------------------------------------------------------- widget espanso

  /// Apre il widget partendo dalla sua tile: la scheda si estende da lì.
  void _apriEspanso(VoceGriglia voce, Rect origine) {
    _chiudiTendina();
    MovimentoSchermo.tocca();
    _pausaEspanso?.cancel();
    setState(() {
      _origineEspanso = origine;
      _voceEspansa = voce;
      _espansoFermo = false;
    });
    _espanso.animateTo(1,
        duration: Stato().anim(Misure.comparsa), curve: CurveMovimento.comparsa);
  }

  /// La sfocatura entra **solo a scheda ferma**, e solo dopo una pausa: se
  /// l'animazione si interrompe o la scheda si richiude, resta spenta.
  void _statoEspanso(AnimationStatus stato) {
    if (stato == AnimationStatus.completed) {
      _pausaEspanso?.cancel();
      _pausaEspanso = Timer(Misure.pausaVetro, () {
        if (!mounted || _voceEspansa == null) return;
        MovimentoSchermo.fermo();
        setState(() => _espansoFermo = true);
      });
    } else if (stato == AnimationStatus.forward) {
      _pausaEspanso?.cancel();
      if (_espansoFermo) setState(() => _espansoFermo = false);
    }
  }

  Future<void> _chiudiEspanso() async {
    _pausaEspanso?.cancel();
    if (_espansoFermo) setState(() => _espansoFermo = false);
    await _espanso.animateTo(0,
        duration: Stato().anim(Misure.comparsa), curve: CurveMovimento.comparsa);
    if (mounted) setState(() => _voceEspansa = null);
    MovimentoSchermo.fermo();
  }

  // ------------------------------------------------------------------ build

  Widget _paginaPer(int indice, StatoSchermo dati) {
    switch (indice % _titoli.length) {
      case 0:
        return HomePage(
          key: _home,
          dati: dati,
          // La pressione lunga non apre più le impostazioni: porta alla
          // schermata di blocco, dove si sistema l'orologio e basta.
          onModifica: (v) {
            if (v != _modificaHome) setState(() => _modificaHome = v);
          },
          onPannello: (v) {
            if (v != _pannelloOrologio) setState(() => _pannelloOrologio = v);
          },
        );
      case 1:
        return GrigliaPage(
          dati: dati,
          onEspandi: _apriEspanso,
          onModifica: (v) {
            if (v != _modificaGriglia) setState(() => _modificaGriglia = v);
          },
        );
      default:
        return LuciPage(dati: dati);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colori.base,
      body: ListenableBuilder(
        listenable: Stato(),
        builder: (context, _) {
          final dati = Stato().dati;

          return GestureDetector(
              behavior: HitTestBehavior.translucent,
              // In modifica il dito non deve scorrere la pagina: lo prende il
              // blocco che si sta spostando.
              onVerticalDragStart: _bloccato ? null : _inizioVerticale,
              onVerticalDragUpdate: _bloccato ? null : _aggiornaVerticale,
              onVerticalDragEnd: _bloccato ? null : _fineVerticale,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Sfondo(aspetto: dati.aspetto, controllo: _controllo),
                  AnimatedBuilder(
                    animation: Listenable.merge([
                      _tendinaControllo,
                      _espanso,
                    ]),
                    builder: (context, child) {
                      final bloccato = _tendinaAperta || _voceEspansa != null;
                      return IgnorePointer(
                        ignoring: bloccato,
                        child: child,
                      );
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        NotificationListener<ScrollNotification>(
                          onNotification: (notifica) {
                            if (notifica is ScrollStartNotification ||
                                notifica is ScrollUpdateNotification) {
                              MovimentoSchermo.tocca();
                            } else if (notifica is ScrollEndNotification) {
                              MovimentoSchermo.fermo();
                            }
                            return false;
                          },
                          child: PageView.builder(
                            controller: _controllo,
                            // Con una pagina in modifica le pagine non
                            // scorrono: il trascinamento sposta il blocco.
                            physics: (_modificaHome || _modificaGriglia)
                                ? const NeverScrollableScrollPhysics()
                                : const ClampingScrollPhysics(),
                            itemCount: _pagineVirtuali,
                            onPageChanged: (indice) {
                              setState(() => _indice = indice);
                            },
                            itemBuilder: (context, indice) =>
                                _paginaPer(indice, dati),
                          ),
                        ),
                        Positioned(
                          left: Misure.margine,
                          right: Misure.margine,
                          top: Misure.intestazioneY,
                          height: 32,
                          child: _Intestazione(
                            titolo: _titoli[_pagina],
                            backendRaggiungibile: dati.backendRaggiungibile,
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          top: Misure.indicatoreY,
                          child: IgnorePointer(
                            child: _Indicatore(
                              pagina: _pagina,
                              totale: _titoli.length,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_voceEspansa != null) _costruisciEspanso(dati),
                  _costruisciTendina(dati),
                  // Luminosità dello schermo dal centro di controllo: un velo
                  // scuro, non la luminosità di sistema di Android. Non è
                  // animato: durante un trascinamento del cursore ogni frame
                  // ridisegnerebbe tutto lo schermo. `RepaintBoundary` lo tiene
                  // su un livello suo.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: ValueListenableBuilder<int>(
                          valueListenable: Stato().luminosita,
                          // A passi del 5 %: il velo occupa tutto lo schermo e
                          // ridipingerlo a ogni pixel costa un frame intero. Il
                          // valore vero, esatto, arriva al rilascio del dito.
                          builder: (context, luminosita, _) => ColoredBox(
                            color: Colori.base.withValues(
                              alpha:
                                  (100 - (luminosita / 5).round() * 5) / 100 * 0.55,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          );
        },
      ),
    );
  }

  Widget _costruisciEspanso(StatoSchermo dati) {
    final voce = _voceEspansa;
    if (voce == null) return const SizedBox.shrink();

    // La scheda ha la misura esatta del suo contenuto: l'animazione va dalla
    // tile toccata a quella misura, al centro dello schermo.
    final misura = WidgetEspanso.misuraPer(voce);
    final destinazione = Rect.fromCenter(
      center: const Offset(Misure.telaL / 2, Misure.telaA / 2),
      width: misura.width,
      height: misura.height,
    );
    final origine = _origineEspanso ?? destinazione;

    return AnimatedBuilder(
      animation: _espanso,
      builder: (context, _) {
        final t = CurveMovimento.comparsa.transform(_espanso.value.clamp(0.0, 1.0));
        final rect = Rect.lerp(origine, destinazione, t) ?? destinazione;

        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _chiudiEspanso,
              child: ColoredBox(color: Color.fromRGBO(0, 0, 0, 0.7 * t)),
            ),
            Positioned.fromRect(
              rect: rect,
              child: Opacity(
                opacity: t,
                child: WidgetEspanso(
                  voce: voce,
                  dati: dati,
                  sfocatura: _espansoFermo,
                  onChiudi: _chiudiEspanso,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _costruisciTendina(StatoSchermo dati) {
    return AnimatedBuilder(
      animation: _tendinaControllo,
      builder: (context, _) {
        final pc = _tendinaControllo.value;
        final attiva = pc > 0;

        return IgnorePointer(
          ignoring: !attiva,
          child: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _chiudiTendina,
                child: ColoredBox(color: Color.fromRGBO(0, 0, 0, 0.55 * pc)),
              ),
              Positioned(
                left: 24,
                right: 24,
                top: 24 + (1 - pc) * -(CentroControllo.altezza + 48),
                height: CentroControllo.altezza,
                child: CentroControllo(
                  dati: dati,
                  onChiudi: _chiudiTendina,
                  onImpostazioni: () {
                    _chiudiTendina();
                    _apriImpostazioni(0);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Intestazione extends StatelessWidget {
  const _Intestazione({
    required this.titolo,
    required this.backendRaggiungibile,
  });

  final String titolo;
  final bool backendRaggiungibile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AnimatedSwitcher(
            duration: Stato().anim(Misure.comparsa),
            switchInCurve: CurveMovimento.comparsa,
            switchOutCurve: CurveMovimento.comparsa,
            child: Align(
              key: ValueKey(titolo),
              alignment: Alignment.centerLeft,
              child: Text(
                titolo,
                style: Testi.etichetta(Colori.testo40),
                maxLines: 1,
              ),
            ),
          ),
        ),
        if (!backendRaggiungibile) const _RigaStato(),
      ],
    );
  }
}

class _RigaStato extends StatelessWidget {
  const _RigaStato();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colori.nonRaggiungibile,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Backend non raggiungibile',
          style: Testi.didascalia(Colori.nonRaggiungibile),
        ),
      ],
    );
  }
}

/// Tre puntini: quello attivo è una pillola di 32 × 8, gli altri un cerchio
/// di 8, distanza 16.
class _Indicatore extends StatelessWidget {
  const _Indicatore({required this.pagina, required this.totale});

  final int pagina;
  final int totale;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < totale; i++)
          AnimatedContainer(
            duration: Stato().anim(Misure.pagina),
            curve: CurveMovimento.uscita,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: i == pagina ? 32 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == pagina ? Colori.accesa : Colori.testo32,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
