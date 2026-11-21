/// Formatação de datas e textos em português de Portugal, como aparecem no design.
///
/// Escrito à mão (sem o pacote intl) porque são meia dúzia de formatos e assim ficam fáceis
/// de testar com uma data "agora" fixa (ver test/formatters_test.dart).
library;

const _monthsShort = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];
const _monthsLong = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
  'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
];
const _weekdaysShort = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

String _two(int value) => value.toString().padLeft(2, '0');

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Hora: «18:07».
String formatTime(DateTime date) {
  final local = date.toLocal();
  return '${_two(local.hour)}:${_two(local.minute)}';
}

/// Para listas (Conversas, Histórico): «18:07» hoje, «Ontem», «Seg» esta semana,
/// «28 out» este ano, «28 out 2025» antes disso.
String formatTimestamp(DateTime date, {DateTime? now}) {
  final local = date.toLocal();
  final reference = (now ?? DateTime.now()).toLocal();
  final difference = _day(reference).difference(_day(local)).inDays;

  if (difference <= 0) return formatTime(local);
  if (difference == 1) return 'Ontem';
  if (difference < 7) return _weekdaysShort[local.weekday - 1];
  if (local.year == reference.year) return '${local.day} ${_monthsShort[local.month - 1]}';
  return '${local.day} ${_monthsShort[local.month - 1]} ${local.year}';
}

/// Data por extenso curta: «3 nov 2026».
String formatDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day} ${_monthsShort[local.month - 1]} ${local.year}';
}

/// «Hoje», «Ontem», «2 nov»: para o cartão do mapa.
String formatDay(DateTime date, {DateTime? now}) {
  final local = date.toLocal();
  final reference = (now ?? DateTime.now()).toLocal();
  final difference = _day(reference).difference(_day(local)).inDays;
  if (difference <= 0) return 'Hoje';
  if (difference == 1) return 'Ontem';
  if (local.year == reference.year) return '${local.day} ${_monthsShort[local.month - 1]}';
  return formatDate(local);
}

/// Grupo do Histórico: «Hoje», «Ontem», «Esta semana», «Outubro», «Outubro de 2025».
String historyGroup(DateTime date, {DateTime? now}) {
  final local = date.toLocal();
  final reference = (now ?? DateTime.now()).toLocal();
  final difference = _day(reference).difference(_day(local)).inDays;
  if (difference <= 0) return 'Hoje';
  if (difference == 1) return 'Ontem';
  if (difference < 7) return 'Esta semana';
  final month = _monthsLong[local.month - 1];
  final capitalized = month[0].toUpperCase() + month.substring(1);
  return local.year == reference.year ? capitalized : '$capitalized de ${local.year}';
}

/// «Membro desde março de 2026».
String memberSince(DateTime date) {
  final local = date.toLocal();
  return 'Membro desde ${_monthsLong[local.month - 1]} de ${local.year}';
}

/// Duração de uma gravação: «0:07», «1:32».
String formatDuration(Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds % 60;
  return '$minutes:${_two(seconds)}';
}

/// «1 mensagem», «14 mensagens».
String plural(int count, String singular, String pluralForm) =>
    '$count ${count == 1 ? singular : pluralForm}';

/// Iniciais para o avatar: «Lucía Fernández» → «LF».
String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
}

/// O primeiro nome («Lucía Fernández» → «Lucía»), para frases curtas.
String firstName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.isEmpty || parts.first.isEmpty ? name : parts.first;
}
