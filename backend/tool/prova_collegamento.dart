// Prova a mano del WebSocket: `dart run tool/prova_collegamento.dart`.
//
// Si collega, stampa i primi due stati e si chiude. Non è un test automatico:
// i test non usano la rete.
import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

Future<void> main(List<String> argomenti) async {
  final indirizzo = argomenti.isNotEmpty ? argomenti.first : 'ws://127.0.0.1:8080/ws';
  final attesa = argomenti.length > 1
      ? (int.tryParse(argomenti[1]) ?? 5)
      : 5;
  final canale = WebSocketChannel.connect(Uri.parse(indirizzo));
  await canale.ready;
  print('Collegato a $indirizzo');

  var ricevuti = 0;
  final fine = Completer<void>();
  final sottoscrizione = canale.stream.listen(
    (messaggio) {
      final stato = jsonDecode('$messaggio') as Map<String, Object?>;
      print(
        'seq=${stato['seq']} ora=${stato['ora']} data=${stato['data']} '
        'meteo=${(stato['meteo']! as Map)['valido']} luci=${(stato['luci']! as Map)['stato']}',
      );
      ricevuti++;
      if (ricevuti >= 2 && !fine.isCompleted) fine.complete();
    },
    onError: (Object errore) {
      print('Errore: $errore');
      if (!fine.isCompleted) fine.complete();
    },
    onDone: () {
      if (!fine.isCompleted) fine.complete();
    },
  );

  await fine.future.timeout(
    Duration(seconds: attesa),
    onTimeout: () => print('Nessun secondo messaggio entro $attesa s.'),
  );
  await sottoscrizione.cancel();
  await canale.sink.close();
  print('Ricevuti $ricevuti messaggi.');
}
