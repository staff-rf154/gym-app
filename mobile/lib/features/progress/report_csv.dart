import 'package:intl/intl.dart';

import 'report_models.dart';

String buildWeightCsv(List<WeightDynamicsPoint> points) {
  final date = DateFormat('dd.MM.yyyy');
  return _csv([
    ['Дата', 'Вес, кг', 'Жир, %'],
    for (final point in points)
      [
        date.format(point.measuredAt),
        point.weight.toStringAsFixed(1),
        point.fatMass?.toStringAsFixed(1) ?? '',
      ],
  ]);
}

String buildExercisesCsv(List<ExerciseSummaryItem> items) {
  return _csv([
    ['Упражнение', 'Записей', 'Первый вес, кг', 'Последний вес, кг'],
    for (final item in items)
      [
        item.exerciseName,
        item.recordsCount.toString(),
        item.firstWeight?.toStringAsFixed(1) ?? '',
        item.lastWeight?.toStringAsFixed(1) ?? '',
      ],
  ]);
}

String _csv(List<List<String>> rows) {
  final lines = rows.map((row) => row.map(_escapeCell).join(';'));
  return '\uFEFF${lines.join('\r\n')}\r\n';
}

String _escapeCell(String value) {
  if (value.contains(';') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}
