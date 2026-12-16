import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_gunung/features/expo/data/decision_bank.dart';

void main() {
  test('ada tepat tiga keputusan untuk Level II, III, IV', () {
    expect(DecisionBank.all.length, 3);
    expect(DecisionBank.forLevel(2), same(DecisionBank.level2));
    expect(DecisionBank.forLevel(3), same(DecisionBank.level3));
    expect(DecisionBank.forLevel(4), same(DecisionBank.level4));
    expect(() => DecisionBank.forLevel(1), throwsArgumentError);
  });

  test('setiap pertanyaan punya 4 opsi, indeks benar valid, dan sumber', () {
    for (final q in DecisionBank.all) {
      expect(q.options.length, 4);
      expect(q.correctIndex, inInclusiveRange(0, 3));
      expect(q.explanation.trim().isNotEmpty, isTrue);
      expect(q.sourceLabel.trim().isNotEmpty, isTrue);
      expect(q.prompt.trim().isNotEmpty, isTrue);
    }
  });

  test('opsi jawaban tidak duplikat dalam satu pertanyaan', () {
    for (final q in DecisionBank.all) {
      expect(q.options.toSet().length, q.options.length);
    }
  });

  test('jawaban benar tiap level adalah tindakan penyelamatan, bukan menunggu', () {
    expect(DecisionBank.level2.correctOption, contains('Jauhi kawah'));
    expect(DecisionBank.level3.correctOption, contains('Bersiap evakuasi'));
    expect(DecisionBank.level4.correctOption, contains('Segera evakuasi'));
  });
}
