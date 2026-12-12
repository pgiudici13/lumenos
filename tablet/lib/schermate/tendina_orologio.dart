import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/font_corrente.dart';
import '../tema/misure.dart';
import '../vetro/barra_tocco.dart';
import '../vetro/pillola.dart';
import '../vetro/pulsante_tondo.dart';
import '../vetro/vetro.dart';

/// Pannello dell'orologio: si apre toccando il quadrante mentre la Home è in
/// modifica.
///
/// Sta **sopra** la Home, non è una pagina: sotto resta lo sfondo e il blocco
/// che si sta sistemando, non ci sono impostazioni. Si chiude con la X, con
/// "Fatto" o con un tocco sul velo scuro, e si torna esattamente a prima.
class TendinaOrologio extends StatelessWidget {
  const TendinaOrologio({
    super.key,
    required this.dati,
    required this.onChiudi,
  });

  final StatoSchermo dati;
  final VoidCallback onChiudi;

  static const double larghezza = 980;
  static const double altezza = 604;

  @override
  Widget build(BuildContext context) {
    // Entrata morbida: il pannello compare crescendo di un soffio, invece di
    // apparire di colpo.
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Stato().anim(Misure.comparsa),
      curve: CurveMovimento.comparsa,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.97 + 0.03 * t, child: child),
      ),
      child: _pannello(),
    );
  }

  Widget _pannello() {
    final o = dati.orologio;

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onChiudi,
          child: const ColoredBox(color: Color(0x8C000000)),
        ),
        Center(
          child: GestureDetector(
            // Il pannello assorbe i tocchi anche negli spazi vuoti: senza
            // questo, un tocco sul bordo chiudeva la tendina per sbaglio.
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: SizedBox(
              width: larghezza,
              height: altezza,
              child: Vetro(
                raggio: Raggi.blocco,
                opaco: true,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 22, 28, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          PulsanteTondo(
                            icona: Icons.close,
                            diametro: 48,
                            etichetta: "Chiudi l'orologio",
                            onTocco: onChiudi,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Orologio',
                                  style: Testi.titolo(Colori.testo),
                                  maxLines: 1,
                                ),
                                Text(
                                  "Le impostazioni dell'orologio, qui sopra la Home",
                                  style: Testi.didascalia(Colori.testo32),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Pillola(
                            testo: 'Fatto',
                            icona: Icons.check,
                            attivo: false,
                            onTocco: onChiudi,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Riga(
                                etichetta: 'Formato',
                                children: [
                                  for (final f in FormatoOrologio.tutti)
                                    _pillola(
                                      FormatoOrologio.etichette[f.name] ??
                                          f.name,
                                      attivo: o.formato == f,
                                      onTocco: () =>
                                          Stato().impostaOrologio(formato: f),
                                    ),
                                ],
                              ),
                              _Riga(
                                etichetta: 'Carattere',
                                children: [
                                  _pillola(
                                    'Schermo',
                                    attivo: o.famiglia.isEmpty,
                                    onTocco: () =>
                                        Stato().impostaOrologio(famiglia: ''),
                                  ),
                                  for (final f in FontCorrente.nomi)
                                    _pillola(
                                      FontCorrente.breve(f),
                                      attivo: o.famiglia == f,
                                      famiglia: f,
                                      onTocco: () =>
                                          Stato().impostaOrologio(famiglia: f),
                                    ),
                                ],
                              ),
                              _Riga(
                                etichetta: 'Dimensione',
                                children: [
                                  BarraTocco(
                                    larghezza: 300,
                                    valore: (o.dimensione - 64) / 112 * 100,
                                    onTocca: (v) => Stato().impostaOrologio(
                                      dimensione: 64 + v / 100 * 112,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  _valore('${o.dimensione.round()}'),
                                ],
                              ),
                              _Riga(
                                etichetta: 'Peso',
                                children: [
                                  for (final peso in const [200, 300, 400])
                                    _pillola(
                                      '$peso',
                                      attivo: o.peso == peso,
                                      onTocco: () =>
                                          Stato().impostaOrologio(peso: peso),
                                    ),
                                ],
                              ),
                              _Riga(
                                etichetta: 'Ore',
                                children: [
                                  _pillola(
                                    '24 ore',
                                    attivo: o.ore24,
                                    onTocco: () =>
                                        Stato().impostaOrologio(ore24: true),
                                  ),
                                  _pillola(
                                    '12 ore',
                                    attivo: !o.ore24,
                                    onTocco: () =>
                                        Stato().impostaOrologio(ore24: false),
                                  ),
                                ],
                              ),
                              _Riga(
                                etichetta: 'Colore',
                                children: [
                                  _colore('Bianco', Colori.testo92, o.colore),
                                  _colore('Ambra', Colori.accesa, o.colore),
                                  _colore('Blu', Colori.blu, o.colore),
                                  _colore('Menta', Colori.menta, o.colore),
                                  _colore(
                                    'Rosa',
                                    Colori.coloreLuce('rosa'),
                                    o.colore,
                                  ),
                                ],
                              ),
                              _Riga(
                                etichetta: 'Allineamento',
                                children: [
                                  _pillola(
                                    'Centro',
                                    attivo: !o.aSinistra,
                                    onTocco: () => Stato().impostaOrologio(
                                      allineamento: 'centro',
                                    ),
                                  ),
                                  _pillola(
                                    'Sinistra',
                                    attivo: o.aSinistra,
                                    onTocco: () => Stato().impostaOrologio(
                                      allineamento: 'sinistra',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _pillola(
    String testo, {
    required VoidCallback onTocco,
    bool attivo = false,
    IconData? icona,
    String? famiglia,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 10, bottom: 10),
      child: Pillola(
        testo: testo,
        attivo: attivo,
        onTocco: onTocco,
        icona: icona,
        famiglia: famiglia,
      ),
    );
  }

  Widget _colore(String nome, Color colore, Color attuale) {
    return Padding(
      padding: const EdgeInsets.only(right: 10, bottom: 10),
      child: Pillola(
        testo: nome,
        attivo: attuale == colore,
        onTocco: () => Stato().impostaColoreOrologio(colore),
      ),
    );
  }

  Widget _valore(String testo) {
    return SizedBox(
      width: 88,
      child: Text(testo, style: Testi.didascalia(Colori.testo40), maxLines: 1),
    );
  }
}

class _Riga extends StatelessWidget {
  const _Riga({required this.etichetta, required this.children});

  final String etichetta;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                etichetta,
                style: Testi.didascalia(Colori.testo64),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Wrap(children: children)),
        ],
      ),
    );
  }
}
