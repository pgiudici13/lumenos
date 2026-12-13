import 'dart:io';

import 'package:lumenos/token.dart';
import 'package:test/test.dart';

void main() {
  late Directory base;
  late File file;

  setUp(() async {
    base = await Directory.systemTemp.createTemp('lumenos-token');
    file = File('${base.path}/segreto.txt');
  });

  tearDown(() async {
    await base.delete(recursive: true);
  });

  test('al primo avvio il token nasce e va su disco', () async {
    final token = await Token.carica(file);

    expect(token.esiste, isTrue);
    expect(file.existsSync(), isTrue);
    expect((await file.readAsString()).trim(), token.valore);
    expect(token.valore!.length, greaterThan(30));
  });

  test('al secondo avvio si riusa lo stesso token', () async {
    final primo = await Token.carica(file);
    final secondo = await Token.carica(file);

    expect(secondo.valore, primo.valore);
  });

  test('valido solo con Bearer giusto', () async {
    final token = await Token.carica(file);

    expect(token.valido('Bearer ${token.valore}'), isTrue);
    expect(token.valido('Bearer sbagliato'), isFalse);
    expect(token.valido(null), isFalse);
    expect(token.valido(token.valore), isFalse);
    expect(token.valido('Bearer ${token.valore}x'), isFalse);
  });

  test('associazione aperta solo nei primi dieci minuti', () async {
    final token = await Token.carica(file);
    expect(token.inFinestraAssociazione, isTrue);

    final vecchio = token.valore;
    final creato = await token.crea();
    expect(creato, isNot(vecchio));
    expect(token.valore, creato);
    expect(token.valido('Bearer $creato'), isTrue);
    expect(token.valido('Bearer $vecchio'), isFalse);
  });
}
