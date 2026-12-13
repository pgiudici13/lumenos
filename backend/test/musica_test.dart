import 'dart:io';

import 'package:lumenos/config.dart';
import 'package:lumenos/modulo_musica.dart';
import 'package:lumenos/stato.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late Directory cartellaMusica;
  late GestoreStato gestore;

  setUp(() async {
    cartellaMusica = await Directory.systemTemp.createTemp('lumenos-musica');
    await File('${cartellaMusica.path}/Banda - Aria.mp3')
        .writeAsBytes(List<int>.generate(1000, (indice) => indice % 256));
    await File('${cartellaMusica.path}/nota.txt').writeAsString('non è audio');
    gestore = GestoreStato(iniziale: Stato.vuoto(), salva: (_) async {});
  });

  tearDown(() async {
    await cartellaMusica.delete(recursive: true);
  });

  ModuloMusica modulo({bool attiva = true, List<Map<String, Object?>>? inviati}) {
    return ModuloMusica(
      gestore: gestore,
      impostazioni: Impostazioni(
        Configurazione.daTesto('{"musica":{"attiva":$attiva}}'),
        '',
      ),
      cartella: cartellaMusica,
      inviaAlTablet: (messaggio) => inviati?.add(messaggio),
    );
  }

  test('elenco: solo i file audio, titolo e artista dal nome', () async {
    final musica = modulo();
    await musica.avvia();

    final elenco = await musica.elenco();
    expect(elenco['attiva'], isTrue);
    final brani = elenco['brani']! as List<Object?>;
    expect(brani, hasLength(1));
    final brano = brani.first! as Map<String, Object?>;
    expect(brano['titolo'], 'Aria');
    expect(brano['artista'], 'Banda');
    expect(gestore.stato.musica['stato'], 'ok');
    expect(gestore.stato.musica['brani'], 1);
  });

  test('Range: 206 con i byte chiesti', () async {
    final musica = modulo();
    await musica.avvia();
    final elenco = await musica.elenco();
    final id =
        ((elenco['brani']! as List<Object?>).first! as Map<String, Object?>)['id']!
            as String;

    final risposta = await musica.rispostaBrano(
      id,
      Request(
        'GET',
        Uri.parse('http://locale/musica/brano/$id'),
        headers: {'range': 'bytes=0-99'},
      ),
    );

    expect(risposta.statusCode, 206);
    expect(risposta.headers['content-range'], 'bytes 0-99/1000');
    expect(risposta.headers['content-length'], '100');
    expect(risposta.headers['accept-ranges'], 'bytes');
  });

  test('Range dalla coda', () async {
    final musica = modulo();
    await musica.avvia();
    final elenco = await musica.elenco();
    final id =
        ((elenco['brani']! as List<Object?>).first! as Map<String, Object?>)['id']!
            as String;

    final risposta = await musica.rispostaBrano(
      id,
      Request(
        'GET',
        Uri.parse('http://locale/musica/brano/$id'),
        headers: {'range': 'bytes=-10'},
      ),
    );

    expect(risposta.statusCode, 206);
    expect(risposta.headers['content-range'], 'bytes 990-999/1000');
  });

  test('senza Range: il file intero', () async {
    final musica = modulo();
    await musica.avvia();
    final elenco = await musica.elenco();
    final id =
        ((elenco['brani']! as List<Object?>).first! as Map<String, Object?>)['id']!
            as String;

    final risposta = await musica.rispostaBrano(
      id,
      Request('GET', Uri.parse('http://locale/musica/brano/$id')),
    );

    expect(risposta.statusCode, 200);
    expect(risposta.headers['content-length'], '1000');
  });

  test('musica spenta: niente file', () async {
    final musica = modulo(attiva: false);
    await musica.avvia();
    final elenco = await musica.elenco();

    expect(elenco['attiva'], isFalse);
    expect(gestore.stato.musica['stato'], 'non_configurato');

    final risposta = await musica.rispostaBrano(
      'qualsiasi',
      Request('GET', Uri.parse('http://locale/musica/brano/qualsiasi')),
    );
    expect(risposta.statusCode, 503);
  });

  test('i comandi arrivano al tablet', () async {
    final inviati = <Map<String, Object?>>[];
    final musica = modulo(inviati: inviati);
    await musica.avvia();

    expect(await musica.comando('play'), isTrue);
    expect(inviati.last, {'tipo': 'comando_musica', 'azione': 'play'});
    expect(gestore.stato.musica['in_riproduzione'], isTrue);

    expect(await musica.comando('pausa'), isTrue);
    expect(gestore.stato.musica['in_riproduzione'], isFalse);

    expect(await musica.comando('salta'), isFalse);
  });
}
