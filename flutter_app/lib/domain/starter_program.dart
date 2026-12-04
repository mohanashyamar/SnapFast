/// An optional 14-day walk from a 12-hour window toward the goal.
class StarterProgram {
  const StarterProgram._();

  static const length = 14;
  static const shortest = 12;

  static int dayIndex({required DateTime start, required DateTime now, required bool paused, required int holdDay}) {
    if (paused) {
      if (holdDay < 0) return 0;
      if (holdDay >= length) return length - 1;
      return holdDay;
    }
    final days = DateTime(now.year, now.month, now.day).difference(DateTime(start.year, start.month, start.day)).inDays;
    if (days < 0) return 0;
    if (days >= length) return length - 1;
    return days;
  }

  static int hours({required int day, required int goalHours, int ease = 0}) {
    final goal = goalHours < shortest ? shortest : (goalHours > 23 ? 23 : goalHours);
    final index = day < 0 ? 0 : (day >= length ? length - 1 : day);
    final span = goal - shortest;
    final stepped = span == 0 ? shortest : shortest + ((span * index) / (length - 1)).round();
    final eased = stepped - (ease < 0 ? 0 : (ease > 2 ? 2 : ease));
    if (eased < shortest) return shortest;
    if (eased > goal) return goal;
    return eased;
  }

  static String line({required int hours, required int goal, required bool gentle, required bool faith}) {
    if (gentle) {
      if (hours <= shortest) return 'A shorter window today. You can keep it here.';
      if (hours >= goal) return 'The window you were aiming for. It can stay soft.';
      return 'A little longer than the start. Still a gentle step.';
    }
    if (faith) {
      return hours >= goal ? 'A quiet window, at the length you chose.' : 'A quiet window for today. It can grow slowly.';
    }
    return 'About $hours hours today. The aim is $goal, and a shorter day is still a day.';
  }

  static String tip(int day, {required bool gentle, required bool faith}) {
    final index = day < 0 ? 0 : (day >= _tips.length ? _tips.length - 1 : day);
    if (gentle) return _gentle[index];
    if (faith) return _faith[index];
    return _tips[index];
  }

  static bool missed({required bool past, required bool logged}) => past && !logged;

  static const _tips = [
    'Start with the shorter window. Hunger can rise and fall.',
    'Water is enough between meals. A walk can pass the time.',
    'If yesterday was messy, today can be ordinary.',
    'The first meal can be simple. There is no perfect plate.',
    'A pause is allowed. The plan waits.',
    'Notice thirst before you call it hunger.',
    'Eat until comfortable, then stop. Leftovers can wait.',
    'A short walk after the meal is plenty.',
    'Social meals can sit inside the window.',
    'Travel days can be shorter. That still counts as care.',
    'Evening hunger often fades if you give it a little time.',
    'The window is a rhythm, not a score.',
    'You are close to the length you chose.',
    'The plan ends here. The window can stay, or you can rest.',
  ];

  static const _gentle = [
    'Start gently. Hunger can rise and fall.',
    'Water is enough between meals.',
    'A messy yesterday can stay there.',
    'The first meal can be simple.',
    'A pause is allowed. The plan waits.',
    'Thirst and hunger can feel alike.',
    'Eat until comfortable.',
    'A short walk is plenty.',
    'A shared meal can fit the window.',
    'A travel day can be softer.',
    'Evening hunger often fades.',
    'The window is a rhythm, not a score.',
    'You are close to the window you chose.',
    'The plan ends here. Rest is allowed.',
  ];

  static const _faith = [
    'A quiet start. Hunger can rise and fall.',
    'Water is a simple companion.',
    'A difficult day can stay behind you.',
    'Open the window with a simple meal.',
    'A pause is part of the practice.',
    'Notice thirst with patience.',
    'Eat until comfortable, without a contest.',
    'A calm walk is enough.',
    'A shared table can fit the window.',
    'Travel can be a softer day.',
    'Evening hunger can be met with patience.',
    'The window is a rhythm, not a score.',
    'The length you chose is close.',
    'The guided days end. The quiet can stay.',
  ];
}
