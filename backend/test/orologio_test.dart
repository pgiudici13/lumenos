import 'package:lumenos/modulo_orologio.dart';
import 'package:test/test.dart';

void main() {
  test('ora di Roma: +1 in inverno, +2 in estate', () {
    expect(inOraRoma(DateTime.utc(2026, 1, 15, 10)).hour, 11);
    expect(inOraRoma(DateTime.utc(2026, 7, 15, 10)).hour, 12);
  });

  test('cambio di ora: ultima domenica di marzo 2026 alle 01:00 UTC', () {
    final prima = inOraRoma(DateTime.utc(2026, 3, 29, 0, 59));
    final dopo = inOraRoma(DateTime.utc(2026, 3, 29, 1, 0));
    expect(prima.hour, 1);
    expect(dopo.hour, 3);
  });

  test('cambio di ora: ultima domenica di ottobre 2026 alle 01:00 UTC', () {
    final prima = inOraRoma(DateTime.utc(2026, 10, 25, 0, 59));
    final dopo = inOraRoma(DateTime.utc(2026, 10, 25, 1, 0));
    expect(prima.hour, 2);
    expect(dopo.hour, 2);
    expect(dopo.minute, 0);
  });

  test('ora con due cifre', () {
    expect(oraLocale(DateTime(2026, 1, 1, 9, 5)), '09:05');
  });

  test('data in italiano, anno solo se richiesto', () {
    final giorno = DateTime(2026, 12, 11);
    expect(dataLunga(giorno), endsWith('11 dicembre'));
    expect(dataLunga(giorno, conAnno: true), endsWith('11 dicembre 2026'));
  });
}
