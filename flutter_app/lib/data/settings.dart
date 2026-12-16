import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/anchor_window.dart';
import '../domain/fasting.dart';
import '../domain/targets.dart';

Set<String> _stringSet(Object? raw) {
  if (raw is List) return raw.map((e) => e.toString()).toSet();
  return const {};
}

Set<int> _intSet(Object? raw) {
  if (raw is List) return raw.whereType<num>().map((e) => e.toInt()).toSet();
  return const {};
}

class Settings {
  const Settings({
    this.onboarded = false,
    this.healthAck = false,
    this.gentle = false,
    this.gentleSupport = false,
    this.faith = false,
    this.protocolId = '16:8',
    this.customFastHours = 16,
    this.eatingStartMinute = 12 * 60,
    this.anchorMeal = '',
    this.anchorMinute = 20 * 60,
    this.anchorShiftMinutes = 0,
    this.anchorShiftDay = 0,
    this.calorieTarget = 2000,
    this.proteinTarget = 120,
    this.carbTarget = 200,
    this.fatTarget = 60,
    this.lowDayCalories = 500,
    this.lowDays = const {1, 4},
    this.waterTarget = 2500,
    this.theme = 'dark',
    this.ramadanMode = 'auto',
    this.cityId = 'Dubai',
    this.pregnant = false,
    this.weightKg = 70,
    this.heightCm = 170,
    this.age = 30,
    this.bodyKnown = false,
    this.sex = 'male',
    this.goal = 'maintain',
    this.activity = 'light',
    this.activeFastStartMs = 0,
    this.scansToday = 0,
    this.scansDay = '',
    this.premium = false,
    this.visionConsent = false,
    this.reflection = '',
    this.palette = 'sage',
    this.cuisineId = '',
    this.regions = const {},
    this.foodPrefs = const {},
    this.observances = const {},
    this.quizWake = 7 * 60,
    this.quizExp = 'new',
    this.quizMain = 'lunch',
    this.repairWeek = 0,
    this.repairsUsed = 0,
    this.repairedDays = const {},
    this.remindersOn = false,
    this.hydrationReminders = false,
    this.quietHoursOn = false,
    this.quietStartMinute = 22 * 60,
    this.quietEndMinute = 7 * 60,
    this.materialYou = false,
    this.healthSync = false,
    this.healthLastSyncMs = 0,
    this.wearLastSyncMs = 0,
    this.premiumSource = '',
    this.haptics = true,
    this.dialFinish = 'obsidian',
    this.rhythmSeen = 0,
    this.weightUnit = 'kg',
    this.restDays = const {},
    this.savedPresets = '',
    this.weekPlan = '',
    this.weekPlanOn = false,
    this.stageAlerts = false,
    this.lessonsStartMs = 0,
    this.programOn = false,
    this.programStartMs = 0,
    this.programPaused = false,
    this.programHoldDay = 0,
    this.programEase = 0,
    this.coachConsent = false,
    this.showNutrients = true,
    this.measureUnit = 'cm',
    this.recipePlan = '',
    this.challengePlan = '',
    this.circleShare = 'off',
    this.restMode = false,
    this.crashReports = false,
  });

  final bool onboarded;
  final bool healthAck;
  final bool gentle;
  final bool gentleSupport;
  final bool faith;
  final String protocolId;
  final int customFastHours;
  final int eatingStartMinute;
  final String anchorMeal;
  final int anchorMinute;
  final int anchorShiftMinutes;
  final int anchorShiftDay;
  final int calorieTarget;
  final int proteinTarget;
  final int carbTarget;
  final int fatTarget;
  final int lowDayCalories;
  final Set<int> lowDays;
  final int waterTarget;
  final String theme;
  final String ramadanMode;
  final String cityId;
  final bool pregnant;
  final double weightKg;
  final double heightCm;
  final int age;
  final bool bodyKnown;
  final String sex;
  final String goal;
  final String activity;
  final int activeFastStartMs;
  final int scansToday;
  final String scansDay;
  final bool premium;
  final bool visionConsent;
  final String reflection;
  final String palette;
  final String cuisineId;
  final Set<String> regions;
  final Set<String> foodPrefs;
  final Set<String> observances;
  final int quizWake;
  final String quizExp;
  final String quizMain;
  final int repairWeek;
  final int repairsUsed;
  final Set<int> repairedDays;
  final bool remindersOn;
  final bool hydrationReminders;
  final bool quietHoursOn;
  final int quietStartMinute;
  final int quietEndMinute;
  final bool materialYou;
  final bool healthSync;
  final int healthLastSyncMs;
  final int wearLastSyncMs;
  final String premiumSource;
  final bool haptics;
  final String dialFinish;
  final int rhythmSeen;
  final String weightUnit;
  final Set<int> restDays;
  final String savedPresets;
  final String weekPlan;
  final bool weekPlanOn;
  final bool stageAlerts;
  final int lessonsStartMs;
  final bool programOn;
  final int programStartMs;
  final bool programPaused;
  final int programHoldDay;
  final int programEase;
  final bool coachConsent;
  final bool showNutrients;
  final String measureUnit;
  final String recipePlan;
  final String challengePlan;
  final String circleShare;
  final bool restMode;
  final bool crashReports;

  bool get hideNumbers => gentle;
  bool get hideScores => faith || gentle;

  /// True only after someone saves weight, height, and age. A skipped first run stays false.
  bool get hasBody => bodyKnown && weightKg >= 30 && heightCm >= 120 && age >= 16;

  /// Window open minute. An anchor meal wraps the window. A shift applies on its day only.
  int eatingStartFor(DateTime now) {
    if (anchorMeal.isEmpty) return eatingStartMinute;
    final hours = FastingEngine.fastHours(FastingInput(
      protocolId: protocolId,
      customFastHours: customFastHours,
      gentleSupport: gentleSupport,
      pregnant: pregnant,
    ));
    final eat = (24 - hours) * 60;
    if (eat <= 0 || eat >= 1440) return eatingStartMinute;
    final shift = anchorShiftDay == AnchorWindow.dayKey(now) ? anchorShiftMinutes : 0;
    return AnchorWindow.wrap(meal: anchorMeal, anchorMinute: anchorMinute, eatMinutes: eat, shiftMinutes: shift);
  }

  FastingInput get fasting => FastingInput(
        protocolId: protocolId,
        customFastHours: customFastHours,
        eatingStartMinute: eatingStartFor(DateTime.now()),
        calorieTarget: calorieTarget,
        lowDayCalories: lowDayCalories,
        lowDays: lowDays,
        activeFastStartMs: activeFastStartMs,
        gentleSupport: gentleSupport,
        pregnant: pregnant,
      );

  Profile get profile => Profile(
        weightKg: weightKg,
        heightCm: heightCm,
        age: age,
        sex: sex == 'female' ? Sex.female : Sex.male,
        goal: switch (goal) {
          'lose' => Goal.lose,
          'gain' => Goal.gain,
          _ => Goal.maintain,
        },
        activity: switch (activity) {
          'sedentary' => Activity.sedentary,
          'moderate' => Activity.moderate,
          'active' => Activity.active,
          'very' => Activity.veryActive,
          _ => Activity.light,
        },
      );

  int scansUsedOn(DateTime day) {
    final key = '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    return scansDay == key ? scansToday : 0;
  }

  Settings copyWith({
    bool? onboarded,
    bool? healthAck,
    bool? gentle,
    bool? gentleSupport,
    bool? faith,
    String? protocolId,
    int? customFastHours,
    int? eatingStartMinute,
    String? anchorMeal,
    int? anchorMinute,
    int? anchorShiftMinutes,
    int? anchorShiftDay,
    int? calorieTarget,
    int? proteinTarget,
    int? carbTarget,
    int? fatTarget,
    int? lowDayCalories,
    Set<int>? lowDays,
    int? waterTarget,
    String? theme,
    String? ramadanMode,
    String? cityId,
    bool? pregnant,
    double? weightKg,
    double? heightCm,
    int? age,
    bool? bodyKnown,
    String? sex,
    String? goal,
    String? activity,
    int? activeFastStartMs,
    int? scansToday,
    String? scansDay,
    bool? premium,
    bool? visionConsent,
    String? reflection,
    String? palette,
    String? cuisineId,
    Set<String>? regions,
    Set<String>? foodPrefs,
    Set<String>? observances,
    int? quizWake,
    String? quizExp,
    String? quizMain,
    int? repairWeek,
    int? repairsUsed,
    Set<int>? repairedDays,
    bool? remindersOn,
    bool? hydrationReminders,
    bool? quietHoursOn,
    int? quietStartMinute,
    int? quietEndMinute,
    bool? materialYou,
    bool? healthSync,
    int? healthLastSyncMs,
    int? wearLastSyncMs,
    String? premiumSource,
    bool? haptics,
    String? dialFinish,
    int? rhythmSeen,
    String? weightUnit,
    Set<int>? restDays,
    String? savedPresets,
    String? weekPlan,
    bool? weekPlanOn,
    bool? stageAlerts,
    int? lessonsStartMs,
    bool? programOn,
    int? programStartMs,
    bool? programPaused,
    int? programHoldDay,
    int? programEase,
    bool? coachConsent,
    bool? showNutrients,
    String? measureUnit,
    String? recipePlan,
    String? challengePlan,
    String? circleShare,
    bool? restMode,
    bool? crashReports,
  }) {
    return Settings(
      onboarded: onboarded ?? this.onboarded,
      healthAck: healthAck ?? this.healthAck,
      gentle: gentle ?? this.gentle,
      gentleSupport: gentleSupport ?? this.gentleSupport,
      faith: faith ?? this.faith,
      protocolId: protocolId ?? this.protocolId,
      customFastHours: customFastHours ?? this.customFastHours,
      eatingStartMinute: eatingStartMinute ?? this.eatingStartMinute,
      anchorMeal: anchorMeal ?? this.anchorMeal,
      anchorMinute: anchorMinute ?? this.anchorMinute,
      anchorShiftMinutes: anchorShiftMinutes ?? this.anchorShiftMinutes,
      anchorShiftDay: anchorShiftDay ?? this.anchorShiftDay,
      calorieTarget: calorieTarget ?? this.calorieTarget,
      proteinTarget: proteinTarget ?? this.proteinTarget,
      carbTarget: carbTarget ?? this.carbTarget,
      fatTarget: fatTarget ?? this.fatTarget,
      lowDayCalories: lowDayCalories ?? this.lowDayCalories,
      lowDays: lowDays ?? this.lowDays,
      waterTarget: waterTarget ?? this.waterTarget,
      theme: theme ?? this.theme,
      ramadanMode: ramadanMode ?? this.ramadanMode,
      cityId: cityId ?? this.cityId,
      pregnant: pregnant ?? this.pregnant,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      age: age ?? this.age,
      bodyKnown: bodyKnown ?? this.bodyKnown,
      sex: sex ?? this.sex,
      goal: goal ?? this.goal,
      activity: activity ?? this.activity,
      activeFastStartMs: activeFastStartMs ?? this.activeFastStartMs,
      scansToday: scansToday ?? this.scansToday,
      scansDay: scansDay ?? this.scansDay,
      premium: premium ?? this.premium,
      visionConsent: visionConsent ?? this.visionConsent,
      reflection: reflection ?? this.reflection,
      palette: palette ?? this.palette,
      cuisineId: cuisineId ?? this.cuisineId,
      regions: regions ?? this.regions,
      foodPrefs: foodPrefs ?? this.foodPrefs,
      observances: observances ?? this.observances,
      quizWake: quizWake ?? this.quizWake,
      quizExp: quizExp ?? this.quizExp,
      quizMain: quizMain ?? this.quizMain,
      repairWeek: repairWeek ?? this.repairWeek,
      repairsUsed: repairsUsed ?? this.repairsUsed,
      repairedDays: repairedDays ?? this.repairedDays,
      remindersOn: remindersOn ?? this.remindersOn,
      hydrationReminders: hydrationReminders ?? this.hydrationReminders,
      quietHoursOn: quietHoursOn ?? this.quietHoursOn,
      quietStartMinute: quietStartMinute ?? this.quietStartMinute,
      quietEndMinute: quietEndMinute ?? this.quietEndMinute,
      materialYou: materialYou ?? this.materialYou,
      healthSync: healthSync ?? this.healthSync,
      healthLastSyncMs: healthLastSyncMs ?? this.healthLastSyncMs,
      wearLastSyncMs: wearLastSyncMs ?? this.wearLastSyncMs,
      premiumSource: premiumSource ?? this.premiumSource,
      haptics: haptics ?? this.haptics,
      dialFinish: dialFinish ?? this.dialFinish,
      rhythmSeen: rhythmSeen ?? this.rhythmSeen,
      weightUnit: weightUnit ?? this.weightUnit,
      restDays: restDays ?? this.restDays,
      savedPresets: savedPresets ?? this.savedPresets,
      weekPlan: weekPlan ?? this.weekPlan,
      weekPlanOn: weekPlanOn ?? this.weekPlanOn,
      stageAlerts: stageAlerts ?? this.stageAlerts,
      lessonsStartMs: lessonsStartMs ?? this.lessonsStartMs,
      programOn: programOn ?? this.programOn,
      programStartMs: programStartMs ?? this.programStartMs,
      programPaused: programPaused ?? this.programPaused,
      programHoldDay: programHoldDay ?? this.programHoldDay,
      programEase: programEase ?? this.programEase,
      coachConsent: coachConsent ?? this.coachConsent,
      showNutrients: showNutrients ?? this.showNutrients,
      measureUnit: measureUnit ?? this.measureUnit,
      recipePlan: recipePlan ?? this.recipePlan,
      challengePlan: challengePlan ?? this.challengePlan,
      circleShare: circleShare ?? this.circleShare,
      restMode: restMode ?? this.restMode,
      crashReports: crashReports ?? this.crashReports,
    );
  }

  Map<String, Object?> toJson() => {
        'onboarded': onboarded,
        'healthAck': healthAck,
        'gentle': gentle,
        'gentleSupport': gentleSupport,
        'faith': faith,
        'protocol': protocolId,
        'customFast': customFastHours,
        'eatStart': eatingStartMinute,
        'anchorMeal': anchorMeal,
        'anchorMinute': anchorMinute,
        'anchorShiftMinutes': anchorShiftMinutes,
        'anchorShiftDay': anchorShiftDay,
        'kcal': calorieTarget,
        'p': proteinTarget,
        'c': carbTarget,
        'f': fatTarget,
        'lowKcal': lowDayCalories,
        'lowDays': lowDays.toList(),
        'waterTarget': waterTarget,
        'theme': theme,
        'ramadan': ramadanMode,
        'city': cityId,
        'pregBf': pregnant,
        'wKg': weightKg,
        'hCm': heightCm,
        'age': age,
        'bodyKnown': bodyKnown,
        'sex': sex,
        'goal': goal,
        'act': activity,
        'activeFastStartMs': activeFastStartMs,
        'scansToday': scansToday,
        'scansDay': scansDay,
        'premium': premium,
        'visionConsent': visionConsent,
        'reflection': reflection,
        'palette': palette,
        'cuisine': cuisineId,
        'regions': regions.toList(),
        'foodPrefs': foodPrefs.toList(),
        'observances': observances.toList(),
        'quizWake': quizWake,
        'quizExp': quizExp,
        'quizMain': quizMain,
        'repairWeek': repairWeek,
        'repairsUsed': repairsUsed,
        'repairedDays': repairedDays.toList(),
        'reminders': remindersOn,
        'hydrationReminders': hydrationReminders,
        'quietHoursOn': quietHoursOn,
        'quietStartMinute': quietStartMinute,
        'quietEndMinute': quietEndMinute,
        'materialYou': materialYou,
        'healthSync': healthSync,
        'healthLastSyncMs': healthLastSyncMs,
        'wearLastSyncMs': wearLastSyncMs,
        'premiumSource': premiumSource,
        'haptics': haptics,
        'dialFinish': dialFinish,
        'rhythmSeen': rhythmSeen,
        'weightUnit': weightUnit == 'lb' ? 'lb' : 'kg',
        'restDays': restDays.toList(),
        'savedPresets': savedPresets,
        'weekPlan': weekPlan,
        'weekPlanOn': weekPlanOn,
        'stageAlerts': stageAlerts,
        'lessonsStartMs': lessonsStartMs,
        'programOn': programOn,
        'programStartMs': programStartMs,
        'programPaused': programPaused,
        'programHoldDay': programHoldDay,
        'programEase': programEase,
        'coachConsent': coachConsent,
        'showNutrients': showNutrients,
        'measureUnit': measureUnit,
        'recipePlan': recipePlan,
        'challengePlan': challengePlan,
        'circleShare': circleShare,
        'restMode': restMode,
        'crashReports': crashReports,
      };

  static Settings fromJson(Map<String, Object?> o) {
    final days = o['lowDays'];
    return Settings(
      onboarded: o['onboarded'] == true,
      healthAck: o['healthAck'] == true,
      gentle: o['gentle'] == true,
      gentleSupport: o['gentleSupport'] == true,
      faith: o['faith'] == true,
      protocolId: o['protocol'] as String? ?? '16:8',
      customFastHours: (o['customFast'] as num?)?.toInt() ?? 16,
      eatingStartMinute: (o['eatStart'] as num?)?.toInt() ?? 12 * 60,
      anchorMeal: o['anchorMeal'] as String? ?? '',
      anchorMinute: (o['anchorMinute'] as num?)?.toInt() ?? 20 * 60,
      anchorShiftMinutes: (o['anchorShiftMinutes'] as num?)?.toInt() ?? 0,
      anchorShiftDay: (o['anchorShiftDay'] as num?)?.toInt() ?? 0,
      calorieTarget: (o['kcal'] as num?)?.toInt() ?? 2000,
      proteinTarget: (o['p'] as num?)?.toInt() ?? 120,
      carbTarget: (o['c'] as num?)?.toInt() ?? 200,
      fatTarget: (o['f'] as num?)?.toInt() ?? 60,
      lowDayCalories: (o['lowKcal'] as num?)?.toInt() ?? 500,
      lowDays: days is List ? days.map((e) => (e as num).toInt()).toSet() : const {1, 4},
      waterTarget: (o['waterTarget'] as num?)?.toInt() ?? 2500,
      theme: o['theme'] as String? ?? 'dark',
      ramadanMode: o['ramadan'] as String? ?? 'auto',
      cityId: o['city'] as String? ?? 'Dubai',
      pregnant: o['pregBf'] == true,
      weightKg: (o['wKg'] as num?)?.toDouble() ?? 70,
      heightCm: (o['hCm'] as num?)?.toDouble() ?? 170,
      age: (o['age'] as num?)?.toInt() ?? 30,
      bodyKnown: o.containsKey('bodyKnown') ? o['bodyKnown'] == true : o.containsKey('wKg'),
      sex: o['sex'] as String? ?? 'male',
      goal: o['goal'] as String? ?? 'maintain',
      activity: o['act'] as String? ?? 'light',
      activeFastStartMs: (o['activeFastStartMs'] as num?)?.toInt() ?? 0,
      scansToday: (o['scansToday'] as num?)?.toInt() ?? 0,
      scansDay: o['scansDay'] as String? ?? '',
      premium: o['premium'] == true,
      visionConsent: o['visionConsent'] == true,
      reflection: o['reflection'] as String? ?? '',
      palette: o['palette'] as String? ?? 'sage',
      cuisineId: o['cuisine'] as String? ?? '',
      regions: _stringSet(o['regions']),
      foodPrefs: _stringSet(o['foodPrefs']),
      observances: _stringSet(o['observances']),
      quizWake: (o['quizWake'] as num?)?.toInt() ?? 7 * 60,
      quizExp: o['quizExp'] as String? ?? 'new',
      quizMain: o['quizMain'] as String? ?? 'lunch',
      repairWeek: (o['repairWeek'] as num?)?.toInt() ?? 0,
      repairsUsed: (o['repairsUsed'] as num?)?.toInt() ?? 0,
      repairedDays: _intSet(o['repairedDays']),
      remindersOn: o['reminders'] == true,
      hydrationReminders: o['hydrationReminders'] == true,
      quietHoursOn: o['quietHoursOn'] == true,
      quietStartMinute: (o['quietStartMinute'] as num?)?.toInt() ?? 22 * 60,
      quietEndMinute: (o['quietEndMinute'] as num?)?.toInt() ?? 7 * 60,
      materialYou: o['materialYou'] == true,
      healthSync: o['healthSync'] == true,
      healthLastSyncMs: (o['healthLastSyncMs'] as num?)?.toInt() ?? 0,
      wearLastSyncMs: (o['wearLastSyncMs'] as num?)?.toInt() ?? 0,
      premiumSource: o['premiumSource'] as String? ?? '',
      haptics: o['haptics'] != false,
      dialFinish: o['dialFinish'] as String? ?? 'obsidian',
      rhythmSeen: (o['rhythmSeen'] as num?)?.toInt() ?? 0,
      weightUnit: o['weightUnit'] == 'lb' ? 'lb' : 'kg',
      restDays: _intSet(o['restDays']),
      savedPresets: o['savedPresets'] as String? ?? '',
      weekPlan: o['weekPlan'] as String? ?? '',
      weekPlanOn: o['weekPlanOn'] == true,
      stageAlerts: o['stageAlerts'] == true,
      lessonsStartMs: (o['lessonsStartMs'] as num?)?.toInt() ?? 0,
      programOn: o['programOn'] == true,
      programStartMs: (o['programStartMs'] as num?)?.toInt() ?? 0,
      programPaused: o['programPaused'] == true,
      programHoldDay: (o['programHoldDay'] as num?)?.toInt() ?? 0,
      programEase: (o['programEase'] as num?)?.toInt() ?? 0,
      coachConsent: o['coachConsent'] == true,
      showNutrients: o['showNutrients'] != false,
      measureUnit: o['measureUnit'] == 'in' ? 'in' : 'cm',
      recipePlan: o['recipePlan'] as String? ?? '',
      challengePlan: o['challengePlan'] as String? ?? '',
      circleShare: const {'off', 'fasting', 'finished', 'both'}.contains(o['circleShare']) ? o['circleShare'] as String : 'off',
      restMode: o['restMode'] == true,
      crashReports: o['crashReports'] == true,
    );
  }
}

abstract class SettingsStore {
  Future<void> save(Settings settings);
}

class MemorySettingsStore implements SettingsStore {
  Settings? saved;
  @override
  Future<void> save(Settings settings) async => saved = settings;
}

class PrefsSettingsStore implements SettingsStore {
  PrefsSettingsStore(this.prefs);
  final SharedPreferences prefs;
  static const key = 'snapfast.settings';

  Settings load() {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const Settings();
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return const Settings();
    return Settings.fromJson(Map<String, Object?>.from(decoded));
  }

  @override
  Future<void> save(Settings settings) => prefs.setString(key, jsonEncode(settings.toJson()));
}
