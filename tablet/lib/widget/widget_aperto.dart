import 'package:flutter/material.dart';

import '../formati.dart';
import '../stato/stato.dart';
import '../tema/misure.dart';
import '../vetro/pulsante_tondo.dart';
import 'widget_meteo.dart';

/// Contenuto di un widget aperto, disegnato per stare largo.
///
/// Non è il widget della griglia ingrandito: ogni widget ha la sua veste da
/// aperto, con i numeri grandi e lo spazio usato bene. Così la scheda aperta
/// non sembra un pannello della griglia tirato per i bordi.
Widget costruisciAperto(VoceGriglia voce, StatoSchermo dati) {
  switch (voce.widget) {
    case 'orario':
      return _ApertoOrario(dati: dati);
    case 'data':
      return _ApertoData(dati: dati);
    case 'musica':
      return _ApertoMusica(musica: dati.musica);
    case 'temperatura':
      return _ApertoTemperatura(meteo: dati.meteo, luogo: dati.luogo);
    case 'titolo':
      return _ApertoTitolo(testo: voce.titolo ?? 'LumenOS');
    default:
      return _ApertoOrario(dati: dati);
  }
}

class _ApertoOrario extends StatelessWidget {
  const _ApertoOrario({required this.dati});

  final StatoSchermo dati;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              dati.ora,
              style: Testi.ora(200, FontWeight.w200, Colori.testo92),
              maxLines: 1,
            ),
          ),
        ),
        const SizedBox(width: 40),
        const SizedBox(
          width: 1,
          height: 140,
          child: ColoredBox(color: Colori.separatore),
        ),
        const SizedBox(width: 36),
        Expanded(
          flex: 2,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dati.data,
                style: Testi.etichetta(Colori.testo92),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                dati.luogo,
                style: Testi.didascalia(Colori.testo40),
                maxLines: 1,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(Icons.thermostat, size: 22, color: Colori.testo40),
                  const SizedBox(width: 8),
                  Text(
                    gradi(dati.meteo.temperatura),
                    style: Testi.etichetta(Colori.testo64),
                    maxLines: 1,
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

class _ApertoData extends StatelessWidget {
  const _ApertoData({required this.dati});

  final StatoSchermo dati;

  @override
  Widget build(BuildContext context) {
    final adesso = DateTime.now();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          dati.data,
          style: Testi.etichetta(Colori.testo64),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${adesso.day}',
            style: Testi.numero(150, colore: Colori.testo92),
            maxLines: 1,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${adesso.year}',
          style: Testi.didascalia(Colori.testo40),
          maxLines: 1,
        ),
      ],
    );
  }
}

class _ApertoMusica extends StatelessWidget {
  const _ApertoMusica({required this.musica});

  final Musica musica;

  @override
  Widget build(BuildContext context) {
    if (!musica.attiva) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text('Musica non configurata', style: Testi.valore()),
      );
    }

    final posizione = musica.durata.inSeconds == 0
        ? 0.0
        : (musica.posizione.inSeconds / musica.durata.inSeconds).clamp(0.0, 1.0);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: _CopertinaGrande(inRiproduzione: musica.inRiproduzione),
        ),
        const SizedBox(width: 32),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                musica.brano,
                style: Testi.titolo(Colori.testo92).copyWith(fontSize: 40),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                musica.artista,
                style: Testi.etichetta(Colori.testo64),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              _Progresso(posizione: posizione),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tempo(musica.posizione),
                      style: Testi.didascalia(Colori.testo40)),
                  Text(tempo(musica.durata),
                      style: Testi.didascalia(Colori.testo40)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  PulsanteTondo(
                    icona: Icons.skip_previous,
                    diametro: 60,
                    etichetta: 'Brano precedente',
                    onTocco: Stato().branoPrecedente,
                  ),
                  const SizedBox(width: 20),
                  PulsanteTondo(
                    icona:
                        musica.inRiproduzione ? Icons.pause : Icons.play_arrow,
                    diametro: 72,
                    attivo: musica.inRiproduzione,
                    etichetta: musica.inRiproduzione ? 'Pausa' : 'Riproduci',
                    onTocco: Stato().alternaMusica,
                  ),
                  const SizedBox(width: 20),
                  PulsanteTondo(
                    icona: Icons.skip_next,
                    diametro: 60,
                    etichetta: 'Brano seguente',
                    onTocco: Stato().branoSeguente,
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

class _CopertinaGrande extends StatelessWidget {
  const _CopertinaGrande({required this.inRiproduzione});

  final bool inRiproduzione;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Raggi.pannello),
        border: Border.all(color: Colori.bordo),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x1FF2D9B0), Color(0x14FFFFFF), Color(0x33000000)],
          stops: [0, 0.55, 1],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.graphic_eq,
          size: 96,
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
      height: 6,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colori.vetroPiccolo,
          borderRadius: BorderRadius.circular(3),
        ),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: posizione,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colori.accesa,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ),
    );
  }
}

class _ApertoTemperatura extends StatelessWidget {
  const _ApertoTemperatura({required this.meteo, required this.luogo});

  final Meteo meteo;
  final String luogo;

  @override
  Widget build(BuildContext context) {
    final icona = iconeMeteo[meteo.icona] ?? Icons.cloud_outlined;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              gradi(meteo.temperatura),
              style: Testi.numero(170, colore: Colori.testo92),
              maxLines: 1,
            ),
          ),
        ),
        const SizedBox(width: 32),
        Expanded(
          flex: 2,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icona, size: 48, color: Colori.testo64),
              const SizedBox(height: 12),
              Text(
                nomiMeteo[meteo.icona] ?? '—',
                style: Testi.etichetta(Colori.testo92),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(luogo, style: Testi.didascalia(Colori.testo40), maxLines: 1),
              const SizedBox(height: 12),
              Text(
                '${minMax(meteo.min, meteo.max)} · ${vento(meteo.vento)}',
                style: Testi.didascalia(Colori.testo40),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ApertoTitolo extends StatelessWidget {
  const _ApertoTitolo({required this.testo});

  final String testo;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        testo,
        style: Testi.titolo(Colori.testo92).copyWith(fontSize: 64, height: 1.2),
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
