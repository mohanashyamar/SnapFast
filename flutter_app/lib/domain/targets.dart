enum Sex { male, female }

enum Goal { lose, maintain, gain }

enum Activity { sedentary, light, moderate, active, veryActive }

extension ActivityFactor on Activity {
  double get factor => switch (this) {
        Activity.sedentary => 1.2,
        Activity.light => 1.375,
        Activity.moderate => 1.55,
        Activity.active => 1.725,
        Activity.veryActive => 1.9,
      };
}

extension GoalDelta on Goal {
  int get kcalDelta => switch (this) {
        Goal.lose => -500,
        Goal.maintain => 0,
        Goal.gain => 300,
      };

  double get proteinPerKg => switch (this) {
        Goal.lose => 2.0,
        Goal.maintain => 1.6,
        Goal.gain => 1.8,
      };
}

class Profile {
  const Profile({
    this.weightKg = 70,
    this.heightCm = 170,
    this.age = 30,
    this.sex = Sex.male,
    this.goal = Goal.maintain,
    this.activity = Activity.light,
  });

  final double weightKg;
  final double heightCm;
  final int age;
  final Sex sex;
  final Goal goal;
  final Activity activity;

  bool get valid => weightKg >= 30 && weightKg <= 300 && heightCm >= 120 && heightCm <= 230 && age >= 16 && age <= 100;
}

class Targets {
  const Targets({required this.bmr, required this.tdee, required this.calories, required this.proteinG, required this.carbsG, required this.fatG});
  final int bmr;
  final int tdee;
  final int calories;
  final int proteinG;
  final int carbsG;
  final int fatG;
}

/// Mifflin-St Jeor BMR times activity, then the goal adjustment. Not medical advice.
class TargetCalculator {
  const TargetCalculator._();

  static double bmr(Profile p) => 10 * p.weightKg + 6.25 * p.heightCm - 5 * p.age + (p.sex == Sex.male ? 5 : -161);

  static Targets compute(Profile p) {
    final base = bmr(p);
    final tdee = base * p.activity.factor;
    final floor = p.sex == Sex.male ? 1500 : 1200;
    final kcal = (tdee + p.goal.kcalDelta).round().clamp(floor, 10000);
    final protein = (p.weightKg * p.goal.proteinPerKg).round();
    final fat = (kcal * 0.25 / 9).round();
    final carbs = ((kcal - protein * 4 - fat * 9) / 4).round().clamp(50, 10000);
    return Targets(bmr: base.round(), tdee: tdee.round(), calories: kcal, proteinG: protein, carbsG: carbs, fatG: fat);
  }
}
