import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../debug_log.dart';
import '../domain/anchor_window.dart';
import '../domain/fast_clock.dart';
import '../domain/fast_resume.dart';
import '../domain/fasting.dart';
import '../domain/targets.dart';

Set<String> _stringSet(Object? raw) {
  if (raw is List) return raw.map((e) => e.toString()).toSet();
  return const {};
}

int? _asInt(Object? raw) {
  if (raw is num) return raw.toInt();
  if (raw is String) return int.tryParse(raw.trim());
  return null;
}

double? _asDouble(Object? raw) {
  if (raw is num) return raw.toDouble();
  if (raw is String) return double.tryParse(raw.trim());
  return null;
}

String _asText(Object? raw, String fallback) => raw is String ? raw : fallback;

Set<int> _intSet(Object? raw) {
  if (raw is List) return raw.map(_asInt).whereType<int>().toSet();
  return const {};
}

Set<int> _lowDays(Object? raw) {
  if (raw is! List) return const {1, 4};
  return raw.map(_asInt).whereType<int>().toSet();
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
    this.weightKg,
    this.heightCm,
    this.age,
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
    this.premiumExpiresAt = 0,
    this.ownerUid = '',
    this.localLocked = false,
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
    this.companionConsent = false,
    this.showNutrients = true,
    this.measureUnit = 'cm',
    this.recipePlan = '',
    this.challengePlan = '',
    this.circleShare = 'off',
    this.restMode = false,
    this.crashReports = false,
    this.diet = '',
    this.dishFixes = '',
    this.remindFastStart = true,
    this.remindFastEnd = true,
    this.remindWeekly = false,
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
  final double? weightKg;
  final double? heightCm;
  final int? age;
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
  final int premiumExpiresAt;
  final String ownerUid;
  final bool localLocked;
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
  final bool companionConsent;
  final bool showNutrients;
  final String measureUnit;
  final String recipePlan;
  final String challengePlan;
  final String circleShare;
  final bool restMode;
  final bool crashReports;
  final String diet;
  final String dishFixes;
  final bool remindFastStart;
  final bool remindFastEnd;
  final bool remindWeekly;

  bool get hideNumbers => gentle;
  bool get hideScores => faith || gentle;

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

  /// Null when the person skipped body, so targets are not invented from 70 kg, 170 cm, and age 30.
  Profile? get profile {
    final weight = weightKg;
    final height = heightCm;
    final years = age;
    if (weight == null || height == null || years == null) return null;
    return Profile(
        weightKg: weight,
        heightCm: height,
        age: years,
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
  }

  /// True only after a real body is stored. A skipped first run stays empty.
  bool get hasBody {
    final known = profile;
    return known != null && known.valid;
  }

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
    int? premiumExpiresAt,
    String? ownerUid,
    bool? localLocked,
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
    bool? companionConsent,
    bool? showNutrients,
    String? measureUnit,
    String? recipePlan,
    String? challengePlan,
    String? circleShare,
    bool? restMode,
    bool? crashReports,
    String? diet,
    String? dishFixes,
    bool? remindFastStart,
    bool? remindFastEnd,
    bool? remindWeekly,
    bool clearBody = false,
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
      weightKg: clearBody ? null : weightKg ?? this.weightKg,
      heightCm: clearBody ? null : heightCm ?? this.heightCm,
      age: clearBody ? null : age ?? this.age,
      bodyKnown: clearBody ? false : bodyKnown ?? this.bodyKnown,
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
      premiumExpiresAt: premiumExpiresAt ?? this.premiumExpiresAt,
      ownerUid: ownerUid ?? this.ownerUid,
      localLocked: localLocked ?? this.localLocked,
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
      companionConsent: companionConsent ?? this.companionConsent,
      showNutrients: showNutrients ?? this.showNutrients,
      measureUnit: measureUnit ?? this.measureUnit,
      recipePlan: recipePlan ?? this.recipePlan,
      challengePlan: challengePlan ?? this.challengePlan,
      circleShare: circleShare ?? this.circleShare,
      restMode: restMode ?? this.restMode,
      crashReports: crashReports ?? this.crashReports,
      diet: diet ?? this.diet,
      dishFixes: dishFixes ?? this.dishFixes,
      remindFastStart: remindFastStart ?? this.remindFastStart,
      remindFastEnd: remindFastEnd ?? this.remindFastEnd,
      remindWeekly: remindWeekly ?? this.remindWeekly,
    );
  }

  Map<String, Object?> toJson() {
    final map = <String, Object?>{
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
        'premiumExpiresAt': premiumExpiresAt,
        'ownerUid': ownerUid,
        'localLocked': localLocked,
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
        'companionConsent': companionConsent,
        'showNutrients': showNutrients,
        'measureUnit': measureUnit,
        'recipePlan': recipePlan,
        'challengePlan': challengePlan,
        'circleShare': circleShare,
        'restMode': restMode,
        'crashReports': crashReports,
        'diet': diet,
        'dishFixes': dishFixes,
        'remindFastStart': remindFastStart,
        'remindFastEnd': remindFastEnd,
        'remindWeekly': remindWeekly,
      };
    if (weightKg == null) map.remove('wKg');
    if (heightCm == null) map.remove('hCm');
    if (age == null) map.remove('age');
    return map;
  }

  static Settings fromJson(Map<String, Object?> o) {
    final share = o['circleShare'];
    return Settings(
      onboarded: o['onboarded'] == true,
      healthAck: o['healthAck'] == true,
      gentle: o['gentle'] == true,
      gentleSupport: o['gentleSupport'] == true,
      faith: o['faith'] == true,
      protocolId: _asText(o['protocol'], '16:8'),
      customFastHours: _asInt(o['customFast']) ?? 16,
      eatingStartMinute: _asInt(o['eatStart']) ?? 12 * 60,
      anchorMeal: _asText(o['anchorMeal'], ''),
      anchorMinute: _asInt(o['anchorMinute']) ?? 20 * 60,
      anchorShiftMinutes: _asInt(o['anchorShiftMinutes']) ?? 0,
      anchorShiftDay: _asInt(o['anchorShiftDay']) ?? 0,
      calorieTarget: _asInt(o['kcal']) ?? 2000,
      proteinTarget: _asInt(o['p']) ?? 120,
      carbTarget: _asInt(o['c']) ?? 200,
      fatTarget: _asInt(o['f']) ?? 60,
      lowDayCalories: _asInt(o['lowKcal']) ?? 500,
      lowDays: _lowDays(o['lowDays']),
      waterTarget: _asInt(o['waterTarget']) ?? 2500,
      theme: _asText(o['theme'], 'dark'),
      ramadanMode: _asText(o['ramadan'], 'auto'),
      cityId: _asText(o['city'], 'Dubai'),
      pregnant: o['pregBf'] == true,
      weightKg: o.containsKey('wKg') ? _asDouble(o['wKg']) : null,
      heightCm: o.containsKey('hCm') ? _asDouble(o['hCm']) : null,
      age: o.containsKey('age') ? _asInt(o['age']) : null,
      bodyKnown: o.containsKey('bodyKnown') ? o['bodyKnown'] == true : o.containsKey('wKg'),
      sex: _asText(o['sex'], 'male'),
      goal: _asText(o['goal'], 'maintain'),
      activity: _asText(o['act'], 'light'),
      activeFastStartMs: _asInt(o['activeFastStartMs']) ?? 0,
      scansToday: _asInt(o['scansToday']) ?? 0,
      scansDay: _asText(o['scansDay'], ''),
      premium: o['premium'] == true,
      visionConsent: o['visionConsent'] == true,
      reflection: _asText(o['reflection'], ''),
      palette: _asText(o['palette'], 'sage'),
      cuisineId: _asText(o['cuisine'], ''),
      regions: _stringSet(o['regions']),
      foodPrefs: _stringSet(o['foodPrefs']),
      observances: _stringSet(o['observances']),
      quizWake: _asInt(o['quizWake']) ?? 7 * 60,
      quizExp: _asText(o['quizExp'], 'new'),
      quizMain: _asText(o['quizMain'], 'lunch'),
      repairWeek: _asInt(o['repairWeek']) ?? 0,
      repairsUsed: _asInt(o['repairsUsed']) ?? 0,
      repairedDays: _intSet(o['repairedDays']),
      remindersOn: o['reminders'] == true,
      hydrationReminders: o['hydrationReminders'] == true,
      quietHoursOn: o['quietHoursOn'] == true,
      quietStartMinute: _asInt(o['quietStartMinute']) ?? 22 * 60,
      quietEndMinute: _asInt(o['quietEndMinute']) ?? 7 * 60,
      materialYou: o['materialYou'] == true,
      healthSync: o['healthSync'] == true,
      healthLastSyncMs: _asInt(o['healthLastSyncMs']) ?? 0,
      wearLastSyncMs: _asInt(o['wearLastSyncMs']) ?? 0,
      premiumSource: _asText(o['premiumSource'], ''),
      premiumExpiresAt: _asInt(o['premiumExpiresAt']) ?? 0,
      ownerUid: _asText(o['ownerUid'], ''),
      localLocked: o['localLocked'] == true,
      haptics: o['haptics'] != false,
      dialFinish: _asText(o['dialFinish'], 'obsidian'),
      rhythmSeen: _asInt(o['rhythmSeen']) ?? 0,
      weightUnit: o['weightUnit'] == 'lb' ? 'lb' : 'kg',
      restDays: _intSet(o['restDays']),
      savedPresets: _asText(o['savedPresets'], ''),
      weekPlan: _asText(o['weekPlan'], ''),
      weekPlanOn: o['weekPlanOn'] == true,
      stageAlerts: o['stageAlerts'] == true,
      lessonsStartMs: _asInt(o['lessonsStartMs']) ?? 0,
      programOn: o['programOn'] == true,
      programStartMs: _asInt(o['programStartMs']) ?? 0,
      programPaused: o['programPaused'] == true,
      programHoldDay: _asInt(o['programHoldDay']) ?? 0,
      programEase: _asInt(o['programEase']) ?? 0,
      coachConsent: o['coachConsent'] == true,
      companionConsent: o['companionConsent'] == true,
      showNutrients: o['showNutrients'] != false,
      measureUnit: o['measureUnit'] == 'in' ? 'in' : 'cm',
      recipePlan: _asText(o['recipePlan'], ''),
      challengePlan: _asText(o['challengePlan'], ''),
      circleShare: share is String && const {'off', 'fasting', 'finished', 'both'}.contains(share) ? share : 'off',
      restMode: o['restMode'] == true,
      crashReports: o['crashReports'] == true,
      diet: o['diet'] as String? ?? '',
      dishFixes: o['dishFixes'] as String? ?? '',
      remindFastStart: o['remindFastStart'] != false,
      remindFastEnd: o['remindFastEnd'] != false,
      remindWeekly: o['remindWeekly'] == true,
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
  static const fastKey = 'snapfast.fast';

  Settings load() {
    final mark = FastMark.decode(prefs.getString(fastKey));
    final settings = _readBlob();
    final start = FastMark.apply(settings.activeFastStartMs, mark);
    FastClock.remember(startUtcMs: start, elapsedAtStart: mark.elapsedAtStart);
    if (start == settings.activeFastStartMs) return settings;
    return settings.copyWith(activeFastStartMs: start);
  }

  Settings _readBlob() {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const Settings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const Settings();
      return Settings.fromJson(Map<String, Object?>.from(decoded));
    } catch (error) {
      debugNote('settings', error);
      return const Settings();
    }
  }

  @override
  Future<void> save(Settings settings) async {
    // The small fast mark is written first. A kill between the two writes
    // still knows whether a fast is open.
    final FastMark mark;
    if (settings.activeFastStartMs > 0) {
      mark = FastMark.open(settings.activeFastStartMs, elapsedAtStart: FastClock.capture(settings.activeFastStartMs));
    } else {
      FastClock.remember(startUtcMs: 0, elapsedAtStart: null);
      mark = const FastMark.closed();
    }
    await prefs.setString(fastKey, mark.encode());
    await prefs.setString(key, jsonEncode(settings.toJson()));
  }
}
