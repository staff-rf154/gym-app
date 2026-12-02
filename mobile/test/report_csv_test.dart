import 'package:flutter_test/flutter_test.dart';
import 'package:gym_trainer/features/progress/report_csv.dart';
import 'package:gym_trainer/features/progress/report_models.dart';

void main() {
  test('buildWeightCsv writes BOM, headers and rows with semicolons', () {
    final csv = buildWeightCsv([
      WeightDynamicsPoint(
        measuredAt: DateTime(2026, 11, 17),
        weight: 81.25,
        fatMass: 18.4,
      ),
      WeightDynamicsPoint(measuredAt: DateTime(2026, 11, 18), weight: 80.9),
    ]);

    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv, contains('Дата;Вес, кг;Жир, %\r\n'));
    expect(csv, contains('17.11.2026;81.3;18.4\r\n'));
    expect(csv, contains('18.11.2026;80.9;\r\n'));
  });

  test('buildExercisesCsv escapes separators, quotes and newlines', () {
    final csv = buildExercisesCsv([
      ExerciseSummaryItem(
        exerciseId: '1',
        exerciseName: 'Жим; "лёжа"\nв зале',
        recordsCount: 3,
        firstWeight: 60,
        lastWeight: 70.5,
      ),
    ]);

    expect(
      csv,
      contains('Упражнение;Записей;Первый вес, кг;Последний вес, кг'),
    );
    expect(csv, contains('"Жим; ""лёжа""\nв зале";3;60.0;70.5'));
  });

  test('empty report writes only headers', () {
    expect(
      buildWeightCsv(const [])
          .split('\r\n')
          .where((line) => line.isNotEmpty)
          .length,
      1,
    );
    expect(
      buildExercisesCsv(const [])
          .split('\r\n')
          .where((line) => line.isNotEmpty)
          .length,
      1,
    );
  });
}
