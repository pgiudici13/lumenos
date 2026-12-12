import 'package:flutter/material.dart';

import '../formati.dart';
import '../stato/stato.dart';
import '../tema/misure.dart';
import '../tema/movimento_schermo.dart';
import '../vetro/comparsa.dart';
import '../vetro/pillola.dart';
import '../vetro/tocco.dart';
import '../widget/orologio_analogico.dart';
import '../widget/widget_meteo.dart';
import 'tendina_orologio.dart';

/// Home: pagina dell'orologio, non fa parte della griglia.
///
/// Un tocco o una pressione lunga su un punto vuoto apre la **schermata di
/// blocco**: niente impostazioni, solo la Home con il blocco pronto da
/// sistemare. Da lì si trascina il blocco, si tira l'angolo in basso a destra
/// per ingrandirlo ("stretch" come su iOS) e si tocca l'orologio per aprire la
/// sua tendina (formato, carattere, dimensione e il resto).
///
/// Il blocco è centro, data e luogo; la posizione e la misura stanno nello
/// stato (`OrologioHome.centroX/centroY/scala`), quindi restano anche quando si
/// cambia pagina. Il meteo resta in basso a destra, fuori dal blocco.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.dati,
    this.onModifica,
    this.onPannello,
  });

  final StatoSchermo dati;

  /// Avvisa quando la Home entra o esce dalla schermata di blocco: la pagina
  /// Widget ferma lo scorrimento verticale mentre si sistema l'orologio.
  final ValueChanged<bool>? onModifica;

  /// Avvisa quando la tendina dell'orologio si apre o si chiude.
  final ValueChanged<bool>? onPannello;

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  bool _modifica = false;
  bool _pannello = false;
  bool _trascinando = false;
  Offset _delta = Offset.zero;

  bool get inModifica => _modifica;

  void entraInModifica() {
    if (_modifica) return;
    setState(() => _modifica = true);
    widget.onModifica?.call(true);
  }

  void esciDallaModifica() {
    if (!_modifica) return;
    setState(() {
      _modifica = false;
      _pannello = false;
      _trascinando = false;
      _delta = Offset.zero;
    });
    widget.onModifica?.call(false);
    widget.onPannello?.call(false);
  }

  /// La tendina dell'orologio: sta sopra la Home, non è una pagina.
  void _apriPannello() {
    if (_pannello) return;
    MovimentoSchermo.fermo();
    setState(() => _pannello = true);
    widget.onPannello?.call(true);
  }

  void _chiudiPannello() {
    if (!_pannello) return;
    setState(() => _pannello = false);
    widget.onPannello?.call(false);
  }

  void _sposta(DragUpdateDetails dettagli) {
    MovimentoSchermo.tocca();
    setState(() => _delta += dettagli.delta);
  }

  void _fineSpostamento() {
    final o = widget.dati.orologio;
    final x = (o.centroX + _delta.dx).clamp(320.0, 960.0);
    final y = (o.centroY + _delta.dy).clamp(180.0, 640.0);
    setState(() {
      _trascinando = false;
      _delta = Offset.zero;
    });
    MovimentoSchermo.fermo();
    Stato().spostaOrologio(x, y);
  }

  void _stira(DragUpdateDetails dettagli) {
    MovimentoSchermo.tocca();
    final nuova = widget.dati.orologio.scala +
        (dettagli.delta.dx + dettagli.delta.dy) / 500;
    Stato().scalaOrologio(nuova);
  }

  @override
  Widget build(BuildContext context) {
    final dati = widget.dati;
    final o = dati.orologio;

    final x = o.centroX + _delta.dx;
    final y = o.centroY + _delta.dy;
    final durata = _trascinando ? Duration.zero : Stato().anim(Misure.pagina);
    // Il centro diventa un allineamento: la cornice segue il contenuto e non
    // una scatola fissa.
    final allineamento = Alignment(
      (x / Misure.telaL) * 2 - 1,
      (y / Misure.telaA) * 2 - 1,
    );

    final blocco = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          o.aSinistra ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        _Orologio(
          orologio: o,
          ora: dati.ora,
          data: dati.data,
          luogo: dati.luogo,
        ),
        if (o.formato != FormatoOrologio.esteso) ...[
          const SizedBox(height: 24),
          Text(
            dati.data,
            style: Testi.etichetta(Colori.testo64),
            textAlign: o.aSinistra ? TextAlign.start : TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            dati.luogo,
            style: Testi.didascalia(Colori.testo40),
            textAlign: o.aSinistra ? TextAlign.start : TextAlign.center,
          ),
        ],
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Con la tendina aperta il dito serve alla tendina, non alla Home.
      onTap: _pannello
          ? null
          : (_modifica ? esciDallaModifica : entraInModifica),
      onLongPress: (_modifica || _pannello) ? null : entraInModifica,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: durata,
              curve: CurveMovimento.uscita,
              alignment: allineamento,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // In modifica il tocco sul blocco apre la tendina dell'orologio.
                onTap: _modifica ? _apriPannello : null,
                onPanStart: _modifica
                    ? (_) => setState(() => _trascinando = true)
                    : null,
                onPanUpdate: _modifica ? _sposta : null,
                onPanEnd: _modifica ? (_) => _fineSpostamento() : null,
                child: Transform.scale(
                  scale: o.scala,
                  child: _modifica
                      ? _CorniceModifica(
                          onStira: _stira,
                          onFineStira: () => MovimentoSchermo.fermo(),
                          child: blocco,
                        )
                      : Comparsa(child: blocco),
                ),
              ),
            ),
          ),
          // Meteo in basso a destra, senza pannello: solo testo sullo sfondo.
          Positioned(
            right: Misure.margine,
            bottom: 96,
            child: Comparsa(
              indice: 1,
              child: Tocco(
                etichetta: 'Meteo',
                onTocco: null,
                scala: 0.98,
                child: _MeteoAngolo(meteo: dati.meteo),
              ),
            ),
          ),
          if (_modifica && !_pannello)
            Positioned(
              left: 0,
              right: 0,
              bottom: 20,
              // La barra sale di 10 px e prende colore in 220 ms.
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: Stato().anim(Misure.stato),
                curve: CurveMovimento.comparsa,
                builder: (context, t, child) => Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, 10 * (1 - t)),
                    child: child,
                  ),
                ),
                child: _BarraModifica(
                  onToccaOrologio: _apriPannello,
                  onCentro: Stato().orologioAlCentro,
                  onFine: esciDallaModifica,
                ),
              ),
            ),
          if (_pannello)
            Positioned.fill(
              child: TendinaOrologio(
                dati: dati,
                onChiudi: _chiudiPannello,
              ),
            ),
        ],
      ),
    );
  }
}

/// La barra in basso della schermata di blocco: suggerimento, "Orologio",
/// "Centro" e "Fine".
class _BarraModifica extends StatelessWidget {
  const _BarraModifica({
    required this.onToccaOrologio,
    required this.onCentro,
    required this.onFine,
  });

  final VoidCallback onToccaOrologio;
  final VoidCallback onCentro;
  final VoidCallback onFine;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              "Tocca l'orologio per formato e carattere · trascina per spostare",
              style: Testi.didascalia(Colori.testo64),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 20),
          Pillola(
            testo: 'Orologio',
            icona: Icons.schedule,
            attivo: false,
            onTocco: onToccaOrologio,
          ),
          const SizedBox(width: 12),
          Pillola(
            testo: 'Centro',
            icona: Icons.center_focus_strong,
            attivo: false,
            onTocco: onCentro,
          ),
          const SizedBox(width: 12),
          Pillola(
            testo: 'Fine',
            icona: Icons.check,
            attivo: false,
            onTocco: onFine,
          ),
        ],
      ),
    );
  }
}

/// Cornice di modifica: contorno sottile, angolo per lo stretch.
class _CorniceModifica extends StatelessWidget {
  const _CorniceModifica({
    required this.child,
    required this.onStira,
    required this.onFineStira,
  });

  final Widget child;
  final ValueChanged<DragUpdateDetails> onStira;
  final VoidCallback onFineStira;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Raggi.pannello),
            border: Border.all(color: Colori.bordo),
            color: const Color(0x0AFFFFFF),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(44, 32, 44, 40),
            child: child,
          ),
        ),
        Positioned(
          right: -18,
          bottom: -18,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanUpdate: onStira,
            onPanEnd: (_) => onFineStira(),
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colori.accesaFondo,
                border: Border.all(color: Colori.accesaBordo),
              ),
              child: const Icon(
                Icons.open_in_full,
                size: 26,
                color: Colori.accesa,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// L'orologio nel formato scelto.
class _Orologio extends StatelessWidget {
  const _Orologio({
    required this.orologio,
    required this.ora,
    required this.data,
    required this.luogo,
  });

  final OrologioHome orologio;
  final String ora;
  final String data;
  final String luogo;

  @override
  Widget build(BuildContext context) {
    final stile = Testi.ora(
      orologio.dimensione,
      orologio.grassetto,
      orologio.colore,
      proprio: orologio.famiglia,
    );

    switch (orologio.formato) {
      case FormatoOrologio.analogico:
        return OrologioAnalogico(
          ora: ora,
          diametro: orologio.diametro,
          colore: orologio.colore,
          spessore: orologio.grassetto,
          famiglia: orologio.famiglia,
        );
      case FormatoOrologio.verticale:
        final parti = _parti(ora, orologio.ore24);
        // Le ore restano grandi, i minuti più piccoli sotto: così "14 03" non
        // sembra una data.
        final ore = stile.copyWith(fontSize: orologio.dimensione * 0.78);
        final minuti = stile.copyWith(fontSize: orologio.dimensione * 0.42);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: orologio.aSinistra
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Text(parti.$1, style: ore, maxLines: 1),
            const SizedBox(height: 2),
            Text(parti.$2, style: minuti, maxLines: 1),
          ],
        );
      case FormatoOrologio.inLinea:
        final parti = _parti(ora, orologio.ore24);
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(parti.$1, style: stile, maxLines: 1),
            Padding(
              padding: EdgeInsets.only(bottom: orologio.dimensione * 0.1),
              child: Text(
                ':${parti.$2}',
                style: stile.copyWith(fontSize: orologio.dimensione * 0.46),
                maxLines: 1,
              ),
            ),
          ],
        );
      case FormatoOrologio.esteso:
        // Orologio grande più la data e il luogo, come una schermata di blocco.
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: orologio.aSinistra
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Text(_parti(ora, orologio.ore24).$3, style: stile, maxLines: 1),
            const SizedBox(height: 12),
            Text(
              data,
              style: Testi.etichetta(
                Colori.testo64,
              ).copyWith(fontFamily: stile.fontFamily),
              maxLines: 1,
            ),
            const SizedBox(height: 6),
            Text(
              luogo,
              style: Testi.didascalia(Colori.testo40),
              maxLines: 1,
            ),
          ],
        );
      case FormatoOrologio.orizzontale:
        final parti = _parti(ora, orologio.ore24);
        return Text(parti.$3, style: stile, maxLines: 1);
    }
  }

  /// Ore, minuti e la riga intera, secondo il formato 24 o 12 ore.
  (String, String, String) _parti(String ora, bool ore24) {
    final pezzi = ora.split(':');
    final h = int.tryParse(pezzi.first) ?? 0;
    final m = pezzi.length > 1 ? pezzi.last : '00';

    if (ore24) return (pezzi.first, m, ora);

    final h12 = h % 12 == 0 ? 12 : h % 12;
    final suffisso = h < 12 ? 'AM' : 'PM';
    return ('$h12', m, '$h12:$m $suffisso');
  }
}

class _MeteoAngolo extends StatelessWidget {
  const _MeteoAngolo({required this.meteo});

  final Meteo meteo;

  @override
  Widget build(BuildContext context) {
    final icona = iconeMeteo[meteo.icona] ?? Icons.cloud_outlined;
    final condizione = nomiMeteo[meteo.icona] ?? '—';

    // Nessun vetro: icona, numero e due righe, allineati a destra.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icona, size: 36, color: Colori.testo64),
              const SizedBox(width: 16),
              Text(gradi(meteo.temperatura), style: Testi.numero(72)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            condizione,
            style: Testi.etichetta(Colori.testo64),
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            meteo.valido
                ? minMaxVento(meteo.min, meteo.max, meteo.vento)
                : 'aggiornato ${meteo.aggiornato}',
            style: Testi.didascalia(Colori.testo40),
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
