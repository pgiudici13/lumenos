import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../collegamento/configurazione_collegamento.dart';
import '../stato/stato.dart';
import '../tema/misure.dart';
import '../vetro/comparsa.dart';
import '../vetro/pulsante_tondo.dart';
import '../vetro/tocco.dart';
import '../vetro/vetro.dart';
import '../videosorveglianza/servizio_videosorveglianza.dart';

/// Videosorveglianza, a tutto schermo dalla tendina delle app.
///
/// Mostra l'ultimo frame che il backend ha ricevuto e lo stato letto dal
/// backend. L'accensione e lo spegnimento passano da
/// `PUT /videosorveglianza/stato`: il tablet non decide da solo, e senza
/// backend collegato i comandi restano fermi.
class VideosorveglianzaPagina extends StatefulWidget {
  const VideosorveglianzaPagina({super.key, required this.dati, this.onChiudi});

  final StatoSchermo dati;
  final VoidCallback? onChiudi;

  @override
  State<VideosorveglianzaPagina> createState() => _VideosorveglianzaPaginaState();
}

class _VideosorveglianzaPaginaState extends State<VideosorveglianzaPagina> {
  final ServizioVideosorveglianza _servizio = ServizioVideosorveglianza();
  Timer? _aggiornamento;
  Uint8List? _anteprima;
  String? _messaggio;
  bool _inCorso = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _caricaAnteprima());
    _aggiornamento = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) _caricaAnteprima();
    });
  }

  @override
  void dispose() {
    _aggiornamento?.cancel();
    super.dispose();
  }

  /// L'ultimo frame dal backend, con il token di collegamento. Una foto
  /// sola, mai più di una: il backend ne tiene solo una.
  Future<void> _caricaAnteprima() async {
    final config = ConfigurazioneCollegamento.corrente;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final richiesta = await client.getUrl(Uri.parse('${config.base}/videosorveglianza/frame'));
      for (final voce in config.intestazioni.entries) {
        richiesta.headers.set(voce.key, voce.value);
      }
      final risposta = await richiesta.close().timeout(const Duration(seconds: 5));
      if (risposta.statusCode != 200) {
        await risposta.drain<void>();
        return;
      }
      final bytes = <int>[];
      await for (final pezzo in risposta) {
        bytes.addAll(pezzo);
      }
      if (!mounted) return;
      setState(() => _anteprima = Uint8List.fromList(bytes));
    } on Object {
      // Senza backend non c'è anteprima: resta lo stato testuale.
    } finally {
      client.close();
    }
  }

  Future<void> _alterna(bool attiva) async {
    if (_inCorso || !widget.dati.backendRaggiungibile) return;
    setState(() {
      _inCorso = true;
      _messaggio = null;
    });
    String? errore;
    if (attiva) {
      var concesso = await _servizio.permesso();
      if (!concesso) concesso = await _servizio.chiediPermesso();
      if (!concesso) {
        errore = 'Permesso fotocamera negato.';
      } else {
        errore = await Stato().cliente.comando(
          '/videosorveglianza/stato',
          const {'attiva': true},
        );
      }
    } else {
      errore = await Stato().cliente.comando(
        '/videosorveglianza/stato',
        const {'attiva': false},
      );
    }
    if (!mounted) return;
    setState(() {
      _inCorso = false;
      _messaggio = errore ?? (attiva ? 'Videosorveglianza attiva.' : 'Videosorveglianza spenta.');
    });
    if (errore == null && attiva) {
      final foto = await _servizio.foto();
      if (foto != null) {
        final config = ConfigurazioneCollegamento.corrente;
        final esito = await inviaFoto(config.base, config.intestazioni, foto);
        if (!mounted) return;
        setState(() {
          _anteprima = foto;
          if (esito != null) _messaggio = 'Foto scattata, invio non riuscito: $esito';
        });
      }
    }
  }

  /// Prova la fotocamera senza accendere la sorveglianza: scatta una
  /// foto e la mostra in anteprima. Se la sorveglianza e' accesa, la
  /// foto va anche al backend; da spenta resta solo sul tablet.
  Future<void> _testFotocamera() async {
    if (_inCorso || !widget.dati.backendRaggiungibile) return;
    setState(() {
      _inCorso = true;
      _messaggio = null;
    });
    var concesso = await _servizio.permesso();
    if (!concesso) concesso = await _servizio.chiediPermesso();
    if (!concesso) {
      if (!mounted) return;
      setState(() {
        _inCorso = false;
        _messaggio = 'Permesso fotocamera negato.';
      });
      return;
    }
    final foto = await _servizio.foto();
    if (!mounted) return;
    if (foto == null) {
      setState(() {
        _inCorso = false;
        _messaggio = 'Nessuna foto: la fotocamera non ha risposto.';
      });
      return;
    }
    setState(() => _anteprima = foto);
    String? erroreInvio;
    if (widget.dati.videosorveglianza.attiva) {
      final config = ConfigurazioneCollegamento.corrente;
      erroreInvio = await inviaFoto(config.base, config.intestazioni, foto);
    }
    if (!mounted) return;
    setState(() {
      _inCorso = false;
      _messaggio = erroreInvio == null
          ? 'Foto di prova scattata.'
          : 'Foto di prova scattata, invio non riuscito: $erroreInvio';
    });
  }

  void _chiudi() {
    final onChiudi = widget.onChiudi;
    if (onChiudi != null) {
      onChiudi();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.dati.videosorveglianza;
    final attiva = video.attiva;
    final statoTesto = switch (video.stato) {
      'attiva' => 'Attiva',
      'spenta' => 'Spenta',
      _ => 'Sconosciuto',
    };
    final colore = attiva ? Colori.menta : Colori.testo64;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colori.base,
        gradient: RadialGradient(
          center: Alignment(-0.7, -0.9),
          radius: 1.4,
          colors: [Color(0xFF12203A), Colori.base],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Misure.margine, 28, Misure.margine, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 72,
                child: Row(
                  children: [
                    PulsanteTondo(
                      icona: Icons.arrow_downward,
                      diametro: 52,
                      etichetta: 'Torna alle app',
                      onTocco: _chiudi,
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Videosorveglianza',
                            style: Testi.numero(36, colore: Colori.testo92).copyWith(fontWeight: FontWeight.w300),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Fotocamera frontale del tablet, tramite il backend',
                            style: Testi.didascalia(Colori.testo40),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Flexible(
                      child: Text(
                        'Trascina in basso per chiudere',
                        style: Testi.didascalia(Colori.testo32),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Comparsa(
                        child: Vetro(
                          raggio: Raggi.blocco,
                          opaco: true,
                          child: _anteprima == null
                              ? _Vuoto(
                                  titolo: attiva ? 'In attesa del primo frame' : 'Videosorveglianza spenta',
                                  testo: attiva
                                      ? 'Il tablet ha acceso la fotocamera. Appena arriva una foto, la vedi qui.'
                                      : 'Accendi la videosorveglianza per vedere l\'ultimo frame dal backend.',
                                )
                              : ClipRRect(
                                  borderRadius: BorderRadius.circular(Raggi.blocco),
                                  child: Image.memory(
                                    _anteprima!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (contesto, errore, traccia) => const _Vuoto(
                                      titolo: 'Frame non leggibile',
                                      testo: "L'ultima foto dal backend non si può mostrare.",
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 2,
                      child: Comparsa(
                        indice: 1,
                        child: Vetro(
                          raggio: Raggi.blocco,
                          piccolo: true,
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.videocam_outlined, size: 26, color: colore),
                                    const SizedBox(width: 10),
                                    Text('Stato', style: Testi.didascalia(Colori.testo40)),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Text(statoTesto, style: Testi.etichetta(colore)),
                                const SizedBox(height: 10),
                                Text(
                                  video.ultimoFrame.isEmpty
                                      ? 'Nessun frame ricevuto finora.'
                                      : 'Ultimo frame: ${video.ultimoFrame}',
                                  style: Testi.didascalia(Colori.testo40),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${video.frameTotali} frame · ${video.movimenti} movimenti',
                                  style: Testi.didascalia(Colori.testo32),
                                ),
                                if (video.inAttesa) ...[
                                  const SizedBox(height: 6),
                                  Text('In attesa di movimento', style: Testi.didascalia(Colori.accesa)),
                                ],
                                const Spacer(),
                                if (_messaggio != null)
                                  Text(
                                    _messaggio!,
                                    style: Testi.didascalia(_messaggio == 'Videosorveglianza attiva.' || _messaggio == 'Videosorveglianza spenta.' || _messaggio == 'Foto di prova scattata.' ? Colori.menta : Colori.rosso),
                                    maxLines: 3,
                                  ),
                                const SizedBox(height: 16),
                                Tocco(
                                  etichetta: attiva ? 'Spegni la videosorveglianza' : 'Accendi la videosorveglianza',
                                  onTocco: _inCorso || !widget.dati.backendRaggiungibile ? null : () => _alterna(!attiva),
                                  child: Container(
                                    height: 64,
                                    padding: const EdgeInsets.symmetric(horizontal: 28),
                                    decoration: BoxDecoration(
                                      color: attiva ? Colori.vetroPiccolo : Colori.accesaFondo,
                                      borderRadius: BorderRadius.circular(Raggi.chip),
                                      border: Border.all(color: attiva ? Colori.bordo : Colori.accesaBordo),
                                    ),
                                    child: Center(
                                      child: Text(
                                        _inCorso ? 'Attendo…' : attiva ? 'Spegni' : 'Accendi',
                                        style: Testi.etichetta(attiva ? Colori.testo92 : Colori.accesa),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Tocco(
                                  etichetta: 'Prova la fotocamera frontale',
                                  onTocco: _inCorso || !widget.dati.backendRaggiungibile ? null : _testFotocamera,
                                  child: Container(
                                    height: 64,
                                    padding: const EdgeInsets.symmetric(horizontal: 28),
                                    decoration: BoxDecoration(
                                      color: Colori.vetroPiccolo,
                                      borderRadius: BorderRadius.circular(Raggi.chip),
                                      border: Border.all(color: Colori.bordo),
                                    ),
                                    child: Center(
                                      child: Text(
                                        _inCorso ? 'Attendo…' : 'Test fotocamera',
                                        style: Testi.etichetta(Colori.testo92),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  widget.dati.backendRaggiungibile
                                      ? 'Il telefono legge lo stato dal backend, mai dal tablet.'
                                      : 'Backend non collegato: nessun comando, nessuna foto.',
                                  style: Testi.didascalia(Colori.testo32),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Vuoto extends StatelessWidget {
  const _Vuoto({required this.titolo, required this.testo});

  final String titolo;
  final String testo;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.videocam_off_outlined, size: 56, color: Colori.testo32),
            const SizedBox(height: 18),
            Text(titolo, style: Testi.etichetta(Colori.testo92), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(testo, style: Testi.didascalia(Colori.testo40), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
