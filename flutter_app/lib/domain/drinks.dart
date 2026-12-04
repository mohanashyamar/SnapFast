class DrinkNote {
  const DrinkNote({required this.name, required this.note, required this.mayBreak});

  final String name;
  final String note;
  final bool mayBreak;
}

/// A local list. Notes are ordinary, not medical claims.
class DrinkCheck {
  const DrinkCheck._();

  static const disclaimer = 'These are ordinary notes, not medical advice.';

  static const items = <DrinkNote>[
    DrinkNote(name: 'Water', note: 'Usually kept during a fast.', mayBreak: false),
    DrinkNote(name: 'Sparkling water', note: 'Usually kept, when it is plain.', mayBreak: false),
    DrinkNote(name: 'Black coffee', note: 'Often kept, when it is plain.', mayBreak: false),
    DrinkNote(name: 'Plain tea', note: 'Often kept, when it has no milk or sugar.', mayBreak: false),
    DrinkNote(name: 'Herbal tea', note: 'Often kept, when it is unsweetened.', mayBreak: false),
    DrinkNote(name: 'Tea with milk', note: 'May break a fast.', mayBreak: true),
    DrinkNote(name: 'Coffee with milk', note: 'May break a fast.', mayBreak: true),
    DrinkNote(name: 'Juice', note: 'May break a fast.', mayBreak: true),
    DrinkNote(name: 'Soda', note: 'May break a fast.', mayBreak: true),
    DrinkNote(name: 'Diet soda', note: 'People differ. It may break a fast.', mayBreak: true),
    DrinkNote(name: 'Milk', note: 'May break a fast.', mayBreak: true),
    DrinkNote(name: 'Bone broth', note: 'May break a fast.', mayBreak: true),
  ];
}
