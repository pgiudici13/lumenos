import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'collegamento/cliente_backend.dart';
import 'collegamento/configurazione_collegamento.dart';
import 'schermate/tabs.dart';
import 'stato/stato.dart';
import 'tema/misure.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Tablet fisso nella stanza: orizzontale, schermo intero, senza barre.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Le scelte salvate sul tablet (sfondo, carattere, griglia, orologio,
  // luminosità) restano anche dopo un aggiornamento dell'app.
  await Stato().caricaConfigurazione();

  Stato().avviaOrologio();

  // Indirizzo e token arrivano dal telefono (file /sdcard/lumenos.json).
  // Senza backend lo schermo lo dice: non finge mai di essere collegato.
  await ConfigurazioneCollegamento.carica();
  Stato().cliente = ClienteWebSocket(base: () => Stato().dati);
  Stato().collega();

  runApp(const LumenosSchermo());
}

class LumenosSchermo extends StatelessWidget {
  const LumenosSchermo({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LumenOS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colori.base,
        fontFamily: Testi.famiglia,
        colorScheme: const ColorScheme.dark(
          surface: Colori.base,
          primary: Colori.accesa,
        ),
      ),
      builder: (context, child) {
        // La tela è 1280 × 800 e il testo non scala con le impostazioni di
        // sistema: le misure di `DESIGN.md` devono restare esatte.
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const Tela(child: TabsPage()),
    );
  }
}

/// Porta la tela di progetto (1280 × 800) dentro qualunque schermo, senza
/// cambiare una misura: su schermi diversi si scala tutto insieme.
class Tela extends StatelessWidget {
  const Tela({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colori.base,
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: Misure.telaL,
            height: Misure.telaA,
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}
