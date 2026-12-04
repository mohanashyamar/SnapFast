// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'db.dart';

// ignore_for_file: type=lint
class $MealRowsTable extends MealRows with TableInfo<$MealRowsTable, MealRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MealRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<int> timestamp = GeneratedColumn<int>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _caloriesMeta = const VerificationMeta(
    'calories',
  );
  @override
  late final GeneratedColumn<int> calories = GeneratedColumn<int>(
    'calories',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _proteinGMeta = const VerificationMeta(
    'proteinG',
  );
  @override
  late final GeneratedColumn<double> proteinG = GeneratedColumn<double>(
    'protein_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _carbsGMeta = const VerificationMeta('carbsG');
  @override
  late final GeneratedColumn<double> carbsG = GeneratedColumn<double>(
    'carbs_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fatGMeta = const VerificationMeta('fatG');
  @override
  late final GeneratedColumn<double> fatG = GeneratedColumn<double>(
    'fat_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _photoPathMeta = const VerificationMeta(
    'photoPath',
  );
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
    'photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _withinWindowMeta = const VerificationMeta(
    'withinWindow',
  );
  @override
  late final GeneratedColumn<bool> withinWindow = GeneratedColumn<bool>(
    'within_window',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("within_window" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _itemsJsonMeta = const VerificationMeta(
    'itemsJson',
  );
  @override
  late final GeneratedColumn<String> itemsJson = GeneratedColumn<String>(
    'items_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _pinnedMeta = const VerificationMeta('pinned');
  @override
  late final GeneratedColumn<bool> pinned = GeneratedColumn<bool>(
    'pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pinned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _fiberGMeta = const VerificationMeta('fiberG');
  @override
  late final GeneratedColumn<double> fiberG = GeneratedColumn<double>(
    'fiber_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sugarGMeta = const VerificationMeta('sugarG');
  @override
  late final GeneratedColumn<double> sugarG = GeneratedColumn<double>(
    'sugar_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sodiumMgMeta = const VerificationMeta(
    'sodiumMg',
  );
  @override
  late final GeneratedColumn<double> sodiumMg = GeneratedColumn<double>(
    'sodium_mg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    timestamp,
    name,
    calories,
    proteinG,
    carbsG,
    fatG,
    photoPath,
    withinWindow,
    source,
    itemsJson,
    pinned,
    fiberG,
    sugarG,
    sodiumMg,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meal_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<MealRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('calories')) {
      context.handle(
        _caloriesMeta,
        calories.isAcceptableOrUnknown(data['calories']!, _caloriesMeta),
      );
    } else if (isInserting) {
      context.missing(_caloriesMeta);
    }
    if (data.containsKey('protein_g')) {
      context.handle(
        _proteinGMeta,
        proteinG.isAcceptableOrUnknown(data['protein_g']!, _proteinGMeta),
      );
    } else if (isInserting) {
      context.missing(_proteinGMeta);
    }
    if (data.containsKey('carbs_g')) {
      context.handle(
        _carbsGMeta,
        carbsG.isAcceptableOrUnknown(data['carbs_g']!, _carbsGMeta),
      );
    } else if (isInserting) {
      context.missing(_carbsGMeta);
    }
    if (data.containsKey('fat_g')) {
      context.handle(
        _fatGMeta,
        fatG.isAcceptableOrUnknown(data['fat_g']!, _fatGMeta),
      );
    } else if (isInserting) {
      context.missing(_fatGMeta);
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('within_window')) {
      context.handle(
        _withinWindowMeta,
        withinWindow.isAcceptableOrUnknown(
          data['within_window']!,
          _withinWindowMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('items_json')) {
      context.handle(
        _itemsJsonMeta,
        itemsJson.isAcceptableOrUnknown(data['items_json']!, _itemsJsonMeta),
      );
    }
    if (data.containsKey('pinned')) {
      context.handle(
        _pinnedMeta,
        pinned.isAcceptableOrUnknown(data['pinned']!, _pinnedMeta),
      );
    }
    if (data.containsKey('fiber_g')) {
      context.handle(
        _fiberGMeta,
        fiberG.isAcceptableOrUnknown(data['fiber_g']!, _fiberGMeta),
      );
    }
    if (data.containsKey('sugar_g')) {
      context.handle(
        _sugarGMeta,
        sugarG.isAcceptableOrUnknown(data['sugar_g']!, _sugarGMeta),
      );
    }
    if (data.containsKey('sodium_mg')) {
      context.handle(
        _sodiumMgMeta,
        sodiumMg.isAcceptableOrUnknown(data['sodium_mg']!, _sodiumMgMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MealRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MealRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timestamp'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      calories: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}calories'],
      )!,
      proteinG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}protein_g'],
      )!,
      carbsG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}carbs_g'],
      )!,
      fatG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fat_g'],
      )!,
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      withinWindow: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}within_window'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      itemsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}items_json'],
      )!,
      pinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pinned'],
      )!,
      fiberG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fiber_g'],
      )!,
      sugarG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sugar_g'],
      )!,
      sodiumMg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sodium_mg'],
      )!,
    );
  }

  @override
  $MealRowsTable createAlias(String alias) {
    return $MealRowsTable(attachedDatabase, alias);
  }
}

class MealRow extends DataClass implements Insertable<MealRow> {
  final int id;
  final int timestamp;
  final String name;
  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String? photoPath;
  final bool withinWindow;
  final String source;
  final String itemsJson;
  final bool pinned;
  final double fiberG;
  final double sugarG;
  final double sodiumMg;
  const MealRow({
    required this.id,
    required this.timestamp,
    required this.name,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.photoPath,
    required this.withinWindow,
    required this.source,
    required this.itemsJson,
    this.pinned = false,
    this.fiberG = 0,
    this.sugarG = 0,
    this.sodiumMg = 0,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['timestamp'] = Variable<int>(timestamp);
    map['name'] = Variable<String>(name);
    map['calories'] = Variable<int>(calories);
    map['protein_g'] = Variable<double>(proteinG);
    map['carbs_g'] = Variable<double>(carbsG);
    map['fat_g'] = Variable<double>(fatG);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    map['within_window'] = Variable<bool>(withinWindow);
    map['source'] = Variable<String>(source);
    map['items_json'] = Variable<String>(itemsJson);
    map['pinned'] = Variable<bool>(pinned);
    map['fiber_g'] = Variable<double>(fiberG);
    map['sugar_g'] = Variable<double>(sugarG);
    map['sodium_mg'] = Variable<double>(sodiumMg);
    return map;
  }

  MealRowsCompanion toCompanion(bool nullToAbsent) {
    return MealRowsCompanion(
      id: Value(id),
      timestamp: Value(timestamp),
      name: Value(name),
      calories: Value(calories),
      proteinG: Value(proteinG),
      carbsG: Value(carbsG),
      fatG: Value(fatG),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      withinWindow: Value(withinWindow),
      source: Value(source),
      itemsJson: Value(itemsJson),
      pinned: Value(pinned),
      fiberG: Value(fiberG),
      sugarG: Value(sugarG),
      sodiumMg: Value(sodiumMg),
    );
  }

  factory MealRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MealRow(
      id: serializer.fromJson<int>(json['id']),
      timestamp: serializer.fromJson<int>(json['timestamp']),
      name: serializer.fromJson<String>(json['name']),
      calories: serializer.fromJson<int>(json['calories']),
      proteinG: serializer.fromJson<double>(json['proteinG']),
      carbsG: serializer.fromJson<double>(json['carbsG']),
      fatG: serializer.fromJson<double>(json['fatG']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      withinWindow: serializer.fromJson<bool>(json['withinWindow']),
      source: serializer.fromJson<String>(json['source']),
      itemsJson: serializer.fromJson<String>(json['itemsJson']),
      pinned: serializer.fromJson<bool?>(json['pinned']) ?? false,
      fiberG: serializer.fromJson<double?>(json['fiberG']) ?? 0,
      sugarG: serializer.fromJson<double?>(json['sugarG']) ?? 0,
      sodiumMg: serializer.fromJson<double?>(json['sodiumMg']) ?? 0,
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'timestamp': serializer.toJson<int>(timestamp),
      'name': serializer.toJson<String>(name),
      'calories': serializer.toJson<int>(calories),
      'proteinG': serializer.toJson<double>(proteinG),
      'carbsG': serializer.toJson<double>(carbsG),
      'fatG': serializer.toJson<double>(fatG),
      'photoPath': serializer.toJson<String?>(photoPath),
      'withinWindow': serializer.toJson<bool>(withinWindow),
      'source': serializer.toJson<String>(source),
      'itemsJson': serializer.toJson<String>(itemsJson),
      'pinned': serializer.toJson<bool>(pinned),
      'fiberG': serializer.toJson<double>(fiberG),
      'sugarG': serializer.toJson<double>(sugarG),
      'sodiumMg': serializer.toJson<double>(sodiumMg),
    };
  }

  MealRow copyWith({
    int? id,
    int? timestamp,
    String? name,
    int? calories,
    double? proteinG,
    double? carbsG,
    double? fatG,
    Value<String?> photoPath = const Value.absent(),
    bool? withinWindow,
    String? source,
    String? itemsJson,
    bool? pinned,
    double? fiberG,
    double? sugarG,
    double? sodiumMg,
  }) => MealRow(
    id: id ?? this.id,
    timestamp: timestamp ?? this.timestamp,
    name: name ?? this.name,
    calories: calories ?? this.calories,
    proteinG: proteinG ?? this.proteinG,
    carbsG: carbsG ?? this.carbsG,
    fatG: fatG ?? this.fatG,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    withinWindow: withinWindow ?? this.withinWindow,
    source: source ?? this.source,
    itemsJson: itemsJson ?? this.itemsJson,
    pinned: pinned ?? this.pinned,
    fiberG: fiberG ?? this.fiberG,
    sugarG: sugarG ?? this.sugarG,
    sodiumMg: sodiumMg ?? this.sodiumMg,
  );
  MealRow copyWithCompanion(MealRowsCompanion data) {
    return MealRow(
      id: data.id.present ? data.id.value : this.id,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      name: data.name.present ? data.name.value : this.name,
      calories: data.calories.present ? data.calories.value : this.calories,
      proteinG: data.proteinG.present ? data.proteinG.value : this.proteinG,
      carbsG: data.carbsG.present ? data.carbsG.value : this.carbsG,
      fatG: data.fatG.present ? data.fatG.value : this.fatG,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      withinWindow: data.withinWindow.present
          ? data.withinWindow.value
          : this.withinWindow,
      source: data.source.present ? data.source.value : this.source,
      itemsJson: data.itemsJson.present ? data.itemsJson.value : this.itemsJson,
      pinned: data.pinned.present ? data.pinned.value : this.pinned,
      fiberG: data.fiberG.present ? data.fiberG.value : this.fiberG,
      sugarG: data.sugarG.present ? data.sugarG.value : this.sugarG,
      sodiumMg: data.sodiumMg.present ? data.sodiumMg.value : this.sodiumMg,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MealRow(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('name: $name, ')
          ..write('calories: $calories, ')
          ..write('proteinG: $proteinG, ')
          ..write('carbsG: $carbsG, ')
          ..write('fatG: $fatG, ')
          ..write('photoPath: $photoPath, ')
          ..write('withinWindow: $withinWindow, ')
          ..write('source: $source, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('pinned: $pinned, ')
          ..write('fiberG: $fiberG, ')
          ..write('sugarG: $sugarG, ')
          ..write('sodiumMg: $sodiumMg')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    timestamp,
    name,
    calories,
    proteinG,
    carbsG,
    fatG,
    photoPath,
    withinWindow,
    source,
    itemsJson,
    pinned,
    fiberG,
    sugarG,
    sodiumMg,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MealRow &&
          other.id == this.id &&
          other.timestamp == this.timestamp &&
          other.name == this.name &&
          other.calories == this.calories &&
          other.proteinG == this.proteinG &&
          other.carbsG == this.carbsG &&
          other.fatG == this.fatG &&
          other.photoPath == this.photoPath &&
          other.withinWindow == this.withinWindow &&
          other.source == this.source &&
          other.itemsJson == this.itemsJson &&
          other.pinned == this.pinned &&
          other.fiberG == this.fiberG &&
          other.sugarG == this.sugarG &&
          other.sodiumMg == this.sodiumMg);
}

class MealRowsCompanion extends UpdateCompanion<MealRow> {
  final Value<int> id;
  final Value<int> timestamp;
  final Value<String> name;
  final Value<int> calories;
  final Value<double> proteinG;
  final Value<double> carbsG;
  final Value<double> fatG;
  final Value<String?> photoPath;
  final Value<bool> withinWindow;
  final Value<String> source;
  final Value<String> itemsJson;
  final Value<bool> pinned;
  final Value<double> fiberG;
  final Value<double> sugarG;
  final Value<double> sodiumMg;
  const MealRowsCompanion({
    this.id = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.name = const Value.absent(),
    this.calories = const Value.absent(),
    this.proteinG = const Value.absent(),
    this.carbsG = const Value.absent(),
    this.fatG = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.withinWindow = const Value.absent(),
    this.source = const Value.absent(),
    this.itemsJson = const Value.absent(),
    this.pinned = const Value.absent(),
    this.fiberG = const Value.absent(),
    this.sugarG = const Value.absent(),
    this.sodiumMg = const Value.absent(),
  });
  MealRowsCompanion.insert({
    this.id = const Value.absent(),
    required int timestamp,
    required String name,
    required int calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    this.photoPath = const Value.absent(),
    this.withinWindow = const Value.absent(),
    this.source = const Value.absent(),
    this.itemsJson = const Value.absent(),
    this.pinned = const Value.absent(),
    this.fiberG = const Value.absent(),
    this.sugarG = const Value.absent(),
    this.sodiumMg = const Value.absent(),
  }) : timestamp = Value(timestamp),
       name = Value(name),
       calories = Value(calories),
       proteinG = Value(proteinG),
       carbsG = Value(carbsG),
       fatG = Value(fatG);
  static Insertable<MealRow> custom({
    Expression<int>? id,
    Expression<int>? timestamp,
    Expression<String>? name,
    Expression<int>? calories,
    Expression<double>? proteinG,
    Expression<double>? carbsG,
    Expression<double>? fatG,
    Expression<String>? photoPath,
    Expression<bool>? withinWindow,
    Expression<String>? source,
    Expression<String>? itemsJson,
    Expression<bool>? pinned,
    Expression<double>? fiberG,
    Expression<double>? sugarG,
    Expression<double>? sodiumMg,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (timestamp != null) 'timestamp': timestamp,
      if (name != null) 'name': name,
      if (calories != null) 'calories': calories,
      if (proteinG != null) 'protein_g': proteinG,
      if (carbsG != null) 'carbs_g': carbsG,
      if (fatG != null) 'fat_g': fatG,
      if (photoPath != null) 'photo_path': photoPath,
      if (withinWindow != null) 'within_window': withinWindow,
      if (source != null) 'source': source,
      if (itemsJson != null) 'items_json': itemsJson,
      if (pinned != null) 'pinned': pinned,
      if (fiberG != null) 'fiber_g': fiberG,
      if (sugarG != null) 'sugar_g': sugarG,
      if (sodiumMg != null) 'sodium_mg': sodiumMg,
    });
  }

  MealRowsCompanion copyWith({
    Value<int>? id,
    Value<int>? timestamp,
    Value<String>? name,
    Value<int>? calories,
    Value<double>? proteinG,
    Value<double>? carbsG,
    Value<double>? fatG,
    Value<String?>? photoPath,
    Value<bool>? withinWindow,
    Value<String>? source,
    Value<String>? itemsJson,
    Value<bool>? pinned,
    Value<double>? fiberG,
    Value<double>? sugarG,
    Value<double>? sodiumMg,
  }) {
    return MealRowsCompanion(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      name: name ?? this.name,
      calories: calories ?? this.calories,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
      photoPath: photoPath ?? this.photoPath,
      withinWindow: withinWindow ?? this.withinWindow,
      source: source ?? this.source,
      itemsJson: itemsJson ?? this.itemsJson,
      pinned: pinned ?? this.pinned,
      fiberG: fiberG ?? this.fiberG,
      sugarG: sugarG ?? this.sugarG,
      sodiumMg: sodiumMg ?? this.sodiumMg,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<int>(timestamp.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (calories.present) {
      map['calories'] = Variable<int>(calories.value);
    }
    if (proteinG.present) {
      map['protein_g'] = Variable<double>(proteinG.value);
    }
    if (carbsG.present) {
      map['carbs_g'] = Variable<double>(carbsG.value);
    }
    if (fatG.present) {
      map['fat_g'] = Variable<double>(fatG.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (withinWindow.present) {
      map['within_window'] = Variable<bool>(withinWindow.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (itemsJson.present) {
      map['items_json'] = Variable<String>(itemsJson.value);
    }
    if (pinned.present) {
      map['pinned'] = Variable<bool>(pinned.value);
    }
    if (fiberG.present) {
      map['fiber_g'] = Variable<double>(fiberG.value);
    }
    if (sugarG.present) {
      map['sugar_g'] = Variable<double>(sugarG.value);
    }
    if (sodiumMg.present) {
      map['sodium_mg'] = Variable<double>(sodiumMg.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MealRowsCompanion(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('name: $name, ')
          ..write('calories: $calories, ')
          ..write('proteinG: $proteinG, ')
          ..write('carbsG: $carbsG, ')
          ..write('fatG: $fatG, ')
          ..write('photoPath: $photoPath, ')
          ..write('withinWindow: $withinWindow, ')
          ..write('source: $source, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('pinned: $pinned, ')
          ..write('fiberG: $fiberG, ')
          ..write('sugarG: $sugarG, ')
          ..write('sodiumMg: $sodiumMg')
          ..write(')'))
        .toString();
  }
}

class $FastRowsTable extends FastRows with TableInfo<$FastRowsTable, FastRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FastRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _startMsMeta = const VerificationMeta(
    'startMs',
  );
  @override
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
    'start_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  @override
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
    'end_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetHoursMeta = const VerificationMeta(
    'targetHours',
  );
  @override
  late final GeneratedColumn<int> targetHours = GeneratedColumn<int>(
    'target_hours',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _protocolIdMeta = const VerificationMeta(
    'protocolId',
  );
  @override
  late final GeneratedColumn<String> protocolId = GeneratedColumn<String>(
    'protocol_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _feelMeta = const VerificationMeta('feel');
  @override
  late final GeneratedColumn<String> feel = GeneratedColumn<String>(
    'feel',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    startMs,
    endMs,
    targetHours,
    protocolId,
    feel,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fast_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<FastRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('start_ms')) {
      context.handle(
        _startMsMeta,
        startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta),
      );
    } else if (isInserting) {
      context.missing(_startMsMeta);
    }
    if (data.containsKey('end_ms')) {
      context.handle(
        _endMsMeta,
        endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta),
      );
    }
    if (data.containsKey('target_hours')) {
      context.handle(
        _targetHoursMeta,
        targetHours.isAcceptableOrUnknown(
          data['target_hours']!,
          _targetHoursMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetHoursMeta);
    }
    if (data.containsKey('protocol_id')) {
      context.handle(
        _protocolIdMeta,
        protocolId.isAcceptableOrUnknown(data['protocol_id']!, _protocolIdMeta),
      );
    } else if (isInserting) {
      context.missing(_protocolIdMeta);
    }
    if (data.containsKey('feel')) {
      context.handle(
        _feelMeta,
        feel.isAcceptableOrUnknown(data['feel']!, _feelMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FastRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FastRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      ),
      targetHours: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_hours'],
      )!,
      protocolId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}protocol_id'],
      )!,
      feel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feel'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
    );
  }

  @override
  $FastRowsTable createAlias(String alias) {
    return $FastRowsTable(attachedDatabase, alias);
  }
}

class FastRow extends DataClass implements Insertable<FastRow> {
  final int id;
  final int startMs;
  final int? endMs;
  final int targetHours;
  final String protocolId;
  final String? feel;
  final String note;
  const FastRow({
    required this.id,
    required this.startMs,
    this.endMs,
    required this.targetHours,
    required this.protocolId,
    this.feel,
    this.note = '',
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['start_ms'] = Variable<int>(startMs);
    if (!nullToAbsent || endMs != null) {
      map['end_ms'] = Variable<int>(endMs);
    }
    map['target_hours'] = Variable<int>(targetHours);
    map['protocol_id'] = Variable<String>(protocolId);
    if (!nullToAbsent || feel != null) {
      map['feel'] = Variable<String>(feel);
    }
    map['note'] = Variable<String>(note);
    return map;
  }

  FastRowsCompanion toCompanion(bool nullToAbsent) {
    return FastRowsCompanion(
      id: Value(id),
      startMs: Value(startMs),
      endMs: endMs == null && nullToAbsent
          ? const Value.absent()
          : Value(endMs),
      targetHours: Value(targetHours),
      protocolId: Value(protocolId),
      feel: feel == null && nullToAbsent ? const Value.absent() : Value(feel),
      note: Value(note),
    );
  }

  factory FastRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FastRow(
      id: serializer.fromJson<int>(json['id']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int?>(json['endMs']),
      targetHours: serializer.fromJson<int>(json['targetHours']),
      protocolId: serializer.fromJson<String>(json['protocolId']),
      feel: serializer.fromJson<String?>(json['feel']),
      note: serializer.fromJson<String?>(json['note']) ?? '',
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int?>(endMs),
      'targetHours': serializer.toJson<int>(targetHours),
      'protocolId': serializer.toJson<String>(protocolId),
      'feel': serializer.toJson<String?>(feel),
      'note': serializer.toJson<String>(note),
    };
  }

  FastRow copyWith({
    int? id,
    int? startMs,
    Value<int?> endMs = const Value.absent(),
    int? targetHours,
    String? protocolId,
    Value<String?> feel = const Value.absent(),
    String? note,
  }) => FastRow(
    id: id ?? this.id,
    startMs: startMs ?? this.startMs,
    endMs: endMs.present ? endMs.value : this.endMs,
    targetHours: targetHours ?? this.targetHours,
    protocolId: protocolId ?? this.protocolId,
    feel: feel.present ? feel.value : this.feel,
    note: note ?? this.note,
  );
  FastRow copyWithCompanion(FastRowsCompanion data) {
    return FastRow(
      id: data.id.present ? data.id.value : this.id,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      targetHours: data.targetHours.present
          ? data.targetHours.value
          : this.targetHours,
      protocolId: data.protocolId.present
          ? data.protocolId.value
          : this.protocolId,
      feel: data.feel.present ? data.feel.value : this.feel,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FastRow(')
          ..write('id: $id, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('targetHours: $targetHours, ')
          ..write('protocolId: $protocolId, ')
          ..write('feel: $feel, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, startMs, endMs, targetHours, protocolId, feel, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FastRow &&
          other.id == this.id &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.targetHours == this.targetHours &&
          other.protocolId == this.protocolId &&
          other.feel == this.feel &&
          other.note == this.note);
}

class FastRowsCompanion extends UpdateCompanion<FastRow> {
  final Value<int> id;
  final Value<int> startMs;
  final Value<int?> endMs;
  final Value<int> targetHours;
  final Value<String> protocolId;
  final Value<String?> feel;
  final Value<String> note;
  const FastRowsCompanion({
    this.id = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.targetHours = const Value.absent(),
    this.protocolId = const Value.absent(),
    this.feel = const Value.absent(),
    this.note = const Value.absent(),
  });
  FastRowsCompanion.insert({
    this.id = const Value.absent(),
    required int startMs,
    this.endMs = const Value.absent(),
    required int targetHours,
    required String protocolId,
    this.feel = const Value.absent(),
    this.note = const Value.absent(),
  }) : startMs = Value(startMs),
       targetHours = Value(targetHours),
       protocolId = Value(protocolId);
  static Insertable<FastRow> custom({
    Expression<int>? id,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<int>? targetHours,
    Expression<String>? protocolId,
    Expression<String>? feel,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (targetHours != null) 'target_hours': targetHours,
      if (protocolId != null) 'protocol_id': protocolId,
      if (feel != null) 'feel': feel,
      if (note != null) 'note': note,
    });
  }

  FastRowsCompanion copyWith({
    Value<int>? id,
    Value<int>? startMs,
    Value<int?>? endMs,
    Value<int>? targetHours,
    Value<String>? protocolId,
    Value<String?>? feel,
    Value<String>? note,
  }) {
    return FastRowsCompanion(
      id: id ?? this.id,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      targetHours: targetHours ?? this.targetHours,
      protocolId: protocolId ?? this.protocolId,
      feel: feel ?? this.feel,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (targetHours.present) {
      map['target_hours'] = Variable<int>(targetHours.value);
    }
    if (protocolId.present) {
      map['protocol_id'] = Variable<String>(protocolId.value);
    }
    if (feel.present) {
      map['feel'] = Variable<String>(feel.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FastRowsCompanion(')
          ..write('id: $id, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('targetHours: $targetHours, ')
          ..write('protocolId: $protocolId, ')
          ..write('feel: $feel, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $WaterRowsTable extends WaterRows
    with TableInfo<$WaterRowsTable, WaterRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WaterRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<int> timestamp = GeneratedColumn<int>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mlMeta = const VerificationMeta('ml');
  @override
  late final GeneratedColumn<int> ml = GeneratedColumn<int>(
    'ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, timestamp, ml];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'water';
  @override
  VerificationContext validateIntegrity(
    Insertable<WaterRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('ml')) {
      context.handle(_mlMeta, ml.isAcceptableOrUnknown(data['ml']!, _mlMeta));
    } else if (isInserting) {
      context.missing(_mlMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WaterRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WaterRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timestamp'],
      )!,
      ml: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ml'],
      )!,
    );
  }

  @override
  $WaterRowsTable createAlias(String alias) {
    return $WaterRowsTable(attachedDatabase, alias);
  }
}

class WaterRow extends DataClass implements Insertable<WaterRow> {
  final int id;
  final int timestamp;
  final int ml;
  const WaterRow({required this.id, required this.timestamp, required this.ml});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['timestamp'] = Variable<int>(timestamp);
    map['ml'] = Variable<int>(ml);
    return map;
  }

  WaterRowsCompanion toCompanion(bool nullToAbsent) {
    return WaterRowsCompanion(
      id: Value(id),
      timestamp: Value(timestamp),
      ml: Value(ml),
    );
  }

  factory WaterRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WaterRow(
      id: serializer.fromJson<int>(json['id']),
      timestamp: serializer.fromJson<int>(json['timestamp']),
      ml: serializer.fromJson<int>(json['ml']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'timestamp': serializer.toJson<int>(timestamp),
      'ml': serializer.toJson<int>(ml),
    };
  }

  WaterRow copyWith({int? id, int? timestamp, int? ml}) => WaterRow(
    id: id ?? this.id,
    timestamp: timestamp ?? this.timestamp,
    ml: ml ?? this.ml,
  );
  WaterRow copyWithCompanion(WaterRowsCompanion data) {
    return WaterRow(
      id: data.id.present ? data.id.value : this.id,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      ml: data.ml.present ? data.ml.value : this.ml,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WaterRow(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('ml: $ml')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, timestamp, ml);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WaterRow &&
          other.id == this.id &&
          other.timestamp == this.timestamp &&
          other.ml == this.ml);
}

class WaterRowsCompanion extends UpdateCompanion<WaterRow> {
  final Value<int> id;
  final Value<int> timestamp;
  final Value<int> ml;
  const WaterRowsCompanion({
    this.id = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.ml = const Value.absent(),
  });
  WaterRowsCompanion.insert({
    this.id = const Value.absent(),
    required int timestamp,
    required int ml,
  }) : timestamp = Value(timestamp),
       ml = Value(ml);
  static Insertable<WaterRow> custom({
    Expression<int>? id,
    Expression<int>? timestamp,
    Expression<int>? ml,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (timestamp != null) 'timestamp': timestamp,
      if (ml != null) 'ml': ml,
    });
  }

  WaterRowsCompanion copyWith({
    Value<int>? id,
    Value<int>? timestamp,
    Value<int>? ml,
  }) {
    return WaterRowsCompanion(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      ml: ml ?? this.ml,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<int>(timestamp.value);
    }
    if (ml.present) {
      map['ml'] = Variable<int>(ml.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WaterRowsCompanion(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('ml: $ml')
          ..write(')'))
        .toString();
  }
}

class $WeightRowsTable extends WeightRows
    with TableInfo<$WeightRowsTable, WeightRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeightRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<int> timestamp = GeneratedColumn<int>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kgMeta = const VerificationMeta('kg');
  @override
  late final GeneratedColumn<double> kg = GeneratedColumn<double>(
    'kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, timestamp, kg, source];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'weight_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<WeightRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('kg')) {
      context.handle(_kgMeta, kg.isAcceptableOrUnknown(data['kg']!, _kgMeta));
    } else if (isInserting) {
      context.missing(_kgMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WeightRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeightRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timestamp'],
      )!,
      kg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}kg'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
    );
  }

  @override
  $WeightRowsTable createAlias(String alias) {
    return $WeightRowsTable(attachedDatabase, alias);
  }
}

class WeightRow extends DataClass implements Insertable<WeightRow> {
  final int id;
  final int timestamp;
  final double kg;
  final String source;
  const WeightRow({
    required this.id,
    required this.timestamp,
    required this.kg,
    required this.source,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['timestamp'] = Variable<int>(timestamp);
    map['kg'] = Variable<double>(kg);
    map['source'] = Variable<String>(source);
    return map;
  }

  WeightRowsCompanion toCompanion(bool nullToAbsent) {
    return WeightRowsCompanion(
      id: Value(id),
      timestamp: Value(timestamp),
      kg: Value(kg),
      source: Value(source),
    );
  }

  factory WeightRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WeightRow(
      id: serializer.fromJson<int>(json['id']),
      timestamp: serializer.fromJson<int>(json['timestamp']),
      kg: serializer.fromJson<double>(json['kg']),
      source: serializer.fromJson<String>(json['source']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'timestamp': serializer.toJson<int>(timestamp),
      'kg': serializer.toJson<double>(kg),
      'source': serializer.toJson<String>(source),
    };
  }

  WeightRow copyWith({int? id, int? timestamp, double? kg, String? source}) =>
      WeightRow(
        id: id ?? this.id,
        timestamp: timestamp ?? this.timestamp,
        kg: kg ?? this.kg,
        source: source ?? this.source,
      );
  WeightRow copyWithCompanion(WeightRowsCompanion data) {
    return WeightRow(
      id: data.id.present ? data.id.value : this.id,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      kg: data.kg.present ? data.kg.value : this.kg,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WeightRow(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('kg: $kg, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, timestamp, kg, source);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WeightRow &&
          other.id == this.id &&
          other.timestamp == this.timestamp &&
          other.kg == this.kg &&
          other.source == this.source);
}

class WeightRowsCompanion extends UpdateCompanion<WeightRow> {
  final Value<int> id;
  final Value<int> timestamp;
  final Value<double> kg;
  final Value<String> source;
  const WeightRowsCompanion({
    this.id = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.kg = const Value.absent(),
    this.source = const Value.absent(),
  });
  WeightRowsCompanion.insert({
    this.id = const Value.absent(),
    required int timestamp,
    required double kg,
    this.source = const Value.absent(),
  }) : timestamp = Value(timestamp),
       kg = Value(kg);
  static Insertable<WeightRow> custom({
    Expression<int>? id,
    Expression<int>? timestamp,
    Expression<double>? kg,
    Expression<String>? source,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (timestamp != null) 'timestamp': timestamp,
      if (kg != null) 'kg': kg,
      if (source != null) 'source': source,
    });
  }

  WeightRowsCompanion copyWith({
    Value<int>? id,
    Value<int>? timestamp,
    Value<double>? kg,
    Value<String>? source,
  }) {
    return WeightRowsCompanion(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      kg: kg ?? this.kg,
      source: source ?? this.source,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<int>(timestamp.value);
    }
    if (kg.present) {
      map['kg'] = Variable<double>(kg.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeightRowsCompanion(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('kg: $kg, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }
}

class $CustomFoodRowsTable extends CustomFoodRows
    with TableInfo<$CustomFoodRowsTable, CustomFoodRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomFoodRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gramsMeta = const VerificationMeta('grams');
  @override
  late final GeneratedColumn<int> grams = GeneratedColumn<int>(
    'grams',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kcalMeta = const VerificationMeta('kcal');
  @override
  late final GeneratedColumn<int> kcal = GeneratedColumn<int>(
    'kcal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _proteinGMeta = const VerificationMeta(
    'proteinG',
  );
  @override
  late final GeneratedColumn<double> proteinG = GeneratedColumn<double>(
    'protein_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _carbsGMeta = const VerificationMeta('carbsG');
  @override
  late final GeneratedColumn<double> carbsG = GeneratedColumn<double>(
    'carbs_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fatGMeta = const VerificationMeta('fatG');
  @override
  late final GeneratedColumn<double> fatG = GeneratedColumn<double>(
    'fat_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fiberGMeta = const VerificationMeta('fiberG');
  @override
  late final GeneratedColumn<double> fiberG = GeneratedColumn<double>(
    'fiber_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sugarGMeta = const VerificationMeta('sugarG');
  @override
  late final GeneratedColumn<double> sugarG = GeneratedColumn<double>(
    'sugar_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sodiumMgMeta = const VerificationMeta(
    'sodiumMg',
  );
  @override
  late final GeneratedColumn<double> sodiumMg = GeneratedColumn<double>(
    'sodium_mg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    grams,
    kcal,
    proteinG,
    carbsG,
    fatG,
    fiberG,
    sugarG,
    sodiumMg,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_food_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomFoodRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('grams')) {
      context.handle(
        _gramsMeta,
        grams.isAcceptableOrUnknown(data['grams']!, _gramsMeta),
      );
    } else if (isInserting) {
      context.missing(_gramsMeta);
    }
    if (data.containsKey('kcal')) {
      context.handle(
        _kcalMeta,
        kcal.isAcceptableOrUnknown(data['kcal']!, _kcalMeta),
      );
    } else if (isInserting) {
      context.missing(_kcalMeta);
    }
    if (data.containsKey('protein_g')) {
      context.handle(
        _proteinGMeta,
        proteinG.isAcceptableOrUnknown(data['protein_g']!, _proteinGMeta),
      );
    } else if (isInserting) {
      context.missing(_proteinGMeta);
    }
    if (data.containsKey('carbs_g')) {
      context.handle(
        _carbsGMeta,
        carbsG.isAcceptableOrUnknown(data['carbs_g']!, _carbsGMeta),
      );
    } else if (isInserting) {
      context.missing(_carbsGMeta);
    }
    if (data.containsKey('fat_g')) {
      context.handle(
        _fatGMeta,
        fatG.isAcceptableOrUnknown(data['fat_g']!, _fatGMeta),
      );
    } else if (isInserting) {
      context.missing(_fatGMeta);
    }
    if (data.containsKey('fiber_g')) {
      context.handle(
        _fiberGMeta,
        fiberG.isAcceptableOrUnknown(data['fiber_g']!, _fiberGMeta),
      );
    }
    if (data.containsKey('sugar_g')) {
      context.handle(
        _sugarGMeta,
        sugarG.isAcceptableOrUnknown(data['sugar_g']!, _sugarGMeta),
      );
    }
    if (data.containsKey('sodium_mg')) {
      context.handle(
        _sodiumMgMeta,
        sodiumMg.isAcceptableOrUnknown(data['sodium_mg']!, _sodiumMgMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomFoodRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomFoodRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      grams: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grams'],
      )!,
      kcal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kcal'],
      )!,
      proteinG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}protein_g'],
      )!,
      carbsG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}carbs_g'],
      )!,
      fatG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fat_g'],
      )!,
      fiberG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fiber_g'],
      )!,
      sugarG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sugar_g'],
      )!,
      sodiumMg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sodium_mg'],
      )!,
    );
  }

  @override
  $CustomFoodRowsTable createAlias(String alias) {
    return $CustomFoodRowsTable(attachedDatabase, alias);
  }
}

class CustomFoodRow extends DataClass implements Insertable<CustomFoodRow> {
  final int id;
  final String name;
  final int grams;
  final int kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final double sugarG;
  final double sodiumMg;
  const CustomFoodRow({
    required this.id,
    required this.name,
    required this.grams,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.fiberG = 0,
    this.sugarG = 0,
    this.sodiumMg = 0,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['grams'] = Variable<int>(grams);
    map['kcal'] = Variable<int>(kcal);
    map['protein_g'] = Variable<double>(proteinG);
    map['carbs_g'] = Variable<double>(carbsG);
    map['fat_g'] = Variable<double>(fatG);
    map['fiber_g'] = Variable<double>(fiberG);
    map['sugar_g'] = Variable<double>(sugarG);
    map['sodium_mg'] = Variable<double>(sodiumMg);
    return map;
  }

  CustomFoodRowsCompanion toCompanion(bool nullToAbsent) {
    return CustomFoodRowsCompanion(
      id: Value(id),
      name: Value(name),
      grams: Value(grams),
      kcal: Value(kcal),
      proteinG: Value(proteinG),
      carbsG: Value(carbsG),
      fatG: Value(fatG),
      fiberG: Value(fiberG),
      sugarG: Value(sugarG),
      sodiumMg: Value(sodiumMg),
    );
  }

  factory CustomFoodRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomFoodRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      grams: serializer.fromJson<int>(json['grams']),
      kcal: serializer.fromJson<int>(json['kcal']),
      proteinG: serializer.fromJson<double>(json['proteinG']),
      carbsG: serializer.fromJson<double>(json['carbsG']),
      fatG: serializer.fromJson<double>(json['fatG']),
      fiberG: serializer.fromJson<double?>(json['fiberG']) ?? 0,
      sugarG: serializer.fromJson<double?>(json['sugarG']) ?? 0,
      sodiumMg: serializer.fromJson<double?>(json['sodiumMg']) ?? 0,
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'grams': serializer.toJson<int>(grams),
      'kcal': serializer.toJson<int>(kcal),
      'proteinG': serializer.toJson<double>(proteinG),
      'carbsG': serializer.toJson<double>(carbsG),
      'fatG': serializer.toJson<double>(fatG),
      'fiberG': serializer.toJson<double>(fiberG),
      'sugarG': serializer.toJson<double>(sugarG),
      'sodiumMg': serializer.toJson<double>(sodiumMg),
    };
  }

  CustomFoodRow copyWith({
    int? id,
    String? name,
    int? grams,
    int? kcal,
    double? proteinG,
    double? carbsG,
    double? fatG,
    double? fiberG,
    double? sugarG,
    double? sodiumMg,
  }) => CustomFoodRow(
    id: id ?? this.id,
    name: name ?? this.name,
    grams: grams ?? this.grams,
    kcal: kcal ?? this.kcal,
    proteinG: proteinG ?? this.proteinG,
    carbsG: carbsG ?? this.carbsG,
    fatG: fatG ?? this.fatG,
    fiberG: fiberG ?? this.fiberG,
    sugarG: sugarG ?? this.sugarG,
    sodiumMg: sodiumMg ?? this.sodiumMg,
  );
  CustomFoodRow copyWithCompanion(CustomFoodRowsCompanion data) {
    return CustomFoodRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      grams: data.grams.present ? data.grams.value : this.grams,
      kcal: data.kcal.present ? data.kcal.value : this.kcal,
      proteinG: data.proteinG.present ? data.proteinG.value : this.proteinG,
      carbsG: data.carbsG.present ? data.carbsG.value : this.carbsG,
      fatG: data.fatG.present ? data.fatG.value : this.fatG,
      fiberG: data.fiberG.present ? data.fiberG.value : this.fiberG,
      sugarG: data.sugarG.present ? data.sugarG.value : this.sugarG,
      sodiumMg: data.sodiumMg.present ? data.sodiumMg.value : this.sodiumMg,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomFoodRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('grams: $grams, ')
          ..write('kcal: $kcal, ')
          ..write('proteinG: $proteinG, ')
          ..write('carbsG: $carbsG, ')
          ..write('fatG: $fatG, ')
          ..write('fiberG: $fiberG, ')
          ..write('sugarG: $sugarG, ')
          ..write('sodiumMg: $sodiumMg')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    grams,
    kcal,
    proteinG,
    carbsG,
    fatG,
    fiberG,
    sugarG,
    sodiumMg,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomFoodRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.grams == this.grams &&
          other.kcal == this.kcal &&
          other.proteinG == this.proteinG &&
          other.carbsG == this.carbsG &&
          other.fatG == this.fatG &&
          other.fiberG == this.fiberG &&
          other.sugarG == this.sugarG &&
          other.sodiumMg == this.sodiumMg);
}

class CustomFoodRowsCompanion extends UpdateCompanion<CustomFoodRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> grams;
  final Value<int> kcal;
  final Value<double> proteinG;
  final Value<double> carbsG;
  final Value<double> fatG;
  final Value<double> fiberG;
  final Value<double> sugarG;
  final Value<double> sodiumMg;
  const CustomFoodRowsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.grams = const Value.absent(),
    this.kcal = const Value.absent(),
    this.proteinG = const Value.absent(),
    this.carbsG = const Value.absent(),
    this.fatG = const Value.absent(),
    this.fiberG = const Value.absent(),
    this.sugarG = const Value.absent(),
    this.sodiumMg = const Value.absent(),
  });
  CustomFoodRowsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int grams,
    required int kcal,
    required double proteinG,
    required double carbsG,
    required double fatG,
    this.fiberG = const Value.absent(),
    this.sugarG = const Value.absent(),
    this.sodiumMg = const Value.absent(),
  }) : name = Value(name),
       grams = Value(grams),
       kcal = Value(kcal),
       proteinG = Value(proteinG),
       carbsG = Value(carbsG),
       fatG = Value(fatG);
  static Insertable<CustomFoodRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? grams,
    Expression<int>? kcal,
    Expression<double>? proteinG,
    Expression<double>? carbsG,
    Expression<double>? fatG,
    Expression<double>? fiberG,
    Expression<double>? sugarG,
    Expression<double>? sodiumMg,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (grams != null) 'grams': grams,
      if (kcal != null) 'kcal': kcal,
      if (proteinG != null) 'protein_g': proteinG,
      if (carbsG != null) 'carbs_g': carbsG,
      if (fatG != null) 'fat_g': fatG,
      if (fiberG != null) 'fiber_g': fiberG,
      if (sugarG != null) 'sugar_g': sugarG,
      if (sodiumMg != null) 'sodium_mg': sodiumMg,
    });
  }

  CustomFoodRowsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? grams,
    Value<int>? kcal,
    Value<double>? proteinG,
    Value<double>? carbsG,
    Value<double>? fatG,
    Value<double>? fiberG,
    Value<double>? sugarG,
    Value<double>? sodiumMg,
  }) {
    return CustomFoodRowsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      grams: grams ?? this.grams,
      kcal: kcal ?? this.kcal,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
      fiberG: fiberG ?? this.fiberG,
      sugarG: sugarG ?? this.sugarG,
      sodiumMg: sodiumMg ?? this.sodiumMg,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (grams.present) {
      map['grams'] = Variable<int>(grams.value);
    }
    if (kcal.present) {
      map['kcal'] = Variable<int>(kcal.value);
    }
    if (proteinG.present) {
      map['protein_g'] = Variable<double>(proteinG.value);
    }
    if (carbsG.present) {
      map['carbs_g'] = Variable<double>(carbsG.value);
    }
    if (fatG.present) {
      map['fat_g'] = Variable<double>(fatG.value);
    }
    if (fiberG.present) {
      map['fiber_g'] = Variable<double>(fiberG.value);
    }
    if (sugarG.present) {
      map['sugar_g'] = Variable<double>(sugarG.value);
    }
    if (sodiumMg.present) {
      map['sodium_mg'] = Variable<double>(sodiumMg.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomFoodRowsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('grams: $grams, ')
          ..write('kcal: $kcal, ')
          ..write('proteinG: $proteinG, ')
          ..write('carbsG: $carbsG, ')
          ..write('fatG: $fatG, ')
          ..write('fiberG: $fiberG, ')
          ..write('sugarG: $sugarG, ')
          ..write('sodiumMg: $sodiumMg')
          ..write(')'))
        .toString();
  }
}

class $CheckInsTable extends CheckIns
    with TableInfo<$CheckInsTable, CheckInRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckInsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<int> timestamp = GeneratedColumn<int>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<int> level = GeneratedColumn<int>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, timestamp, kind, level];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'check_ins';
  @override
  VerificationContext validateIntegrity(
    Insertable<CheckInRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CheckInRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CheckInRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timestamp'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}level'],
      )!,
    );
  }

  @override
  $CheckInsTable createAlias(String alias) {
    return $CheckInsTable(attachedDatabase, alias);
  }
}

class CheckInRow extends DataClass implements Insertable<CheckInRow> {
  final int id;
  final int timestamp;
  final String kind;
  final int level;
  const CheckInRow({
    required this.id,
    required this.timestamp,
    required this.kind,
    required this.level,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['timestamp'] = Variable<int>(timestamp);
    map['kind'] = Variable<String>(kind);
    map['level'] = Variable<int>(level);
    return map;
  }

  CheckInsCompanion toCompanion(bool nullToAbsent) {
    return CheckInsCompanion(
      id: Value(id),
      timestamp: Value(timestamp),
      kind: Value(kind),
      level: Value(level),
    );
  }

  factory CheckInRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CheckInRow(
      id: serializer.fromJson<int>(json['id']),
      timestamp: serializer.fromJson<int>(json['timestamp']),
      kind: serializer.fromJson<String>(json['kind']),
      level: serializer.fromJson<int>(json['level']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'timestamp': serializer.toJson<int>(timestamp),
      'kind': serializer.toJson<String>(kind),
      'level': serializer.toJson<int>(level),
    };
  }

  CheckInRow copyWith({int? id, int? timestamp, String? kind, int? level}) =>
      CheckInRow(
        id: id ?? this.id,
        timestamp: timestamp ?? this.timestamp,
        kind: kind ?? this.kind,
        level: level ?? this.level,
      );
  CheckInRow copyWithCompanion(CheckInsCompanion data) {
    return CheckInRow(
      id: data.id.present ? data.id.value : this.id,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      kind: data.kind.present ? data.kind.value : this.kind,
      level: data.level.present ? data.level.value : this.level,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CheckInRow(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('kind: $kind, ')
          ..write('level: $level')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, timestamp, kind, level);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CheckInRow &&
          other.id == this.id &&
          other.timestamp == this.timestamp &&
          other.kind == this.kind &&
          other.level == this.level);
}

class CheckInsCompanion extends UpdateCompanion<CheckInRow> {
  final Value<int> id;
  final Value<int> timestamp;
  final Value<String> kind;
  final Value<int> level;
  const CheckInsCompanion({
    this.id = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.kind = const Value.absent(),
    this.level = const Value.absent(),
  });
  CheckInsCompanion.insert({
    this.id = const Value.absent(),
    required int timestamp,
    required String kind,
    required int level,
  }) : timestamp = Value(timestamp),
       kind = Value(kind),
       level = Value(level);
  static Insertable<CheckInRow> custom({
    Expression<int>? id,
    Expression<int>? timestamp,
    Expression<String>? kind,
    Expression<int>? level,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (timestamp != null) 'timestamp': timestamp,
      if (kind != null) 'kind': kind,
      if (level != null) 'level': level,
    });
  }

  CheckInsCompanion copyWith({
    Value<int>? id,
    Value<int>? timestamp,
    Value<String>? kind,
    Value<int>? level,
  }) {
    return CheckInsCompanion(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      kind: kind ?? this.kind,
      level: level ?? this.level,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<int>(timestamp.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (level.present) {
      map['level'] = Variable<int>(level.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CheckInsCompanion(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('kind: $kind, ')
          ..write('level: $level')
          ..write(')'))
        .toString();
  }
}

class $StageDiscoveriesTable extends StageDiscoveries
    with TableInfo<$StageDiscoveriesTable, StageDiscovery> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StageDiscoveriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _stageMeta = const VerificationMeta('stage');
  @override
  late final GeneratedColumn<String> stage = GeneratedColumn<String>(
    'stage',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unlockedAtMeta = const VerificationMeta(
    'unlockedAt',
  );
  @override
  late final GeneratedColumn<int> unlockedAt = GeneratedColumn<int>(
    'unlocked_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [stage, unlockedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stage_discoveries';
  @override
  VerificationContext validateIntegrity(
    Insertable<StageDiscovery> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('stage')) {
      context.handle(
        _stageMeta,
        stage.isAcceptableOrUnknown(data['stage']!, _stageMeta),
      );
    } else if (isInserting) {
      context.missing(_stageMeta);
    }
    if (data.containsKey('unlocked_at')) {
      context.handle(
        _unlockedAtMeta,
        unlockedAt.isAcceptableOrUnknown(data['unlocked_at']!, _unlockedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_unlockedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {stage};
  @override
  StageDiscovery map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StageDiscovery(
      stage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stage'],
      )!,
      unlockedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unlocked_at'],
      )!,
    );
  }

  @override
  $StageDiscoveriesTable createAlias(String alias) {
    return $StageDiscoveriesTable(attachedDatabase, alias);
  }
}

class StageDiscovery extends DataClass implements Insertable<StageDiscovery> {
  final String stage;
  final int unlockedAt;
  const StageDiscovery({required this.stage, required this.unlockedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['stage'] = Variable<String>(stage);
    map['unlocked_at'] = Variable<int>(unlockedAt);
    return map;
  }

  StageDiscoveriesCompanion toCompanion(bool nullToAbsent) {
    return StageDiscoveriesCompanion(
      stage: Value(stage),
      unlockedAt: Value(unlockedAt),
    );
  }

  factory StageDiscovery.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StageDiscovery(
      stage: serializer.fromJson<String>(json['stage']),
      unlockedAt: serializer.fromJson<int>(json['unlockedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'stage': serializer.toJson<String>(stage),
      'unlockedAt': serializer.toJson<int>(unlockedAt),
    };
  }

  StageDiscovery copyWith({String? stage, int? unlockedAt}) => StageDiscovery(
    stage: stage ?? this.stage,
    unlockedAt: unlockedAt ?? this.unlockedAt,
  );
  StageDiscovery copyWithCompanion(StageDiscoveriesCompanion data) {
    return StageDiscovery(
      stage: data.stage.present ? data.stage.value : this.stage,
      unlockedAt: data.unlockedAt.present
          ? data.unlockedAt.value
          : this.unlockedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StageDiscovery(')
          ..write('stage: $stage, ')
          ..write('unlockedAt: $unlockedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(stage, unlockedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StageDiscovery &&
          other.stage == this.stage &&
          other.unlockedAt == this.unlockedAt);
}

class StageDiscoveriesCompanion extends UpdateCompanion<StageDiscovery> {
  final Value<String> stage;
  final Value<int> unlockedAt;
  final Value<int> rowid;
  const StageDiscoveriesCompanion({
    this.stage = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StageDiscoveriesCompanion.insert({
    required String stage,
    required int unlockedAt,
    this.rowid = const Value.absent(),
  }) : stage = Value(stage),
       unlockedAt = Value(unlockedAt);
  static Insertable<StageDiscovery> custom({
    Expression<String>? stage,
    Expression<int>? unlockedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (stage != null) 'stage': stage,
      if (unlockedAt != null) 'unlocked_at': unlockedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StageDiscoveriesCompanion copyWith({
    Value<String>? stage,
    Value<int>? unlockedAt,
    Value<int>? rowid,
  }) {
    return StageDiscoveriesCompanion(
      stage: stage ?? this.stage,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (stage.present) {
      map['stage'] = Variable<String>(stage.value);
    }
    if (unlockedAt.present) {
      map['unlocked_at'] = Variable<int>(unlockedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StageDiscoveriesCompanion(')
          ..write('stage: $stage, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MilestonesTable extends Milestones
    with TableInfo<$MilestonesTable, Milestone> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MilestonesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unlockedAtMeta = const VerificationMeta(
    'unlockedAt',
  );
  @override
  late final GeneratedColumn<int> unlockedAt = GeneratedColumn<int>(
    'unlocked_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, unlockedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'milestones';
  @override
  VerificationContext validateIntegrity(
    Insertable<Milestone> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('unlocked_at')) {
      context.handle(
        _unlockedAtMeta,
        unlockedAt.isAcceptableOrUnknown(data['unlocked_at']!, _unlockedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_unlockedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Milestone map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Milestone(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      unlockedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unlocked_at'],
      )!,
    );
  }

  @override
  $MilestonesTable createAlias(String alias) {
    return $MilestonesTable(attachedDatabase, alias);
  }
}

class Milestone extends DataClass implements Insertable<Milestone> {
  final String id;
  final int unlockedAt;
  const Milestone({required this.id, required this.unlockedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['unlocked_at'] = Variable<int>(unlockedAt);
    return map;
  }

  MilestonesCompanion toCompanion(bool nullToAbsent) {
    return MilestonesCompanion(id: Value(id), unlockedAt: Value(unlockedAt));
  }

  factory Milestone.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Milestone(
      id: serializer.fromJson<String>(json['id']),
      unlockedAt: serializer.fromJson<int>(json['unlockedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'unlockedAt': serializer.toJson<int>(unlockedAt),
    };
  }

  Milestone copyWith({String? id, int? unlockedAt}) =>
      Milestone(id: id ?? this.id, unlockedAt: unlockedAt ?? this.unlockedAt);
  Milestone copyWithCompanion(MilestonesCompanion data) {
    return Milestone(
      id: data.id.present ? data.id.value : this.id,
      unlockedAt: data.unlockedAt.present
          ? data.unlockedAt.value
          : this.unlockedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Milestone(')
          ..write('id: $id, ')
          ..write('unlockedAt: $unlockedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, unlockedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Milestone &&
          other.id == this.id &&
          other.unlockedAt == this.unlockedAt);
}

class MilestonesCompanion extends UpdateCompanion<Milestone> {
  final Value<String> id;
  final Value<int> unlockedAt;
  final Value<int> rowid;
  const MilestonesCompanion({
    this.id = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MilestonesCompanion.insert({
    required String id,
    required int unlockedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       unlockedAt = Value(unlockedAt);
  static Insertable<Milestone> custom({
    Expression<String>? id,
    Expression<int>? unlockedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (unlockedAt != null) 'unlocked_at': unlockedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MilestonesCompanion copyWith({
    Value<String>? id,
    Value<int>? unlockedAt,
    Value<int>? rowid,
  }) {
    return MilestonesCompanion(
      id: id ?? this.id,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (unlockedAt.present) {
      map['unlocked_at'] = Variable<int>(unlockedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MilestonesCompanion(')
          ..write('id: $id, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CosmeticsTable extends Cosmetics
    with TableInfo<$CosmeticsTable, Cosmetic> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CosmeticsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unlockedAtMeta = const VerificationMeta(
    'unlockedAt',
  );
  @override
  late final GeneratedColumn<int> unlockedAt = GeneratedColumn<int>(
    'unlocked_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, unlockedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cosmetics';
  @override
  VerificationContext validateIntegrity(
    Insertable<Cosmetic> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('unlocked_at')) {
      context.handle(
        _unlockedAtMeta,
        unlockedAt.isAcceptableOrUnknown(data['unlocked_at']!, _unlockedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_unlockedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Cosmetic map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Cosmetic(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      unlockedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unlocked_at'],
      )!,
    );
  }

  @override
  $CosmeticsTable createAlias(String alias) {
    return $CosmeticsTable(attachedDatabase, alias);
  }
}

class Cosmetic extends DataClass implements Insertable<Cosmetic> {
  final String id;
  final int unlockedAt;
  const Cosmetic({required this.id, required this.unlockedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['unlocked_at'] = Variable<int>(unlockedAt);
    return map;
  }

  CosmeticsCompanion toCompanion(bool nullToAbsent) {
    return CosmeticsCompanion(id: Value(id), unlockedAt: Value(unlockedAt));
  }

  factory Cosmetic.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Cosmetic(
      id: serializer.fromJson<String>(json['id']),
      unlockedAt: serializer.fromJson<int>(json['unlockedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'unlockedAt': serializer.toJson<int>(unlockedAt),
    };
  }

  Cosmetic copyWith({String? id, int? unlockedAt}) =>
      Cosmetic(id: id ?? this.id, unlockedAt: unlockedAt ?? this.unlockedAt);
  Cosmetic copyWithCompanion(CosmeticsCompanion data) {
    return Cosmetic(
      id: data.id.present ? data.id.value : this.id,
      unlockedAt: data.unlockedAt.present
          ? data.unlockedAt.value
          : this.unlockedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Cosmetic(')
          ..write('id: $id, ')
          ..write('unlockedAt: $unlockedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, unlockedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Cosmetic &&
          other.id == this.id &&
          other.unlockedAt == this.unlockedAt);
}

class CosmeticsCompanion extends UpdateCompanion<Cosmetic> {
  final Value<String> id;
  final Value<int> unlockedAt;
  final Value<int> rowid;
  const CosmeticsCompanion({
    this.id = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CosmeticsCompanion.insert({
    required String id,
    required int unlockedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       unlockedAt = Value(unlockedAt);
  static Insertable<Cosmetic> custom({
    Expression<String>? id,
    Expression<int>? unlockedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (unlockedAt != null) 'unlocked_at': unlockedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CosmeticsCompanion copyWith({
    Value<String>? id,
    Value<int>? unlockedAt,
    Value<int>? rowid,
  }) {
    return CosmeticsCompanion(
      id: id ?? this.id,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (unlockedAt.present) {
      map['unlocked_at'] = Variable<int>(unlockedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CosmeticsCompanion(')
          ..write('id: $id, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MeasureRowsTable extends MeasureRows
    with TableInfo<$MeasureRowsTable, MeasureRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MeasureRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<int> timestamp = GeneratedColumn<int>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cmMeta = const VerificationMeta('cm');
  @override
  late final GeneratedColumn<double> cm = GeneratedColumn<double>(
    'cm',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, timestamp, kind, cm];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'measure_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<MeasureRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('cm')) {
      context.handle(_cmMeta, cm.isAcceptableOrUnknown(data['cm']!, _cmMeta));
    } else if (isInserting) {
      context.missing(_cmMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MeasureRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MeasureRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timestamp'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      cm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}cm'],
      )!,
    );
  }

  @override
  $MeasureRowsTable createAlias(String alias) {
    return $MeasureRowsTable(attachedDatabase, alias);
  }
}

class MeasureRow extends DataClass implements Insertable<MeasureRow> {
  final int id;
  final int timestamp;
  final String kind;
  final double cm;
  const MeasureRow({
    required this.id,
    required this.timestamp,
    required this.kind,
    required this.cm,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['timestamp'] = Variable<int>(timestamp);
    map['kind'] = Variable<String>(kind);
    map['cm'] = Variable<double>(cm);
    return map;
  }

  MeasureRowsCompanion toCompanion(bool nullToAbsent) {
    return MeasureRowsCompanion(
      id: Value(id),
      timestamp: Value(timestamp),
      kind: Value(kind),
      cm: Value(cm),
    );
  }

  factory MeasureRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MeasureRow(
      id: serializer.fromJson<int>(json['id']),
      timestamp: serializer.fromJson<int>(json['timestamp']),
      kind: serializer.fromJson<String>(json['kind']),
      cm: serializer.fromJson<double>(json['cm']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'timestamp': serializer.toJson<int>(timestamp),
      'kind': serializer.toJson<String>(kind),
      'cm': serializer.toJson<double>(cm),
    };
  }

  MeasureRow copyWith({int? id, int? timestamp, String? kind, double? cm}) =>
      MeasureRow(
        id: id ?? this.id,
        timestamp: timestamp ?? this.timestamp,
        kind: kind ?? this.kind,
        cm: cm ?? this.cm,
      );
  MeasureRow copyWithCompanion(MeasureRowsCompanion data) {
    return MeasureRow(
      id: data.id.present ? data.id.value : this.id,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      kind: data.kind.present ? data.kind.value : this.kind,
      cm: data.cm.present ? data.cm.value : this.cm,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MeasureRow(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('kind: $kind, ')
          ..write('cm: $cm')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, timestamp, kind, cm);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MeasureRow &&
          other.id == this.id &&
          other.timestamp == this.timestamp &&
          other.kind == this.kind &&
          other.cm == this.cm);
}

class MeasureRowsCompanion extends UpdateCompanion<MeasureRow> {
  final Value<int> id;
  final Value<int> timestamp;
  final Value<String> kind;
  final Value<double> cm;
  const MeasureRowsCompanion({
    this.id = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.kind = const Value.absent(),
    this.cm = const Value.absent(),
  });
  MeasureRowsCompanion.insert({
    this.id = const Value.absent(),
    required int timestamp,
    required String kind,
    required double cm,
  }) : timestamp = Value(timestamp),
       kind = Value(kind),
       cm = Value(cm);
  static Insertable<MeasureRow> custom({
    Expression<int>? id,
    Expression<int>? timestamp,
    Expression<String>? kind,
    Expression<double>? cm,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (timestamp != null) 'timestamp': timestamp,
      if (kind != null) 'kind': kind,
      if (cm != null) 'cm': cm,
    });
  }

  MeasureRowsCompanion copyWith({
    Value<int>? id,
    Value<int>? timestamp,
    Value<String>? kind,
    Value<double>? cm,
  }) {
    return MeasureRowsCompanion(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      kind: kind ?? this.kind,
      cm: cm ?? this.cm,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<int>(timestamp.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (cm.present) {
      map['cm'] = Variable<double>(cm.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MeasureRowsCompanion(')
          ..write('id: $id, ')
          ..write('timestamp: $timestamp, ')
          ..write('kind: $kind, ')
          ..write('cm: $cm')
          ..write(')'))
        .toString();
  }
}

abstract class _$SnapFastDb extends GeneratedDatabase {
  _$SnapFastDb(QueryExecutor e) : super(e);
  $SnapFastDbManager get managers => $SnapFastDbManager(this);
  late final $MealRowsTable mealRows = $MealRowsTable(this);
  late final $FastRowsTable fastRows = $FastRowsTable(this);
  late final $WaterRowsTable waterRows = $WaterRowsTable(this);
  late final $WeightRowsTable weightRows = $WeightRowsTable(this);
  late final $CustomFoodRowsTable customFoodRows = $CustomFoodRowsTable(this);
  late final $CheckInsTable checkIns = $CheckInsTable(this);
  late final $StageDiscoveriesTable stageDiscoveries = $StageDiscoveriesTable(
    this,
  );
  late final $MilestonesTable milestones = $MilestonesTable(this);
  late final $CosmeticsTable cosmetics = $CosmeticsTable(this);
  late final $MeasureRowsTable measureRows = $MeasureRowsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    mealRows,
    fastRows,
    waterRows,
    weightRows,
    customFoodRows,
    checkIns,
    stageDiscoveries,
    milestones,
    cosmetics,
    measureRows,
  ];
}

typedef $$MealRowsTableCreateCompanionBuilder = MealRowsCompanion Function({
  Value<int> id,
  required int timestamp,
  required String name,
  required int calories,
  required double proteinG,
  required double carbsG,
  required double fatG,
  Value<String?> photoPath,
  Value<bool> withinWindow,
  Value<String> source,
  Value<String> itemsJson,
  Value<bool> pinned,
  Value<double> fiberG,
  Value<double> sugarG,
  Value<double> sodiumMg,
});
typedef $$MealRowsTableUpdateCompanionBuilder = MealRowsCompanion Function({
  Value<int> id,
  Value<int> timestamp,
  Value<String> name,
  Value<int> calories,
  Value<double> proteinG,
  Value<double> carbsG,
  Value<double> fatG,
  Value<String?> photoPath,
  Value<bool> withinWindow,
  Value<String> source,
  Value<String> itemsJson,
  Value<bool> pinned,
  Value<double> fiberG,
  Value<double> sugarG,
  Value<double> sodiumMg,
});

class $$MealRowsTableFilterComposer
    extends Composer<_$SnapFastDb, $MealRowsTable> {
  $$MealRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get calories => $composableBuilder(
    column: $table.calories,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get withinWindow => $composableBuilder(
    column: $table.withinWindow,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fiberG => $composableBuilder(
    column: $table.fiberG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sugarG => $composableBuilder(
    column: $table.sugarG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sodiumMg => $composableBuilder(
    column: $table.sodiumMg,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MealRowsTableOrderingComposer
    extends Composer<_$SnapFastDb, $MealRowsTable> {
  $$MealRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get calories => $composableBuilder(
    column: $table.calories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get withinWindow => $composableBuilder(
    column: $table.withinWindow,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fiberG => $composableBuilder(
    column: $table.fiberG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sugarG => $composableBuilder(
    column: $table.sugarG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sodiumMg => $composableBuilder(
    column: $table.sodiumMg,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MealRowsTableAnnotationComposer
    extends Composer<_$SnapFastDb, $MealRowsTable> {
  $$MealRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get calories =>
      $composableBuilder(column: $table.calories, builder: (column) => column);

  GeneratedColumn<double> get proteinG =>
      $composableBuilder(column: $table.proteinG, builder: (column) => column);

  GeneratedColumn<double> get carbsG =>
      $composableBuilder(column: $table.carbsG, builder: (column) => column);

  GeneratedColumn<double> get fatG =>
      $composableBuilder(column: $table.fatG, builder: (column) => column);

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<bool> get withinWindow => $composableBuilder(
    column: $table.withinWindow,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get itemsJson =>
      $composableBuilder(column: $table.itemsJson, builder: (column) => column);

  GeneratedColumn<bool> get pinned =>
      $composableBuilder(column: $table.pinned, builder: (column) => column);

  GeneratedColumn<double> get fiberG =>
      $composableBuilder(column: $table.fiberG, builder: (column) => column);

  GeneratedColumn<double> get sugarG =>
      $composableBuilder(column: $table.sugarG, builder: (column) => column);

  GeneratedColumn<double> get sodiumMg =>
      $composableBuilder(column: $table.sodiumMg, builder: (column) => column);
}

class $$MealRowsTableTableManager
    extends
        RootTableManager<
          _$SnapFastDb,
          $MealRowsTable,
          MealRow,
          $$MealRowsTableFilterComposer,
          $$MealRowsTableOrderingComposer,
          $$MealRowsTableAnnotationComposer,
          $$MealRowsTableCreateCompanionBuilder,
          $$MealRowsTableUpdateCompanionBuilder,
          (MealRow, BaseReferences<_$SnapFastDb, $MealRowsTable, MealRow>),
          MealRow,
          PrefetchHooks Function()
        > {
  $$MealRowsTableTableManager(_$SnapFastDb db, $MealRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MealRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MealRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MealRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> timestamp = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> calories = const Value.absent(),
                Value<double> proteinG = const Value.absent(),
                Value<double> carbsG = const Value.absent(),
                Value<double> fatG = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<bool> withinWindow = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> itemsJson = const Value.absent(),
                Value<bool> pinned = const Value.absent(),
                Value<double> fiberG = const Value.absent(),
                Value<double> sugarG = const Value.absent(),
                Value<double> sodiumMg = const Value.absent(),
              }) => MealRowsCompanion(
                id: id,
                timestamp: timestamp,
                name: name,
                calories: calories,
                proteinG: proteinG,
                carbsG: carbsG,
                fatG: fatG,
                photoPath: photoPath,
                withinWindow: withinWindow,
                source: source,
                itemsJson: itemsJson,
                pinned: pinned,
                fiberG: fiberG,
                sugarG: sugarG,
                sodiumMg: sodiumMg,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int timestamp,
                required String name,
                required int calories,
                required double proteinG,
                required double carbsG,
                required double fatG,
                Value<String?> photoPath = const Value.absent(),
                Value<bool> withinWindow = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> itemsJson = const Value.absent(),
                Value<bool> pinned = const Value.absent(),
                Value<double> fiberG = const Value.absent(),
                Value<double> sugarG = const Value.absent(),
                Value<double> sodiumMg = const Value.absent(),
              }) => MealRowsCompanion.insert(
                id: id,
                timestamp: timestamp,
                name: name,
                calories: calories,
                proteinG: proteinG,
                carbsG: carbsG,
                fatG: fatG,
                photoPath: photoPath,
                withinWindow: withinWindow,
                source: source,
                itemsJson: itemsJson,
                pinned: pinned,
                fiberG: fiberG,
                sugarG: sugarG,
                sodiumMg: sodiumMg,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MealRowsTable, MealRow>(table),
                  BaseReferences<_$SnapFastDb, $MealRowsTable, MealRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MealRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$SnapFastDb,
      $MealRowsTable,
      MealRow,
      $$MealRowsTableFilterComposer,
      $$MealRowsTableOrderingComposer,
      $$MealRowsTableAnnotationComposer,
      $$MealRowsTableCreateCompanionBuilder,
      $$MealRowsTableUpdateCompanionBuilder,
      (MealRow, BaseReferences<_$SnapFastDb, $MealRowsTable, MealRow>),
      MealRow,
      PrefetchHooks Function()
    >;
typedef $$FastRowsTableCreateCompanionBuilder = FastRowsCompanion Function({
  Value<int> id,
  required int startMs,
  Value<int?> endMs,
  required int targetHours,
  required String protocolId,
  Value<String?> feel,
  Value<String> note,
});
typedef $$FastRowsTableUpdateCompanionBuilder = FastRowsCompanion Function({
  Value<int> id,
  Value<int> startMs,
  Value<int?> endMs,
  Value<int> targetHours,
  Value<String> protocolId,
  Value<String?> feel,
  Value<String> note,
});

class $$FastRowsTableFilterComposer
    extends Composer<_$SnapFastDb, $FastRowsTable> {
  $$FastRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetHours => $composableBuilder(
    column: $table.targetHours,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get protocolId => $composableBuilder(
    column: $table.protocolId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feel => $composableBuilder(
    column: $table.feel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FastRowsTableOrderingComposer
    extends Composer<_$SnapFastDb, $FastRowsTable> {
  $$FastRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetHours => $composableBuilder(
    column: $table.targetHours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get protocolId => $composableBuilder(
    column: $table.protocolId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feel => $composableBuilder(
    column: $table.feel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FastRowsTableAnnotationComposer
    extends Composer<_$SnapFastDb, $FastRowsTable> {
  $$FastRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<int> get targetHours => $composableBuilder(
    column: $table.targetHours,
    builder: (column) => column,
  );

  GeneratedColumn<String> get protocolId => $composableBuilder(
    column: $table.protocolId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get feel =>
      $composableBuilder(column: $table.feel, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);
}

class $$FastRowsTableTableManager
    extends
        RootTableManager<
          _$SnapFastDb,
          $FastRowsTable,
          FastRow,
          $$FastRowsTableFilterComposer,
          $$FastRowsTableOrderingComposer,
          $$FastRowsTableAnnotationComposer,
          $$FastRowsTableCreateCompanionBuilder,
          $$FastRowsTableUpdateCompanionBuilder,
          (FastRow, BaseReferences<_$SnapFastDb, $FastRowsTable, FastRow>),
          FastRow,
          PrefetchHooks Function()
        > {
  $$FastRowsTableTableManager(_$SnapFastDb db, $FastRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FastRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FastRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FastRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int?> endMs = const Value.absent(),
                Value<int> targetHours = const Value.absent(),
                Value<String> protocolId = const Value.absent(),
                Value<String?> feel = const Value.absent(),
                Value<String> note = const Value.absent(),
              }) => FastRowsCompanion(
                id: id,
                startMs: startMs,
                endMs: endMs,
                targetHours: targetHours,
                protocolId: protocolId,
                feel: feel,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int startMs,
                Value<int?> endMs = const Value.absent(),
                required int targetHours,
                required String protocolId,
                Value<String?> feel = const Value.absent(),
                Value<String> note = const Value.absent(),
              }) => FastRowsCompanion.insert(
                id: id,
                startMs: startMs,
                endMs: endMs,
                targetHours: targetHours,
                protocolId: protocolId,
                feel: feel,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FastRowsTable, FastRow>(table),
                  BaseReferences<_$SnapFastDb, $FastRowsTable, FastRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FastRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$SnapFastDb,
      $FastRowsTable,
      FastRow,
      $$FastRowsTableFilterComposer,
      $$FastRowsTableOrderingComposer,
      $$FastRowsTableAnnotationComposer,
      $$FastRowsTableCreateCompanionBuilder,
      $$FastRowsTableUpdateCompanionBuilder,
      (FastRow, BaseReferences<_$SnapFastDb, $FastRowsTable, FastRow>),
      FastRow,
      PrefetchHooks Function()
    >;
typedef $$WaterRowsTableCreateCompanionBuilder = WaterRowsCompanion Function({
  Value<int> id,
  required int timestamp,
  required int ml,
});
typedef $$WaterRowsTableUpdateCompanionBuilder = WaterRowsCompanion Function({
  Value<int> id,
  Value<int> timestamp,
  Value<int> ml,
});

class $$WaterRowsTableFilterComposer
    extends Composer<_$SnapFastDb, $WaterRowsTable> {
  $$WaterRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ml => $composableBuilder(
    column: $table.ml,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WaterRowsTableOrderingComposer
    extends Composer<_$SnapFastDb, $WaterRowsTable> {
  $$WaterRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ml => $composableBuilder(
    column: $table.ml,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WaterRowsTableAnnotationComposer
    extends Composer<_$SnapFastDb, $WaterRowsTable> {
  $$WaterRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<int> get ml =>
      $composableBuilder(column: $table.ml, builder: (column) => column);
}

class $$WaterRowsTableTableManager
    extends
        RootTableManager<
          _$SnapFastDb,
          $WaterRowsTable,
          WaterRow,
          $$WaterRowsTableFilterComposer,
          $$WaterRowsTableOrderingComposer,
          $$WaterRowsTableAnnotationComposer,
          $$WaterRowsTableCreateCompanionBuilder,
          $$WaterRowsTableUpdateCompanionBuilder,
          (WaterRow, BaseReferences<_$SnapFastDb, $WaterRowsTable, WaterRow>),
          WaterRow,
          PrefetchHooks Function()
        > {
  $$WaterRowsTableTableManager(_$SnapFastDb db, $WaterRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WaterRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WaterRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WaterRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> timestamp = const Value.absent(),
            Value<int> ml = const Value.absent(),
          }) => WaterRowsCompanion(id: id, timestamp: timestamp, ml: ml),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int timestamp,
            required int ml,
          }) => WaterRowsCompanion.insert(id: id, timestamp: timestamp, ml: ml),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WaterRowsTable, WaterRow>(table),
                  BaseReferences<_$SnapFastDb, $WaterRowsTable, WaterRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WaterRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$SnapFastDb,
      $WaterRowsTable,
      WaterRow,
      $$WaterRowsTableFilterComposer,
      $$WaterRowsTableOrderingComposer,
      $$WaterRowsTableAnnotationComposer,
      $$WaterRowsTableCreateCompanionBuilder,
      $$WaterRowsTableUpdateCompanionBuilder,
      (WaterRow, BaseReferences<_$SnapFastDb, $WaterRowsTable, WaterRow>),
      WaterRow,
      PrefetchHooks Function()
    >;
typedef $$WeightRowsTableCreateCompanionBuilder = WeightRowsCompanion Function({
  Value<int> id,
  required int timestamp,
  required double kg,
  Value<String> source,
});
typedef $$WeightRowsTableUpdateCompanionBuilder = WeightRowsCompanion Function({
  Value<int> id,
  Value<int> timestamp,
  Value<double> kg,
  Value<String> source,
});

class $$WeightRowsTableFilterComposer
    extends Composer<_$SnapFastDb, $WeightRowsTable> {
  $$WeightRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get kg => $composableBuilder(
    column: $table.kg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WeightRowsTableOrderingComposer
    extends Composer<_$SnapFastDb, $WeightRowsTable> {
  $$WeightRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get kg => $composableBuilder(
    column: $table.kg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WeightRowsTableAnnotationComposer
    extends Composer<_$SnapFastDb, $WeightRowsTable> {
  $$WeightRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<double> get kg =>
      $composableBuilder(column: $table.kg, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);
}

class $$WeightRowsTableTableManager
    extends
        RootTableManager<
          _$SnapFastDb,
          $WeightRowsTable,
          WeightRow,
          $$WeightRowsTableFilterComposer,
          $$WeightRowsTableOrderingComposer,
          $$WeightRowsTableAnnotationComposer,
          $$WeightRowsTableCreateCompanionBuilder,
          $$WeightRowsTableUpdateCompanionBuilder,
          (
            WeightRow,
            BaseReferences<_$SnapFastDb, $WeightRowsTable, WeightRow>,
          ),
          WeightRow,
          PrefetchHooks Function()
        > {
  $$WeightRowsTableTableManager(_$SnapFastDb db, $WeightRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WeightRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WeightRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WeightRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> timestamp = const Value.absent(),
                Value<double> kg = const Value.absent(),
                Value<String> source = const Value.absent(),
              }) => WeightRowsCompanion(
                id: id,
                timestamp: timestamp,
                kg: kg,
                source: source,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int timestamp,
                required double kg,
                Value<String> source = const Value.absent(),
              }) => WeightRowsCompanion.insert(
                id: id,
                timestamp: timestamp,
                kg: kg,
                source: source,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WeightRowsTable, WeightRow>(table),
                  BaseReferences<_$SnapFastDb, $WeightRowsTable, WeightRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WeightRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$SnapFastDb,
      $WeightRowsTable,
      WeightRow,
      $$WeightRowsTableFilterComposer,
      $$WeightRowsTableOrderingComposer,
      $$WeightRowsTableAnnotationComposer,
      $$WeightRowsTableCreateCompanionBuilder,
      $$WeightRowsTableUpdateCompanionBuilder,
      (WeightRow, BaseReferences<_$SnapFastDb, $WeightRowsTable, WeightRow>),
      WeightRow,
      PrefetchHooks Function()
    >;
typedef $$CustomFoodRowsTableCreateCompanionBuilder =
    CustomFoodRowsCompanion Function({
      Value<int> id,
      required String name,
      required int grams,
      required int kcal,
      required double proteinG,
      required double carbsG,
      required double fatG,
      Value<double> fiberG,
      Value<double> sugarG,
      Value<double> sodiumMg,
    });
typedef $$CustomFoodRowsTableUpdateCompanionBuilder =
    CustomFoodRowsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int> grams,
      Value<int> kcal,
      Value<double> proteinG,
      Value<double> carbsG,
      Value<double> fatG,
      Value<double> fiberG,
      Value<double> sugarG,
      Value<double> sodiumMg,
    });

class $$CustomFoodRowsTableFilterComposer
    extends Composer<_$SnapFastDb, $CustomFoodRowsTable> {
  $$CustomFoodRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get grams => $composableBuilder(
    column: $table.grams,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get kcal => $composableBuilder(
    column: $table.kcal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fiberG => $composableBuilder(
    column: $table.fiberG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sugarG => $composableBuilder(
    column: $table.sugarG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sodiumMg => $composableBuilder(
    column: $table.sodiumMg,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CustomFoodRowsTableOrderingComposer
    extends Composer<_$SnapFastDb, $CustomFoodRowsTable> {
  $$CustomFoodRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get grams => $composableBuilder(
    column: $table.grams,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get kcal => $composableBuilder(
    column: $table.kcal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fiberG => $composableBuilder(
    column: $table.fiberG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sugarG => $composableBuilder(
    column: $table.sugarG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sodiumMg => $composableBuilder(
    column: $table.sodiumMg,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomFoodRowsTableAnnotationComposer
    extends Composer<_$SnapFastDb, $CustomFoodRowsTable> {
  $$CustomFoodRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get grams =>
      $composableBuilder(column: $table.grams, builder: (column) => column);

  GeneratedColumn<int> get kcal =>
      $composableBuilder(column: $table.kcal, builder: (column) => column);

  GeneratedColumn<double> get proteinG =>
      $composableBuilder(column: $table.proteinG, builder: (column) => column);

  GeneratedColumn<double> get carbsG =>
      $composableBuilder(column: $table.carbsG, builder: (column) => column);

  GeneratedColumn<double> get fatG =>
      $composableBuilder(column: $table.fatG, builder: (column) => column);

  GeneratedColumn<double> get fiberG =>
      $composableBuilder(column: $table.fiberG, builder: (column) => column);

  GeneratedColumn<double> get sugarG =>
      $composableBuilder(column: $table.sugarG, builder: (column) => column);

  GeneratedColumn<double> get sodiumMg =>
      $composableBuilder(column: $table.sodiumMg, builder: (column) => column);
}

class $$CustomFoodRowsTableTableManager
    extends
        RootTableManager<
          _$SnapFastDb,
          $CustomFoodRowsTable,
          CustomFoodRow,
          $$CustomFoodRowsTableFilterComposer,
          $$CustomFoodRowsTableOrderingComposer,
          $$CustomFoodRowsTableAnnotationComposer,
          $$CustomFoodRowsTableCreateCompanionBuilder,
          $$CustomFoodRowsTableUpdateCompanionBuilder,
          (
            CustomFoodRow,
            BaseReferences<_$SnapFastDb, $CustomFoodRowsTable, CustomFoodRow>,
          ),
          CustomFoodRow,
          PrefetchHooks Function()
        > {
  $$CustomFoodRowsTableTableManager(_$SnapFastDb db, $CustomFoodRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomFoodRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomFoodRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomFoodRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> grams = const Value.absent(),
                Value<int> kcal = const Value.absent(),
                Value<double> proteinG = const Value.absent(),
                Value<double> carbsG = const Value.absent(),
                Value<double> fatG = const Value.absent(),
                Value<double> fiberG = const Value.absent(),
                Value<double> sugarG = const Value.absent(),
                Value<double> sodiumMg = const Value.absent(),
              }) => CustomFoodRowsCompanion(
                id: id,
                name: name,
                grams: grams,
                kcal: kcal,
                proteinG: proteinG,
                carbsG: carbsG,
                fatG: fatG,
                fiberG: fiberG,
                sugarG: sugarG,
                sodiumMg: sodiumMg,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required int grams,
                required int kcal,
                required double proteinG,
                required double carbsG,
                required double fatG,
                Value<double> fiberG = const Value.absent(),
                Value<double> sugarG = const Value.absent(),
                Value<double> sodiumMg = const Value.absent(),
              }) => CustomFoodRowsCompanion.insert(
                id: id,
                name: name,
                grams: grams,
                kcal: kcal,
                proteinG: proteinG,
                carbsG: carbsG,
                fatG: fatG,
                fiberG: fiberG,
                sugarG: sugarG,
                sodiumMg: sodiumMg,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomFoodRowsTable, CustomFoodRow>(table),
                  BaseReferences<
                    _$SnapFastDb,
                    $CustomFoodRowsTable,
                    CustomFoodRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CustomFoodRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$SnapFastDb,
      $CustomFoodRowsTable,
      CustomFoodRow,
      $$CustomFoodRowsTableFilterComposer,
      $$CustomFoodRowsTableOrderingComposer,
      $$CustomFoodRowsTableAnnotationComposer,
      $$CustomFoodRowsTableCreateCompanionBuilder,
      $$CustomFoodRowsTableUpdateCompanionBuilder,
      (
        CustomFoodRow,
        BaseReferences<_$SnapFastDb, $CustomFoodRowsTable, CustomFoodRow>,
      ),
      CustomFoodRow,
      PrefetchHooks Function()
    >;
typedef $$CheckInsTableCreateCompanionBuilder = CheckInsCompanion Function({
  Value<int> id,
  required int timestamp,
  required String kind,
  required int level,
});
typedef $$CheckInsTableUpdateCompanionBuilder = CheckInsCompanion Function({
  Value<int> id,
  Value<int> timestamp,
  Value<String> kind,
  Value<int> level,
});

class $$CheckInsTableFilterComposer
    extends Composer<_$SnapFastDb, $CheckInsTable> {
  $$CheckInsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CheckInsTableOrderingComposer
    extends Composer<_$SnapFastDb, $CheckInsTable> {
  $$CheckInsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheckInsTableAnnotationComposer
    extends Composer<_$SnapFastDb, $CheckInsTable> {
  $$CheckInsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);
}

class $$CheckInsTableTableManager
    extends
        RootTableManager<
          _$SnapFastDb,
          $CheckInsTable,
          CheckInRow,
          $$CheckInsTableFilterComposer,
          $$CheckInsTableOrderingComposer,
          $$CheckInsTableAnnotationComposer,
          $$CheckInsTableCreateCompanionBuilder,
          $$CheckInsTableUpdateCompanionBuilder,
          (
            CheckInRow,
            BaseReferences<_$SnapFastDb, $CheckInsTable, CheckInRow>,
          ),
          CheckInRow,
          PrefetchHooks Function()
        > {
  $$CheckInsTableTableManager(_$SnapFastDb db, $CheckInsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckInsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CheckInsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CheckInsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> timestamp = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> level = const Value.absent(),
              }) => CheckInsCompanion(
                id: id,
                timestamp: timestamp,
                kind: kind,
                level: level,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int timestamp,
                required String kind,
                required int level,
              }) => CheckInsCompanion.insert(
                id: id,
                timestamp: timestamp,
                kind: kind,
                level: level,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CheckInsTable, CheckInRow>(table),
                  BaseReferences<_$SnapFastDb, $CheckInsTable, CheckInRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CheckInsTableProcessedTableManager =
    ProcessedTableManager<
      _$SnapFastDb,
      $CheckInsTable,
      CheckInRow,
      $$CheckInsTableFilterComposer,
      $$CheckInsTableOrderingComposer,
      $$CheckInsTableAnnotationComposer,
      $$CheckInsTableCreateCompanionBuilder,
      $$CheckInsTableUpdateCompanionBuilder,
      (CheckInRow, BaseReferences<_$SnapFastDb, $CheckInsTable, CheckInRow>),
      CheckInRow,
      PrefetchHooks Function()
    >;
typedef $$StageDiscoveriesTableCreateCompanionBuilder =
    StageDiscoveriesCompanion Function({
      required String stage,
      required int unlockedAt,
      Value<int> rowid,
    });
typedef $$StageDiscoveriesTableUpdateCompanionBuilder =
    StageDiscoveriesCompanion Function({
      Value<String> stage,
      Value<int> unlockedAt,
      Value<int> rowid,
    });

class $$StageDiscoveriesTableFilterComposer
    extends Composer<_$SnapFastDb, $StageDiscoveriesTable> {
  $$StageDiscoveriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StageDiscoveriesTableOrderingComposer
    extends Composer<_$SnapFastDb, $StageDiscoveriesTable> {
  $$StageDiscoveriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StageDiscoveriesTableAnnotationComposer
    extends Composer<_$SnapFastDb, $StageDiscoveriesTable> {
  $$StageDiscoveriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get stage =>
      $composableBuilder(column: $table.stage, builder: (column) => column);

  GeneratedColumn<int> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => column,
  );
}

class $$StageDiscoveriesTableTableManager
    extends
        RootTableManager<
          _$SnapFastDb,
          $StageDiscoveriesTable,
          StageDiscovery,
          $$StageDiscoveriesTableFilterComposer,
          $$StageDiscoveriesTableOrderingComposer,
          $$StageDiscoveriesTableAnnotationComposer,
          $$StageDiscoveriesTableCreateCompanionBuilder,
          $$StageDiscoveriesTableUpdateCompanionBuilder,
          (
            StageDiscovery,
            BaseReferences<
              _$SnapFastDb,
              $StageDiscoveriesTable,
              StageDiscovery
            >,
          ),
          StageDiscovery,
          PrefetchHooks Function()
        > {
  $$StageDiscoveriesTableTableManager(
    _$SnapFastDb db,
    $StageDiscoveriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StageDiscoveriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StageDiscoveriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StageDiscoveriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> stage = const Value.absent(),
                Value<int> unlockedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StageDiscoveriesCompanion(
                stage: stage,
                unlockedAt: unlockedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String stage,
                required int unlockedAt,
                Value<int> rowid = const Value.absent(),
              }) => StageDiscoveriesCompanion.insert(
                stage: stage,
                unlockedAt: unlockedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StageDiscoveriesTable, StageDiscovery>(table),
                  BaseReferences<
                    _$SnapFastDb,
                    $StageDiscoveriesTable,
                    StageDiscovery
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StageDiscoveriesTableProcessedTableManager =
    ProcessedTableManager<
      _$SnapFastDb,
      $StageDiscoveriesTable,
      StageDiscovery,
      $$StageDiscoveriesTableFilterComposer,
      $$StageDiscoveriesTableOrderingComposer,
      $$StageDiscoveriesTableAnnotationComposer,
      $$StageDiscoveriesTableCreateCompanionBuilder,
      $$StageDiscoveriesTableUpdateCompanionBuilder,
      (
        StageDiscovery,
        BaseReferences<_$SnapFastDb, $StageDiscoveriesTable, StageDiscovery>,
      ),
      StageDiscovery,
      PrefetchHooks Function()
    >;
typedef $$MilestonesTableCreateCompanionBuilder = MilestonesCompanion Function({
  required String id,
  required int unlockedAt,
  Value<int> rowid,
});
typedef $$MilestonesTableUpdateCompanionBuilder = MilestonesCompanion Function({
  Value<String> id,
  Value<int> unlockedAt,
  Value<int> rowid,
});

class $$MilestonesTableFilterComposer
    extends Composer<_$SnapFastDb, $MilestonesTable> {
  $$MilestonesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MilestonesTableOrderingComposer
    extends Composer<_$SnapFastDb, $MilestonesTable> {
  $$MilestonesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MilestonesTableAnnotationComposer
    extends Composer<_$SnapFastDb, $MilestonesTable> {
  $$MilestonesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => column,
  );
}

class $$MilestonesTableTableManager
    extends
        RootTableManager<
          _$SnapFastDb,
          $MilestonesTable,
          Milestone,
          $$MilestonesTableFilterComposer,
          $$MilestonesTableOrderingComposer,
          $$MilestonesTableAnnotationComposer,
          $$MilestonesTableCreateCompanionBuilder,
          $$MilestonesTableUpdateCompanionBuilder,
          (
            Milestone,
            BaseReferences<_$SnapFastDb, $MilestonesTable, Milestone>,
          ),
          Milestone,
          PrefetchHooks Function()
        > {
  $$MilestonesTableTableManager(_$SnapFastDb db, $MilestonesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MilestonesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MilestonesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MilestonesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> unlockedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MilestonesCompanion(
                id: id,
                unlockedAt: unlockedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int unlockedAt,
                Value<int> rowid = const Value.absent(),
              }) => MilestonesCompanion.insert(
                id: id,
                unlockedAt: unlockedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MilestonesTable, Milestone>(table),
                  BaseReferences<_$SnapFastDb, $MilestonesTable, Milestone>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MilestonesTableProcessedTableManager =
    ProcessedTableManager<
      _$SnapFastDb,
      $MilestonesTable,
      Milestone,
      $$MilestonesTableFilterComposer,
      $$MilestonesTableOrderingComposer,
      $$MilestonesTableAnnotationComposer,
      $$MilestonesTableCreateCompanionBuilder,
      $$MilestonesTableUpdateCompanionBuilder,
      (Milestone, BaseReferences<_$SnapFastDb, $MilestonesTable, Milestone>),
      Milestone,
      PrefetchHooks Function()
    >;
typedef $$CosmeticsTableCreateCompanionBuilder = CosmeticsCompanion Function({
  required String id,
  required int unlockedAt,
  Value<int> rowid,
});
typedef $$CosmeticsTableUpdateCompanionBuilder = CosmeticsCompanion Function({
  Value<String> id,
  Value<int> unlockedAt,
  Value<int> rowid,
});

class $$CosmeticsTableFilterComposer
    extends Composer<_$SnapFastDb, $CosmeticsTable> {
  $$CosmeticsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CosmeticsTableOrderingComposer
    extends Composer<_$SnapFastDb, $CosmeticsTable> {
  $$CosmeticsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CosmeticsTableAnnotationComposer
    extends Composer<_$SnapFastDb, $CosmeticsTable> {
  $$CosmeticsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get unlockedAt => $composableBuilder(
    column: $table.unlockedAt,
    builder: (column) => column,
  );
}

class $$CosmeticsTableTableManager
    extends
        RootTableManager<
          _$SnapFastDb,
          $CosmeticsTable,
          Cosmetic,
          $$CosmeticsTableFilterComposer,
          $$CosmeticsTableOrderingComposer,
          $$CosmeticsTableAnnotationComposer,
          $$CosmeticsTableCreateCompanionBuilder,
          $$CosmeticsTableUpdateCompanionBuilder,
          (Cosmetic, BaseReferences<_$SnapFastDb, $CosmeticsTable, Cosmetic>),
          Cosmetic,
          PrefetchHooks Function()
        > {
  $$CosmeticsTableTableManager(_$SnapFastDb db, $CosmeticsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CosmeticsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CosmeticsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CosmeticsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> unlockedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CosmeticsCompanion(
                id: id,
                unlockedAt: unlockedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int unlockedAt,
                Value<int> rowid = const Value.absent(),
              }) => CosmeticsCompanion.insert(
                id: id,
                unlockedAt: unlockedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CosmeticsTable, Cosmetic>(table),
                  BaseReferences<_$SnapFastDb, $CosmeticsTable, Cosmetic>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CosmeticsTableProcessedTableManager =
    ProcessedTableManager<
      _$SnapFastDb,
      $CosmeticsTable,
      Cosmetic,
      $$CosmeticsTableFilterComposer,
      $$CosmeticsTableOrderingComposer,
      $$CosmeticsTableAnnotationComposer,
      $$CosmeticsTableCreateCompanionBuilder,
      $$CosmeticsTableUpdateCompanionBuilder,
      (Cosmetic, BaseReferences<_$SnapFastDb, $CosmeticsTable, Cosmetic>),
      Cosmetic,
      PrefetchHooks Function()
    >;
typedef $$MeasureRowsTableCreateCompanionBuilder =
    MeasureRowsCompanion Function({
      Value<int> id,
      required int timestamp,
      required String kind,
      required double cm,
    });
typedef $$MeasureRowsTableUpdateCompanionBuilder =
    MeasureRowsCompanion Function({
      Value<int> id,
      Value<int> timestamp,
      Value<String> kind,
      Value<double> cm,
    });

class $$MeasureRowsTableFilterComposer
    extends Composer<_$SnapFastDb, $MeasureRowsTable> {
  $$MeasureRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get cm => $composableBuilder(
    column: $table.cm,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MeasureRowsTableOrderingComposer
    extends Composer<_$SnapFastDb, $MeasureRowsTable> {
  $$MeasureRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get cm => $composableBuilder(
    column: $table.cm,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MeasureRowsTableAnnotationComposer
    extends Composer<_$SnapFastDb, $MeasureRowsTable> {
  $$MeasureRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<double> get cm =>
      $composableBuilder(column: $table.cm, builder: (column) => column);
}

class $$MeasureRowsTableTableManager
    extends
        RootTableManager<
          _$SnapFastDb,
          $MeasureRowsTable,
          MeasureRow,
          $$MeasureRowsTableFilterComposer,
          $$MeasureRowsTableOrderingComposer,
          $$MeasureRowsTableAnnotationComposer,
          $$MeasureRowsTableCreateCompanionBuilder,
          $$MeasureRowsTableUpdateCompanionBuilder,
          (
            MeasureRow,
            BaseReferences<_$SnapFastDb, $MeasureRowsTable, MeasureRow>,
          ),
          MeasureRow,
          PrefetchHooks Function()
        > {
  $$MeasureRowsTableTableManager(_$SnapFastDb db, $MeasureRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MeasureRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MeasureRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MeasureRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> timestamp = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<double> cm = const Value.absent(),
              }) => MeasureRowsCompanion(
                id: id,
                timestamp: timestamp,
                kind: kind,
                cm: cm,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int timestamp,
                required String kind,
                required double cm,
              }) => MeasureRowsCompanion.insert(
                id: id,
                timestamp: timestamp,
                kind: kind,
                cm: cm,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MeasureRowsTable, MeasureRow>(table),
                  BaseReferences<_$SnapFastDb, $MeasureRowsTable, MeasureRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MeasureRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$SnapFastDb,
      $MeasureRowsTable,
      MeasureRow,
      $$MeasureRowsTableFilterComposer,
      $$MeasureRowsTableOrderingComposer,
      $$MeasureRowsTableAnnotationComposer,
      $$MeasureRowsTableCreateCompanionBuilder,
      $$MeasureRowsTableUpdateCompanionBuilder,
      (MeasureRow, BaseReferences<_$SnapFastDb, $MeasureRowsTable, MeasureRow>),
      MeasureRow,
      PrefetchHooks Function()
    >;

class $SnapFastDbManager {
  final _$SnapFastDb _db;
  $SnapFastDbManager(this._db);
  $$MealRowsTableTableManager get mealRows =>
      $$MealRowsTableTableManager(_db, _db.mealRows);
  $$FastRowsTableTableManager get fastRows =>
      $$FastRowsTableTableManager(_db, _db.fastRows);
  $$WaterRowsTableTableManager get waterRows =>
      $$WaterRowsTableTableManager(_db, _db.waterRows);
  $$WeightRowsTableTableManager get weightRows =>
      $$WeightRowsTableTableManager(_db, _db.weightRows);
  $$CustomFoodRowsTableTableManager get customFoodRows =>
      $$CustomFoodRowsTableTableManager(_db, _db.customFoodRows);
  $$CheckInsTableTableManager get checkIns =>
      $$CheckInsTableTableManager(_db, _db.checkIns);
  $$StageDiscoveriesTableTableManager get stageDiscoveries =>
      $$StageDiscoveriesTableTableManager(_db, _db.stageDiscoveries);
  $$MilestonesTableTableManager get milestones =>
      $$MilestonesTableTableManager(_db, _db.milestones);
  $$CosmeticsTableTableManager get cosmetics =>
      $$CosmeticsTableTableManager(_db, _db.cosmetics);
  $$MeasureRowsTableTableManager get measureRows =>
      $$MeasureRowsTableTableManager(_db, _db.measureRows);
}
