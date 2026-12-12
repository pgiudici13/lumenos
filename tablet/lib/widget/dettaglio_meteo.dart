import 'package:flutter/material.dart';

import '../formati.dart';
import '../stato/stato.dart';
import '../tema/misure.dart';
import 'widget_meteo.dart';

/// Dettaglio del meteo, aperto dal widget della griglia o dalla tendina delle
/// app.
///
/// In alto la scena del tempo: un cielo che cambia colore con la condizione,
/// un bagliore tenue e il velo scuro in basso per il testo. Niente sole
/// disegnato, niente nuvole a pallini, niente gocce: è lo sfondo della scena,
/// non un disegno.
///
/// I dati arrivano dal backend: quando il backend non risponde il pannello lo
/// dice, invece di far finta di niente.
class DettaglioMeteo extends StatelessWidget {
  const DettaglioMeteo({super.key, required this.dati});

  final StatoSchermo dati;

  @override
  Widget build(BuildContext context) {
    final meteo = dati.meteo;
    final condizione = nomiMeteo[meteo.icona] ?? '—';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ------------------------------------------------------------- scena
        SizedBox(
          height: 210,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Raggi.pannello),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _Scena(icona: meteo.icona)),
                Positioned(
                  left: 28,
                  bottom: 24,
                  right: 28,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        gradi(meteo.temperatura),
                        style: Testi.numero(120),
                        maxLines: 1,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        condizione,
                        style: Testi.etichetta(Colori.testo92),
                        maxLines: 1,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${dati.luogo} · ${meteo.valido ? 'aggiornato ${meteo.aggiornato}' : 'nessun dato'}',
                        style: Testi.didascalia(Colori.testo64),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // ----------------------------------------------------------- dettagli
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _Dettaglio(
                    etichetta: 'Percepita',
                    valore: gradi(meteo.percepita),
                    icona: Icons.thermostat,
                  ),
                  const SizedBox(width: 16),
                  _Dettaglio(
                    etichetta: 'Min / max',
                    valore: '${gradi(meteo.min)} / ${gradi(meteo.max)}',
                    icona: Icons.swap_vert,
                  ),
                  const SizedBox(width: 16),
                  _Dettaglio(
                    etichetta: 'Vento',
                    valore: vento(meteo.vento),
                    icona: Icons.air,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _Dettaglio(
                    etichetta: 'Umidità',
                    valore: '${meteo.umidita.round()} %',
                    icona: Icons.water_drop_outlined,
                  ),
                  const SizedBox(width: 16),
                  _Dettaglio(
                    etichetta: 'Pioggia',
                    valore: meteo.precipitazioni == 0
                        ? '0 mm/h'
                        : '${meteo.precipitazioni.toStringAsFixed(1)} mm/h',
                    icona: Icons.grain,
                  ),
                  const SizedBox(width: 16),
                  _Dettaglio(
                    etichetta: 'Alba / tramonto',
                    valore: '${meteo.alba} / ${meteo.tramonto}',
                    icona: Icons.wb_twilight,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      dati.backendRaggiungibile
                          ? 'Dati dal backend, aggiornati da lui. Il tablet li disegna e basta.'
                          : 'Backend non collegato: questi sono dati di prova. Il meteo vero lo prenderà il backend.',
                      style: Testi.didascalia(
                        dati.backendRaggiungibile
                            ? Colori.testo40
                            : Colori.nonRaggiungibile,
                      ),
                      maxLines: 2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Dettaglio extends StatelessWidget {
  const _Dettaglio({
    required this.etichetta,
    required this.valore,
    required this.icona,
  });

  final String etichetta;
  final String valore;
  final IconData icona;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icona, size: 20, color: Colori.testo40),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    etichetta,
                    style: Testi.didascalia(Colori.testo40),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                valore,
                style: Testi.numero(40, peso: FontWeight.w300),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La scena del tempo: **solo** un cielo con gradiente, un bagliore tenue che
/// prende il colore della condizione e il velo scuro sotto il testo.
///
/// Prima qui c'erano sole, nuvolette tonde, gocce, fiocchi e un fulmine
/// disegnati a mano: sembravano adesivi sopra il vetro. Il pannello resta
/// quello che è, una scena, e non un disegno.
class _Scena extends CustomPainter {
  const _Scena({required this.icona});

  final IconaMeteo icona;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Cielo.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _cielo(),
        ).createShader(rect),
    );

    // Bagliore: un solo cerchio molto largo in alto a destra, tenue.
    final tinta = _tinta();
    final centro = Offset(size.width * 0.84, size.height * 0.06);
    final raggio = size.height * 1.05;
    canvas.drawCircle(
      centro,
      raggio,
      Paint()
        ..shader = RadialGradient(
          colors: [
            tinta.withValues(alpha: 0.42),
            tinta.withValues(alpha: 0.12),
            tinta.withValues(alpha: 0),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(Rect.fromCircle(center: centro, radius: raggio)),
    );

    // Velo in basso: serve al testo, senza tagliarlo.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(0, 0.1),
          end: Alignment.bottomCenter,
          colors: [Color(0x00080D16), Color(0x8C080D16)],
        ).createShader(rect),
    );

    // Bordo di 1 px, come i pannelli di vetro.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
        const Radius.circular(Raggi.pannello - 0.5),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colori.bordo,
    );
  }

  /// Il cielo di ogni condizione: sempre scuro, appena colorato.
  List<Color> _cielo() {
    switch (icona) {
      case IconaMeteo.sereno:
        return const [Color(0xFF33465C), Color(0xFF1E2A36), Color(0xFF121A24)];
      case IconaMeteo.pocoNuvoloso:
        return const [Color(0xFF2F4054), Color(0xFF1D2835), Color(0xFF111922)];
      case IconaMeteo.neve:
        return const [Color(0xFF35424F), Color(0xFF232D38), Color(0xFF161D25)];
      case IconaMeteo.temporale:
        return const [Color(0xFF272538), Color(0xFF1A1926), Color(0xFF0F0F15)];
      case IconaMeteo.nebbia:
        return const [Color(0xFF333B45), Color(0xFF222932), Color(0xFF151A20)];
      default:
        return const [Color(0xFF2D3947), Color(0xFF1C2530), Color(0xFF111820)];
    }
  }

  /// Il colore del bagliore: caldo col sereno, freddo con nuvole e pioggia.
  Color _tinta() {
    switch (icona) {
      case IconaMeteo.sereno:
        return const Color(0xFFF2D9B0);
      case IconaMeteo.pocoNuvoloso:
        return const Color(0xFFA8BFD4);
      case IconaMeteo.nebbia:
        return const Color(0xFFB6C0CA);
      case IconaMeteo.neve:
        return const Color(0xFFDAE7F2);
      case IconaMeteo.pioggia:
      case IconaMeteo.rovesci:
        return const Color(0xFF8FB4CE);
      case IconaMeteo.temporale:
        return const Color(0xFF9A90D0);
      default:
        return const Color(0xFF93A6B8);
    }
  }

  @override
  bool shouldRepaint(_Scena oldDelegate) => oldDelegate.icona != icona;
}
