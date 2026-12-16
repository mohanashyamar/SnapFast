import 'package:flutter_test/flutter_test.dart';
import 'package:snapfast/domain/fasting.dart';

void main() {
  test('stage names mark time and do not claim a body change', () {
    const banned = [
      'ketosis',
      'autophagy',
      'fat burn',
      'fat-burn',
      'ketone',
      'digestion',
      'carbohydrate',
      'cellular',
      'recycling',
      'doctor',
      'should',
      'must',
    ];
    for (final stage in Stage.values) {
      final spoken = '${stage.label} ${stage.mark} ${FastingEngine.stageNoteFor(stage)}'.toLowerCase();
      for (final word in banned) {
        expect(spoken.contains(word), isFalse, reason: '${stage.name} $word');
      }
      expect(RegExp(r'\d').hasMatch(stage.label), isFalse, reason: stage.name);
      expect(RegExp(r'\d').hasMatch(FastingEngine.stageNoteFor(stage)), isFalse, reason: stage.name);
    }
    final note = FastingEngine.stageNote.toLowerCase();
    expect(note, contains('not medical advice'));
    expect(note, contains('mark time'));
    for (final word in banned) {
      expect(note.contains(word), isFalse, reason: word);
    }
    expect(Stage.fed.label, 'Starting out');
    expect(Stage.early.label, 'Settling in');
    expect(Stage.fatBurn.label, 'Steady');
    expect(Stage.ketosis.label, 'Deep in your fast');
    expect(Stage.autophagy.label, 'A long stretch');
    expect(Stage.fed.fromHours, 0);
    expect(Stage.early.fromHours, 4);
    expect(Stage.fatBurn.fromHours, 12);
    expect(Stage.ketosis.fromHours, 18);
    expect(Stage.autophagy.fromHours, 24);
  });
}
