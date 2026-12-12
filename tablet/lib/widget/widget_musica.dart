import 'package:flutter/material.dart';

import '../formati.dart';
import '../stato/stato.dart';
import '../tema/misure.dart';
import '../vetro/pulsante_tondo.dart';

/// Widget "musica": copertina, brano, posizione e comandi.
/// Lo stato della riproduzione vive sul tablet, come da `FUNZIONI.md` §7.
class WidgetMusica extends StatelessWidget {
  const WidgetMusica({super.key, required this.musica});

  final Musica musica;

  @override
  Widget build(BuildContext context) {
    if (!musica.attiva) {
      return Align(
        alignment: Alignment.topLeft,
        child: Text('Musica non configurata', style: Testi.didascalia()),
      );
    }

    final posizione = musica.durata.inSeconds == 0
        ? 0.0
        : musica.posizione.inSeconds / musica.durata.inSeconds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _Copertina(inRiproduzione: musica.inRiproduzione)),
        const SizedBox(height: 12),
        Text(
          musica.brano,
          style: Testi.etichetta(Colori.testo92),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          musica.artista,
          style: Testi.didascalia(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 12),
        _Progresso(posizione: posizione.clamp(0.0, 1.0)),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(tempo(musica.posizione), style: Testi.didascalia(Colori.testo32)),
            Text(tempo(musica.durata), style: Testi.didascalia(Colori.testo32)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            PulsanteTondo(
              icona: Icons.skip_previous,
              diametro: 56,
              etichetta: 'Brano precedente',
              onTocco: Stato().branoPrecedente,
            ),
            PulsanteTondo(
              icona: musica.inRiproduzione ? Icons.pause : Icons.play_arrow,
              diametro: 64,
              attivo: musica.inRiproduzione,
              etichetta: musica.inRiproduzione ? 'Pausa' : 'Riproduci',
              onTocco: Stato().alternaMusica,
            ),
            PulsanteTondo(
              icona: Icons.skip_next,
              diametro: 56,
              etichetta: 'Brano seguente',
              onTocco: Stato().branoSeguente,
            ),
          ],
        ),
      ],
    );
  }
}

class _Copertina extends StatelessWidget {
  const _Copertina({required this.inRiproduzione});

  final bool inRiproduzione;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Raggi.chip),
        border: Border.all(color: Colori.bordo),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x14F2D9B0), Color(0x0FFFFFFF), Color(0x22000000)],
          stops: [0, 0.5, 1],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.graphic_eq,
          size: 48,
          color: inRiproduzione ? Colori.accesa : Colori.spenta,
        ),
      ),
    );
  }
}

class _Progresso extends StatelessWidget {
  const _Progresso({required this.posizione});

  final double posizione;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colori.vetroPiccolo,
          borderRadius: BorderRadius.circular(2),
        ),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: posizione,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colori.accesa,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }
}
