import 'package:flutter_test/flutter_test.dart';
import 'package:languify_app/core/utils/formatters.dart';

void main() {
  // Quarta-feira, 4 de novembro de 2026, 15:00.
  final now = DateTime(2026, 11, 4, 15);

  group('formatTimestamp', () {
    test('mostra a hora para hoje', () {
      expect(formatTimestamp(DateTime(2026, 11, 4, 9, 5), now: now), '09:05');
    });

    test('conta dias de calendário, não períodos de 24 horas', () {
      expect(formatTimestamp(DateTime(2026, 11, 3, 23, 59), now: now), 'Ontem');
    });

    test('mostra o dia da semana na última semana e a data antes disso', () {
      expect(formatTimestamp(DateTime(2026, 11, 2, 10), now: now), 'Seg');
      expect(formatTimestamp(DateTime(2026, 10, 28, 10), now: now), '28 out');
      expect(formatTimestamp(DateTime(2025, 10, 28, 10), now: now), '28 out 2025');
    });
  });

  test('historyGroup agrupa por dia, semana e mês', () {
    expect(historyGroup(DateTime(2026, 11, 4, 1), now: now), 'Hoje');
    expect(historyGroup(DateTime(2026, 11, 3), now: now), 'Ontem');
    expect(historyGroup(DateTime(2026, 10, 30), now: now), 'Esta semana');
    expect(historyGroup(DateTime(2026, 10, 1), now: now), 'Outubro');
    expect(historyGroup(DateTime(2025, 10, 1), now: now), 'Outubro de 2025');
  });

  test('formatDuration preenche os segundos com zero', () {
    expect(formatDuration(const Duration(seconds: 7)), '0:07');
    expect(formatDuration(const Duration(minutes: 1, seconds: 32)), '1:32');
  });

  test('initials usa o primeiro e o último nome', () {
    expect(initials('Lucía María Fernández'), 'LF');
    expect(initials('ana'), 'A');
    expect(initials('   '), '?');
  });
}
