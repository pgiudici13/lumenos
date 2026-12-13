import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';
import '../vetro/comparsa.dart';
import '../vetro/pulsante_tondo.dart';
import '../vetro/tocco.dart';
import '../vetro/vetro.dart';

/// Il collegamento al bridge Hue, dal tablet.
///
/// Tre valori bastano: indirizzo del bridge, nome utente creato sul bridge e
/// il gruppo delle lampade. Il tablet non parla mai con il bridge: manda i
/// valori al backend con `PUT /luci/bridge`, e il backend fa il resto.
///
/// Si apre dalla pagina Luci e dalla tendina delle app, a tutto schermo. Lo
/// scorrimento verso il basso la chiude, come le altre app di LumenOS.
class BridgePagina extends StatefulWidget {
  const BridgePagina({super.key, required this.dati, this.onChiudi});

  final StatoSchermo dati;
  final VoidCallback? onChiudi;

  @override
  State<BridgePagina> createState() => _BridgePaginaState();
}

class _BridgePaginaState extends State<BridgePagina> {
  final _ip = TextEditingController();
  final _porta = TextEditingController(text: '80');
  final _username = TextEditingController();
  final _gruppo = TextEditingController();
  final _nomeGruppo = TextEditingController();

  bool _salvato = false;
  bool _provando = false;
  String? _errore;
  bool _inCorso = false;
  bool _caricato = false;

  @override
  void initState() {
    super.initState();
    _carica();
  }

  /// I valori attuali arrivano da `GET /config`: si vedono già scritti e si
  /// cambia solo quello che serve.
  Future<void> _carica() async {
    final config = await Stato().cliente.configurazione();
    if (!mounted) return;
    final luci = config?['luci'];
    if (luci is Map) {
      _ip.text = '${luci['bridge_ip'] ?? ''}';
      _porta.text = '${luci['bridge_porta'] ?? 80}';
      _username.text = '${luci['bridge_username'] ?? ''}';
      _gruppo.text = '${luci['gruppo_id'] ?? ''}';
      _nomeGruppo.text = '${luci['gruppo_nome'] ?? ''}';
    }
    setState(() => _caricato = true);
  }

  @override
  void dispose() {
    _ip.dispose();
    _porta.dispose();
    _username.dispose();
    _gruppo.dispose();
    _nomeGruppo.dispose();
    super.dispose();
  }

  Future<void> _salva() async {
    if (_ip.text.trim().isEmpty || _username.text.trim().isEmpty) {
      setState(() {
        _salvato = false;
        _errore = 'Indirizzo e nome utente sono obbligatori.';
      });
      return;
    }
    if (int.tryParse(_porta.text.trim()) == null) {
      setState(() {
        _salvato = false;
        _errore = 'La porta deve essere un numero.';
      });
      return;
    }
    setState(() {
      _inCorso = true;
      _salvato = false;
      _errore = null;
    });
    // Il tablet parla solo con il backend: è lui a scrivere la
    // configurazione e a chiedere le luci al bridge.
    final esito = await Stato().cliente.comando('/luci/bridge', {
      'ip': _ip.text.trim(),
      'porta': int.tryParse(_porta.text.trim()) ?? 80,
      'username': _username.text.trim(),
      'gruppo_id': _gruppo.text.trim(),
      'gruppo_nome': _nomeGruppo.text.trim(),
    });
    if (!mounted) return;
    setState(() {
      _inCorso = false;
      _salvato = esito == null;
      _errore = esito == null
          ? null
          : 'Il backend non ha salvato: controlla collegamento e campi.';
    });
  }

  Future<void> _prova() async {
    if (_inCorso || _provando) return;
    setState(() {
      _provando = true;
      _salvato = false;
      _errore = null;
    });
    String? esito;
    try {
      esito = await Stato().cliente.provaBridge();
    } on Object catch (e) {
      esito = '$e';
    }
    if (!mounted) return;
    setState(() {
      _provando = false;
      _salvato = esito == null;
      _errore = esito == null
          ? null
          : 'Prova non riuscita: il bridge non ha risposto. Controlla indirizzo e nome utente.';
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
    final luci = widget.dati.luci;

    return Scaffold(
      backgroundColor: Colori.base,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colori.base,
          gradient: RadialGradient(
            center: Alignment(-0.7, -0.9),
            radius: 1.4,
            colors: [Color(0xFF12203A), Colori.base],
          ),
        ),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragEnd: (dettagli) {
            if ((dettagli.velocity.pixelsPerSecond.dy) > 420) _chiudi();
          },
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Misure.margine,
                28,
                Misure.margine,
                24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Intestazione(onChiudi: _chiudi),
                  const SizedBox(height: 26),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Comparsa(
                            child: _PannelloForm(
                              ip: _ip,
                              porta: _porta,
                              username: _username,
                              gruppo: _gruppo,
                              nomeGruppo: _nomeGruppo,
                              caricato: _caricato,
                              salvato: _salvato,
                              errore: _errore,
                              inCorso: _inCorso || _provando,
                              onSalva: _salva,
                              provando: _provando,
                              onProva: _prova,
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 2,
                          child: Comparsa(
                            indice: 1,
                            child: _PannelloStato(luci: luci),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Intestazione extends StatelessWidget {
  const _Intestazione({required this.onChiudi});

  final VoidCallback onChiudi;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: Row(
        children: [
          PulsanteTondo(
            icona: Icons.arrow_downward,
            diametro: 52,
            etichetta: 'Chiudi il collegamento al bridge',
            onTocco: onChiudi,
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Bridge Hue',
                  style: Testi.numero(36, colore: Colori.testo92).copyWith(
                    fontWeight: FontWeight.w300,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Le luci passano dal backend, mai dal tablet',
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
    );
  }
}

class _PannelloForm extends StatelessWidget {
  const _PannelloForm({
    required this.ip,
    required this.porta,
    required this.username,
    required this.gruppo,
    required this.nomeGruppo,
    required this.caricato,
    required this.salvato,
    this.errore,
    required this.inCorso,
    required this.onSalva,
    required this.provando,
    required this.onProva,
  });

  final TextEditingController ip;
  final TextEditingController porta;
  final TextEditingController username;
  final TextEditingController gruppo;
  final TextEditingController nomeGruppo;
  final bool caricato;
  final bool salvato;
  final String? errore;
  final bool inCorso;
  final VoidCallback onSalva;
  final bool provando;
  final VoidCallback onProva;

  @override
  Widget build(BuildContext context) {
    return Vetro(
      raggio: Raggi.blocco,
      opaco: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dove sta il bridge', style: Testi.etichetta(Colori.testo92)),
            const SizedBox(height: 6),
            Text(
              caricato
                  ? 'I valori attuali sono già scritti. Cambia solo quello che serve.'
                  : 'Leggo i valori attuali dal backend…',
              style: Testi.didascalia(Colori.testo40),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _Campo(
                    etichetta: 'Indirizzo del bridge',
                    aiuto: 'es. 192.168.1.50',
                    controller: ip,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _Campo(
                    etichetta: 'Porta',
                    aiuto: '80',
                    controller: porta,
                    numerico: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Campo(
              etichetta: 'Nome utente del bridge',
              aiuto: 'il nome creato con il pulsante sul bridge',
              controller: username,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _Campo(
                    etichetta: 'Gruppo',
                    aiuto: 'facoltativo',
                    controller: gruppo,
                    numerico: true,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: _Campo(
                    etichetta: 'Nome del gruppo',
                    aiuto: 'facoltativo, es. Soggiorno',
                    controller: nomeGruppo,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                Tocco(
                  etichetta: 'Salva il collegamento al bridge',
                  onTocco: inCorso ? null : onSalva,
                  child: Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    decoration: BoxDecoration(
                      color: Colori.accesaFondo,
                      borderRadius: BorderRadius.circular(Raggi.chip),
                      border: Border.all(color: Colori.accesaBordo),
                    ),
                    child: Center(
                      child: Text(
                        inCorso ? 'Salvo…' : 'Collega il bridge',
                        style: Testi.etichetta(Colori.accesa),
                      ),
                    ),
                  ),
                ),
                Tocco(
                  etichetta: 'Prova il collegamento al bridge',
                  onTocco: inCorso ? null : onProva,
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
                        provando ? 'Provo…' : 'Prova il collegamento',
                        style: Testi.etichetta(Colori.testo92),
                      ),
                    ),
                  ),
                ),
                if (salvato)
                  Text(
                    'Salvato. Il backend prova a leggere le luci.',
                    style: Testi.didascalia(Colori.menta),
                    maxLines: 2,
                  ),
                if (errore != null)
                  Text(
                    errore!,
                    style: Testi.didascalia(Colori.rosso),
                    maxLines: 2,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Campo extends StatelessWidget {
  const _Campo({
    required this.etichetta,
    required this.aiuto,
    required this.controller,
    this.numerico = false,
  });

  final String etichetta;
  final String aiuto;
  final TextEditingController controller;
  final bool numerico;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etichetta, style: Testi.didascalia(Colori.testo40)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType:
              numerico ? TextInputType.number : TextInputType.text,
          style: Testi.etichetta(Colori.testo92),
          cursorColor: Colori.accesa,
          decoration: InputDecoration(
            hintText: aiuto,
            hintStyle: Testi.didascalia(Colori.testo32),
            filled: true,
            fillColor: Colori.vetroPiccolo,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Raggi.chip),
              borderSide: const BorderSide(color: Colori.bordo),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Raggi.chip),
              borderSide: const BorderSide(color: Colori.bordo),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Raggi.chip),
              borderSide: const BorderSide(color: Colori.accesaBordo),
            ),
          ),
        ),
      ],
    );
  }
}

class _PannelloStato extends StatelessWidget {
  const _PannelloStato({required this.luci});

  final Luci luci;

  @override
  Widget build(BuildContext context) {
    final ok = luci.collegato;
    final accese = luci.singole.where((l) => l.acceso).length;
    final testo = switch (luci.stato) {
      'ok' => 'Collegato',
      'errore' => 'Bridge non raggiungibile',
      'non_configurato' => 'Da collegare',
      'scollegato' => 'Backend non collegato',
      _ => 'Sconosciuto',
    };
    final colore = ok
        ? Colori.menta
        : luci.stato == 'non_configurato' || luci.stato == 'scollegato'
            ? Colori.testo64
            : Colori.rosso;

    return Vetro(
      raggio: Raggi.blocco,
      piccolo: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.router_outlined, size: 26, color: colore),
                const SizedBox(width: 10),
                Text('Stato', style: Testi.didascalia(Colori.testo40)),
              ],
            ),
            const SizedBox(height: 18),
            Text(testo, style: Testi.etichetta(colore)),
            const SizedBox(height: 10),
            Text(
              ok
                  ? '${luci.singole.length} luci · $accese accese · ${luci.luminosita} %'
                  : 'Nessun comando finché il bridge non risponde.',
              style: Testi.didascalia(Colori.testo40),
            ),
            const SizedBox(height: 20),
            const Separatore(),
            const SizedBox(height: 16),
            Text(
              'Per il nome utente: premi il pulsante tondo sul bridge, poi '
              'entro 30 secondi salva qui un nome qualsiasi: il backend '
              'chiede il nome al bridge e lo salva da solo.',
              style: Testi.didascalia(Colori.testo32),
            ),
            const SizedBox(height: 10),
            Text(
              'Il tablet manda solo indirizzo e nome utente. Le luci le '
              'comanda il backend.',
              style: Testi.didascalia(Colori.testo32),
            ),
          ],
        ),
      ),
    );
  }
}
