// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class AppSettings extends Table with TableInfo<AppSettings, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AppSettings(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'PRIMARY KEY NOT NULL',
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  AppSettings createAlias(String alias) {
    return AppSettings(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String key;
  final String value;
  final String updatedAt;
  const AppSetting({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updated_at': serializer.toJson<String>(updatedAt),
    };
  }

  AppSetting copyWith({String? key, String? value, String? updatedAt}) =>
      AppSetting(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Vehicles extends Table with TableInfo<Vehicles, Vehicle> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Vehicles(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _makeMeta = const VerificationMeta('make');
  late final GeneratedColumn<String> make = GeneratedColumn<String>(
    'make',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _licensePlateMeta = const VerificationMeta(
    'licensePlate',
  );
  late final GeneratedColumn<String> licensePlate = GeneratedColumn<String>(
    'license_plate',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _vehicleTypeMeta = const VerificationMeta(
    'vehicleType',
  );
  late final GeneratedColumn<String> vehicleType = GeneratedColumn<String>(
    'vehicle_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'Car\'',
    defaultValue: const CustomExpression('\'Car\''),
  );
  static const VerificationMeta _fuelTypeMeta = const VerificationMeta(
    'fuelType',
  );
  late final GeneratedColumn<String> fuelType = GeneratedColumn<String>(
    'fuel_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _photoUriMeta = const VerificationMeta(
    'photoUri',
  );
  late final GeneratedColumn<String> photoUri = GeneratedColumn<String>(
    'photo_uri',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _vinMeta = const VerificationMeta('vin');
  late final GeneratedColumn<String> vin = GeneratedColumn<String>(
    'vin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _isPluginMeta = const VerificationMeta(
    'isPlugin',
  );
  late final GeneratedColumn<int> isPlugin = GeneratedColumn<int>(
    'is_plugin',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _hasAdblueMeta = const VerificationMeta(
    'hasAdblue',
  );
  late final GeneratedColumn<int> hasAdblue = GeneratedColumn<int>(
    'has_adblue',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _odometerMeta = const VerificationMeta(
    'odometer',
  );
  late final GeneratedColumn<int> odometer = GeneratedColumn<int>(
    'odometer',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _odometerUnitMeta = const VerificationMeta(
    'odometerUnit',
  );
  late final GeneratedColumn<String> odometerUnit = GeneratedColumn<String>(
    'odometer_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'km\'',
    defaultValue: const CustomExpression('\'km\''),
  );
  static const VerificationMeta _driverIdMeta = const VerificationMeta(
    'driverId',
  );
  late final GeneratedColumn<int> driverId = GeneratedColumn<int>(
    'driver_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    make,
    model,
    year,
    licensePlate,
    vehicleType,
    fuelType,
    photoUri,
    vin,
    isPlugin,
    hasAdblue,
    odometer,
    odometerUnit,
    driverId,
    isActive,
    notes,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vehicles';
  @override
  VerificationContext validateIntegrity(
    Insertable<Vehicle> instance, {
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
    }
    if (data.containsKey('make')) {
      context.handle(
        _makeMeta,
        make.isAcceptableOrUnknown(data['make']!, _makeMeta),
      );
    } else if (isInserting) {
      context.missing(_makeMeta);
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    } else if (isInserting) {
      context.missing(_modelMeta);
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('license_plate')) {
      context.handle(
        _licensePlateMeta,
        licensePlate.isAcceptableOrUnknown(
          data['license_plate']!,
          _licensePlateMeta,
        ),
      );
    }
    if (data.containsKey('vehicle_type')) {
      context.handle(
        _vehicleTypeMeta,
        vehicleType.isAcceptableOrUnknown(
          data['vehicle_type']!,
          _vehicleTypeMeta,
        ),
      );
    }
    if (data.containsKey('fuel_type')) {
      context.handle(
        _fuelTypeMeta,
        fuelType.isAcceptableOrUnknown(data['fuel_type']!, _fuelTypeMeta),
      );
    }
    if (data.containsKey('photo_uri')) {
      context.handle(
        _photoUriMeta,
        photoUri.isAcceptableOrUnknown(data['photo_uri']!, _photoUriMeta),
      );
    }
    if (data.containsKey('vin')) {
      context.handle(
        _vinMeta,
        vin.isAcceptableOrUnknown(data['vin']!, _vinMeta),
      );
    }
    if (data.containsKey('is_plugin')) {
      context.handle(
        _isPluginMeta,
        isPlugin.isAcceptableOrUnknown(data['is_plugin']!, _isPluginMeta),
      );
    }
    if (data.containsKey('has_adblue')) {
      context.handle(
        _hasAdblueMeta,
        hasAdblue.isAcceptableOrUnknown(data['has_adblue']!, _hasAdblueMeta),
      );
    }
    if (data.containsKey('odometer')) {
      context.handle(
        _odometerMeta,
        odometer.isAcceptableOrUnknown(data['odometer']!, _odometerMeta),
      );
    }
    if (data.containsKey('odometer_unit')) {
      context.handle(
        _odometerUnitMeta,
        odometerUnit.isAcceptableOrUnknown(
          data['odometer_unit']!,
          _odometerUnitMeta,
        ),
      );
    }
    if (data.containsKey('driver_id')) {
      context.handle(
        _driverIdMeta,
        driverId.isAcceptableOrUnknown(data['driver_id']!, _driverIdMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Vehicle map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Vehicle(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      make: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}make'],
      )!,
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      )!,
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      ),
      licensePlate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license_plate'],
      ),
      vehicleType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vehicle_type'],
      )!,
      fuelType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fuel_type'],
      ),
      photoUri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_uri'],
      ),
      vin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vin'],
      ),
      isPlugin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_plugin'],
      )!,
      hasAdblue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}has_adblue'],
      )!,
      odometer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}odometer'],
      )!,
      odometerUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}odometer_unit'],
      )!,
      driverId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}driver_id'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_active'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  Vehicles createAlias(String alias) {
    return Vehicles(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Vehicle extends DataClass implements Insertable<Vehicle> {
  final int id;
  final String? name;
  final String make;
  final String model;
  final int? year;
  final String? licensePlate;
  final String vehicleType;
  final String? fuelType;
  final String? photoUri;
  final String? vin;
  final int isPlugin;
  final int hasAdblue;
  final int odometer;
  final String odometerUnit;
  final int? driverId;
  final int isActive;
  final String? notes;
  final String createdAt;
  final String updatedAt;
  const Vehicle({
    required this.id,
    this.name,
    required this.make,
    required this.model,
    this.year,
    this.licensePlate,
    required this.vehicleType,
    this.fuelType,
    this.photoUri,
    this.vin,
    required this.isPlugin,
    required this.hasAdblue,
    required this.odometer,
    required this.odometerUnit,
    this.driverId,
    required this.isActive,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    map['make'] = Variable<String>(make);
    map['model'] = Variable<String>(model);
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<int>(year);
    }
    if (!nullToAbsent || licensePlate != null) {
      map['license_plate'] = Variable<String>(licensePlate);
    }
    map['vehicle_type'] = Variable<String>(vehicleType);
    if (!nullToAbsent || fuelType != null) {
      map['fuel_type'] = Variable<String>(fuelType);
    }
    if (!nullToAbsent || photoUri != null) {
      map['photo_uri'] = Variable<String>(photoUri);
    }
    if (!nullToAbsent || vin != null) {
      map['vin'] = Variable<String>(vin);
    }
    map['is_plugin'] = Variable<int>(isPlugin);
    map['has_adblue'] = Variable<int>(hasAdblue);
    map['odometer'] = Variable<int>(odometer);
    map['odometer_unit'] = Variable<String>(odometerUnit);
    if (!nullToAbsent || driverId != null) {
      map['driver_id'] = Variable<int>(driverId);
    }
    map['is_active'] = Variable<int>(isActive);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  VehiclesCompanion toCompanion(bool nullToAbsent) {
    return VehiclesCompanion(
      id: Value(id),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      make: Value(make),
      model: Value(model),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      licensePlate: licensePlate == null && nullToAbsent
          ? const Value.absent()
          : Value(licensePlate),
      vehicleType: Value(vehicleType),
      fuelType: fuelType == null && nullToAbsent
          ? const Value.absent()
          : Value(fuelType),
      photoUri: photoUri == null && nullToAbsent
          ? const Value.absent()
          : Value(photoUri),
      vin: vin == null && nullToAbsent ? const Value.absent() : Value(vin),
      isPlugin: Value(isPlugin),
      hasAdblue: Value(hasAdblue),
      odometer: Value(odometer),
      odometerUnit: Value(odometerUnit),
      driverId: driverId == null && nullToAbsent
          ? const Value.absent()
          : Value(driverId),
      isActive: Value(isActive),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Vehicle.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Vehicle(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String?>(json['name']),
      make: serializer.fromJson<String>(json['make']),
      model: serializer.fromJson<String>(json['model']),
      year: serializer.fromJson<int?>(json['year']),
      licensePlate: serializer.fromJson<String?>(json['license_plate']),
      vehicleType: serializer.fromJson<String>(json['vehicle_type']),
      fuelType: serializer.fromJson<String?>(json['fuel_type']),
      photoUri: serializer.fromJson<String?>(json['photo_uri']),
      vin: serializer.fromJson<String?>(json['vin']),
      isPlugin: serializer.fromJson<int>(json['is_plugin']),
      hasAdblue: serializer.fromJson<int>(json['has_adblue']),
      odometer: serializer.fromJson<int>(json['odometer']),
      odometerUnit: serializer.fromJson<String>(json['odometer_unit']),
      driverId: serializer.fromJson<int?>(json['driver_id']),
      isActive: serializer.fromJson<int>(json['is_active']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String?>(name),
      'make': serializer.toJson<String>(make),
      'model': serializer.toJson<String>(model),
      'year': serializer.toJson<int?>(year),
      'license_plate': serializer.toJson<String?>(licensePlate),
      'vehicle_type': serializer.toJson<String>(vehicleType),
      'fuel_type': serializer.toJson<String?>(fuelType),
      'photo_uri': serializer.toJson<String?>(photoUri),
      'vin': serializer.toJson<String?>(vin),
      'is_plugin': serializer.toJson<int>(isPlugin),
      'has_adblue': serializer.toJson<int>(hasAdblue),
      'odometer': serializer.toJson<int>(odometer),
      'odometer_unit': serializer.toJson<String>(odometerUnit),
      'driver_id': serializer.toJson<int?>(driverId),
      'is_active': serializer.toJson<int>(isActive),
      'notes': serializer.toJson<String?>(notes),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
    };
  }

  Vehicle copyWith({
    int? id,
    Value<String?> name = const Value.absent(),
    String? make,
    String? model,
    Value<int?> year = const Value.absent(),
    Value<String?> licensePlate = const Value.absent(),
    String? vehicleType,
    Value<String?> fuelType = const Value.absent(),
    Value<String?> photoUri = const Value.absent(),
    Value<String?> vin = const Value.absent(),
    int? isPlugin,
    int? hasAdblue,
    int? odometer,
    String? odometerUnit,
    Value<int?> driverId = const Value.absent(),
    int? isActive,
    Value<String?> notes = const Value.absent(),
    String? createdAt,
    String? updatedAt,
  }) => Vehicle(
    id: id ?? this.id,
    name: name.present ? name.value : this.name,
    make: make ?? this.make,
    model: model ?? this.model,
    year: year.present ? year.value : this.year,
    licensePlate: licensePlate.present ? licensePlate.value : this.licensePlate,
    vehicleType: vehicleType ?? this.vehicleType,
    fuelType: fuelType.present ? fuelType.value : this.fuelType,
    photoUri: photoUri.present ? photoUri.value : this.photoUri,
    vin: vin.present ? vin.value : this.vin,
    isPlugin: isPlugin ?? this.isPlugin,
    hasAdblue: hasAdblue ?? this.hasAdblue,
    odometer: odometer ?? this.odometer,
    odometerUnit: odometerUnit ?? this.odometerUnit,
    driverId: driverId.present ? driverId.value : this.driverId,
    isActive: isActive ?? this.isActive,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Vehicle copyWithCompanion(VehiclesCompanion data) {
    return Vehicle(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      make: data.make.present ? data.make.value : this.make,
      model: data.model.present ? data.model.value : this.model,
      year: data.year.present ? data.year.value : this.year,
      licensePlate: data.licensePlate.present
          ? data.licensePlate.value
          : this.licensePlate,
      vehicleType: data.vehicleType.present
          ? data.vehicleType.value
          : this.vehicleType,
      fuelType: data.fuelType.present ? data.fuelType.value : this.fuelType,
      photoUri: data.photoUri.present ? data.photoUri.value : this.photoUri,
      vin: data.vin.present ? data.vin.value : this.vin,
      isPlugin: data.isPlugin.present ? data.isPlugin.value : this.isPlugin,
      hasAdblue: data.hasAdblue.present ? data.hasAdblue.value : this.hasAdblue,
      odometer: data.odometer.present ? data.odometer.value : this.odometer,
      odometerUnit: data.odometerUnit.present
          ? data.odometerUnit.value
          : this.odometerUnit,
      driverId: data.driverId.present ? data.driverId.value : this.driverId,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Vehicle(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('make: $make, ')
          ..write('model: $model, ')
          ..write('year: $year, ')
          ..write('licensePlate: $licensePlate, ')
          ..write('vehicleType: $vehicleType, ')
          ..write('fuelType: $fuelType, ')
          ..write('photoUri: $photoUri, ')
          ..write('vin: $vin, ')
          ..write('isPlugin: $isPlugin, ')
          ..write('hasAdblue: $hasAdblue, ')
          ..write('odometer: $odometer, ')
          ..write('odometerUnit: $odometerUnit, ')
          ..write('driverId: $driverId, ')
          ..write('isActive: $isActive, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    make,
    model,
    year,
    licensePlate,
    vehicleType,
    fuelType,
    photoUri,
    vin,
    isPlugin,
    hasAdblue,
    odometer,
    odometerUnit,
    driverId,
    isActive,
    notes,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Vehicle &&
          other.id == this.id &&
          other.name == this.name &&
          other.make == this.make &&
          other.model == this.model &&
          other.year == this.year &&
          other.licensePlate == this.licensePlate &&
          other.vehicleType == this.vehicleType &&
          other.fuelType == this.fuelType &&
          other.photoUri == this.photoUri &&
          other.vin == this.vin &&
          other.isPlugin == this.isPlugin &&
          other.hasAdblue == this.hasAdblue &&
          other.odometer == this.odometer &&
          other.odometerUnit == this.odometerUnit &&
          other.driverId == this.driverId &&
          other.isActive == this.isActive &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class VehiclesCompanion extends UpdateCompanion<Vehicle> {
  final Value<int> id;
  final Value<String?> name;
  final Value<String> make;
  final Value<String> model;
  final Value<int?> year;
  final Value<String?> licensePlate;
  final Value<String> vehicleType;
  final Value<String?> fuelType;
  final Value<String?> photoUri;
  final Value<String?> vin;
  final Value<int> isPlugin;
  final Value<int> hasAdblue;
  final Value<int> odometer;
  final Value<String> odometerUnit;
  final Value<int?> driverId;
  final Value<int> isActive;
  final Value<String?> notes;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  const VehiclesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.make = const Value.absent(),
    this.model = const Value.absent(),
    this.year = const Value.absent(),
    this.licensePlate = const Value.absent(),
    this.vehicleType = const Value.absent(),
    this.fuelType = const Value.absent(),
    this.photoUri = const Value.absent(),
    this.vin = const Value.absent(),
    this.isPlugin = const Value.absent(),
    this.hasAdblue = const Value.absent(),
    this.odometer = const Value.absent(),
    this.odometerUnit = const Value.absent(),
    this.driverId = const Value.absent(),
    this.isActive = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  VehiclesCompanion.insert({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    required String make,
    required String model,
    this.year = const Value.absent(),
    this.licensePlate = const Value.absent(),
    this.vehicleType = const Value.absent(),
    this.fuelType = const Value.absent(),
    this.photoUri = const Value.absent(),
    this.vin = const Value.absent(),
    this.isPlugin = const Value.absent(),
    this.hasAdblue = const Value.absent(),
    this.odometer = const Value.absent(),
    this.odometerUnit = const Value.absent(),
    this.driverId = const Value.absent(),
    this.isActive = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : make = Value(make),
       model = Value(model);
  static Insertable<Vehicle> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? make,
    Expression<String>? model,
    Expression<int>? year,
    Expression<String>? licensePlate,
    Expression<String>? vehicleType,
    Expression<String>? fuelType,
    Expression<String>? photoUri,
    Expression<String>? vin,
    Expression<int>? isPlugin,
    Expression<int>? hasAdblue,
    Expression<int>? odometer,
    Expression<String>? odometerUnit,
    Expression<int>? driverId,
    Expression<int>? isActive,
    Expression<String>? notes,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (make != null) 'make': make,
      if (model != null) 'model': model,
      if (year != null) 'year': year,
      if (licensePlate != null) 'license_plate': licensePlate,
      if (vehicleType != null) 'vehicle_type': vehicleType,
      if (fuelType != null) 'fuel_type': fuelType,
      if (photoUri != null) 'photo_uri': photoUri,
      if (vin != null) 'vin': vin,
      if (isPlugin != null) 'is_plugin': isPlugin,
      if (hasAdblue != null) 'has_adblue': hasAdblue,
      if (odometer != null) 'odometer': odometer,
      if (odometerUnit != null) 'odometer_unit': odometerUnit,
      if (driverId != null) 'driver_id': driverId,
      if (isActive != null) 'is_active': isActive,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  VehiclesCompanion copyWith({
    Value<int>? id,
    Value<String?>? name,
    Value<String>? make,
    Value<String>? model,
    Value<int?>? year,
    Value<String?>? licensePlate,
    Value<String>? vehicleType,
    Value<String?>? fuelType,
    Value<String?>? photoUri,
    Value<String?>? vin,
    Value<int>? isPlugin,
    Value<int>? hasAdblue,
    Value<int>? odometer,
    Value<String>? odometerUnit,
    Value<int?>? driverId,
    Value<int>? isActive,
    Value<String?>? notes,
    Value<String>? createdAt,
    Value<String>? updatedAt,
  }) {
    return VehiclesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      make: make ?? this.make,
      model: model ?? this.model,
      year: year ?? this.year,
      licensePlate: licensePlate ?? this.licensePlate,
      vehicleType: vehicleType ?? this.vehicleType,
      fuelType: fuelType ?? this.fuelType,
      photoUri: photoUri ?? this.photoUri,
      vin: vin ?? this.vin,
      isPlugin: isPlugin ?? this.isPlugin,
      hasAdblue: hasAdblue ?? this.hasAdblue,
      odometer: odometer ?? this.odometer,
      odometerUnit: odometerUnit ?? this.odometerUnit,
      driverId: driverId ?? this.driverId,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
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
    if (make.present) {
      map['make'] = Variable<String>(make.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (licensePlate.present) {
      map['license_plate'] = Variable<String>(licensePlate.value);
    }
    if (vehicleType.present) {
      map['vehicle_type'] = Variable<String>(vehicleType.value);
    }
    if (fuelType.present) {
      map['fuel_type'] = Variable<String>(fuelType.value);
    }
    if (photoUri.present) {
      map['photo_uri'] = Variable<String>(photoUri.value);
    }
    if (vin.present) {
      map['vin'] = Variable<String>(vin.value);
    }
    if (isPlugin.present) {
      map['is_plugin'] = Variable<int>(isPlugin.value);
    }
    if (hasAdblue.present) {
      map['has_adblue'] = Variable<int>(hasAdblue.value);
    }
    if (odometer.present) {
      map['odometer'] = Variable<int>(odometer.value);
    }
    if (odometerUnit.present) {
      map['odometer_unit'] = Variable<String>(odometerUnit.value);
    }
    if (driverId.present) {
      map['driver_id'] = Variable<int>(driverId.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VehiclesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('make: $make, ')
          ..write('model: $model, ')
          ..write('year: $year, ')
          ..write('licensePlate: $licensePlate, ')
          ..write('vehicleType: $vehicleType, ')
          ..write('fuelType: $fuelType, ')
          ..write('photoUri: $photoUri, ')
          ..write('vin: $vin, ')
          ..write('isPlugin: $isPlugin, ')
          ..write('hasAdblue: $hasAdblue, ')
          ..write('odometer: $odometer, ')
          ..write('odometerUnit: $odometerUnit, ')
          ..write('driverId: $driverId, ')
          ..write('isActive: $isActive, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class ChecklistTemplates extends Table
    with TableInfo<ChecklistTemplates, ChecklistTemplate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ChecklistTemplates(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checklist_templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChecklistTemplate> instance, {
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
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChecklistTemplate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChecklistTemplate(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  ChecklistTemplates createAlias(String alias) {
    return ChecklistTemplates(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ChecklistTemplate extends DataClass
    implements Insertable<ChecklistTemplate> {
  final int id;
  final String name;
  final String createdAt;
  const ChecklistTemplate({
    required this.id,
    required this.name,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  ChecklistTemplatesCompanion toCompanion(bool nullToAbsent) {
    return ChecklistTemplatesCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
    );
  }

  factory ChecklistTemplate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChecklistTemplate(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<String>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'created_at': serializer.toJson<String>(createdAt),
    };
  }

  ChecklistTemplate copyWith({int? id, String? name, String? createdAt}) =>
      ChecklistTemplate(
        id: id ?? this.id,
        name: name ?? this.name,
        createdAt: createdAt ?? this.createdAt,
      );
  ChecklistTemplate copyWithCompanion(ChecklistTemplatesCompanion data) {
    return ChecklistTemplate(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistTemplate(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChecklistTemplate &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt);
}

class ChecklistTemplatesCompanion extends UpdateCompanion<ChecklistTemplate> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> createdAt;
  const ChecklistTemplatesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ChecklistTemplatesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<ChecklistTemplate> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ChecklistTemplatesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? createdAt,
  }) {
    return ChecklistTemplatesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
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
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistTemplatesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class ChecklistRuns extends Table with TableInfo<ChecklistRuns, ChecklistRun> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ChecklistRuns(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  late final GeneratedColumn<int> templateId = GeneratedColumn<int>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'REFERENCES checklist_templates(id) ON DELETE SET NULL',
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (date(\'now\'))',
    defaultValue: const CustomExpression('date(\'now\')'),
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
    'time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _attachmentsMeta = const VerificationMeta(
    'attachments',
  );
  late final GeneratedColumn<String> attachments = GeneratedColumn<String>(
    'attachments',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    templateId,
    date,
    time,
    notes,
    createdAt,
    attachments,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checklist_runs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChecklistRun> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('attachments')) {
      context.handle(
        _attachmentsMeta,
        attachments.isAcceptableOrUnknown(
          data['attachments']!,
          _attachmentsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChecklistRun map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChecklistRun(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}template_id'],
      ),
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      attachments: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments'],
      ),
    );
  }

  @override
  ChecklistRuns createAlias(String alias) {
    return ChecklistRuns(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ChecklistRun extends DataClass implements Insertable<ChecklistRun> {
  final int id;
  final int vehicleId;
  final int? templateId;
  final String date;
  final String? time;
  final String? notes;
  final String createdAt;
  final String? attachments;
  const ChecklistRun({
    required this.id,
    required this.vehicleId,
    this.templateId,
    required this.date,
    this.time,
    this.notes,
    required this.createdAt,
    this.attachments,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<int>(templateId);
    }
    map['date'] = Variable<String>(date);
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<String>(createdAt);
    if (!nullToAbsent || attachments != null) {
      map['attachments'] = Variable<String>(attachments);
    }
    return map;
  }

  ChecklistRunsCompanion toCompanion(bool nullToAbsent) {
    return ChecklistRunsCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
      date: Value(date),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
      attachments: attachments == null && nullToAbsent
          ? const Value.absent()
          : Value(attachments),
    );
  }

  factory ChecklistRun.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChecklistRun(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      templateId: serializer.fromJson<int?>(json['template_id']),
      date: serializer.fromJson<String>(json['date']),
      time: serializer.fromJson<String?>(json['time']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      attachments: serializer.fromJson<String?>(json['attachments']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'template_id': serializer.toJson<int?>(templateId),
      'date': serializer.toJson<String>(date),
      'time': serializer.toJson<String?>(time),
      'notes': serializer.toJson<String?>(notes),
      'created_at': serializer.toJson<String>(createdAt),
      'attachments': serializer.toJson<String?>(attachments),
    };
  }

  ChecklistRun copyWith({
    int? id,
    int? vehicleId,
    Value<int?> templateId = const Value.absent(),
    String? date,
    Value<String?> time = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    String? createdAt,
    Value<String?> attachments = const Value.absent(),
  }) => ChecklistRun(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    templateId: templateId.present ? templateId.value : this.templateId,
    date: date ?? this.date,
    time: time.present ? time.value : this.time,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
    attachments: attachments.present ? attachments.value : this.attachments,
  );
  ChecklistRun copyWithCompanion(ChecklistRunsCompanion data) {
    return ChecklistRun(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      date: data.date.present ? data.date.value : this.date,
      time: data.time.present ? data.time.value : this.time,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      attachments: data.attachments.present
          ? data.attachments.value
          : this.attachments,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistRun(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('templateId: $templateId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('attachments: $attachments')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehicleId,
    templateId,
    date,
    time,
    notes,
    createdAt,
    attachments,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChecklistRun &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.templateId == this.templateId &&
          other.date == this.date &&
          other.time == this.time &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.attachments == this.attachments);
}

class ChecklistRunsCompanion extends UpdateCompanion<ChecklistRun> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<int?> templateId;
  final Value<String> date;
  final Value<String?> time;
  final Value<String?> notes;
  final Value<String> createdAt;
  final Value<String?> attachments;
  const ChecklistRunsCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.templateId = const Value.absent(),
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attachments = const Value.absent(),
  });
  ChecklistRunsCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    this.templateId = const Value.absent(),
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attachments = const Value.absent(),
  }) : vehicleId = Value(vehicleId);
  static Insertable<ChecklistRun> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<int>? templateId,
    Expression<String>? date,
    Expression<String>? time,
    Expression<String>? notes,
    Expression<String>? createdAt,
    Expression<String>? attachments,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (templateId != null) 'template_id': templateId,
      if (date != null) 'date': date,
      if (time != null) 'time': time,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (attachments != null) 'attachments': attachments,
    });
  }

  ChecklistRunsCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<int?>? templateId,
    Value<String>? date,
    Value<String?>? time,
    Value<String?>? notes,
    Value<String>? createdAt,
    Value<String?>? attachments,
  }) {
    return ChecklistRunsCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      templateId: templateId ?? this.templateId,
      date: date ?? this.date,
      time: time ?? this.time,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      attachments: attachments ?? this.attachments,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<int>(templateId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (attachments.present) {
      map['attachments'] = Variable<String>(attachments.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistRunsCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('templateId: $templateId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('attachments: $attachments')
          ..write(')'))
        .toString();
  }
}

class ChecklistRunItems extends Table
    with TableInfo<ChecklistRunItems, ChecklistRunItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ChecklistRunItems(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  late final GeneratedColumn<int> runId = GeneratedColumn<int>(
    'run_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES checklist_runs(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _checkedMeta = const VerificationMeta(
    'checked',
  );
  late final GeneratedColumn<int> checked = GeneratedColumn<int>(
    'checked',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, runId, label, checked, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checklist_run_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChecklistRunItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('run_id')) {
      context.handle(
        _runIdMeta,
        runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta),
      );
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('checked')) {
      context.handle(
        _checkedMeta,
        checked.isAcceptableOrUnknown(data['checked']!, _checkedMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChecklistRunItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChecklistRunItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      runId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}run_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      checked: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}checked'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  ChecklistRunItems createAlias(String alias) {
    return ChecklistRunItems(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ChecklistRunItem extends DataClass
    implements Insertable<ChecklistRunItem> {
  final int id;
  final int runId;
  final String label;
  final int checked;
  final int position;
  const ChecklistRunItem({
    required this.id,
    required this.runId,
    required this.label,
    required this.checked,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['run_id'] = Variable<int>(runId);
    map['label'] = Variable<String>(label);
    map['checked'] = Variable<int>(checked);
    map['position'] = Variable<int>(position);
    return map;
  }

  ChecklistRunItemsCompanion toCompanion(bool nullToAbsent) {
    return ChecklistRunItemsCompanion(
      id: Value(id),
      runId: Value(runId),
      label: Value(label),
      checked: Value(checked),
      position: Value(position),
    );
  }

  factory ChecklistRunItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChecklistRunItem(
      id: serializer.fromJson<int>(json['id']),
      runId: serializer.fromJson<int>(json['run_id']),
      label: serializer.fromJson<String>(json['label']),
      checked: serializer.fromJson<int>(json['checked']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'run_id': serializer.toJson<int>(runId),
      'label': serializer.toJson<String>(label),
      'checked': serializer.toJson<int>(checked),
      'position': serializer.toJson<int>(position),
    };
  }

  ChecklistRunItem copyWith({
    int? id,
    int? runId,
    String? label,
    int? checked,
    int? position,
  }) => ChecklistRunItem(
    id: id ?? this.id,
    runId: runId ?? this.runId,
    label: label ?? this.label,
    checked: checked ?? this.checked,
    position: position ?? this.position,
  );
  ChecklistRunItem copyWithCompanion(ChecklistRunItemsCompanion data) {
    return ChecklistRunItem(
      id: data.id.present ? data.id.value : this.id,
      runId: data.runId.present ? data.runId.value : this.runId,
      label: data.label.present ? data.label.value : this.label,
      checked: data.checked.present ? data.checked.value : this.checked,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistRunItem(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('label: $label, ')
          ..write('checked: $checked, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, runId, label, checked, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChecklistRunItem &&
          other.id == this.id &&
          other.runId == this.runId &&
          other.label == this.label &&
          other.checked == this.checked &&
          other.position == this.position);
}

class ChecklistRunItemsCompanion extends UpdateCompanion<ChecklistRunItem> {
  final Value<int> id;
  final Value<int> runId;
  final Value<String> label;
  final Value<int> checked;
  final Value<int> position;
  const ChecklistRunItemsCompanion({
    this.id = const Value.absent(),
    this.runId = const Value.absent(),
    this.label = const Value.absent(),
    this.checked = const Value.absent(),
    this.position = const Value.absent(),
  });
  ChecklistRunItemsCompanion.insert({
    this.id = const Value.absent(),
    required int runId,
    required String label,
    this.checked = const Value.absent(),
    this.position = const Value.absent(),
  }) : runId = Value(runId),
       label = Value(label);
  static Insertable<ChecklistRunItem> custom({
    Expression<int>? id,
    Expression<int>? runId,
    Expression<String>? label,
    Expression<int>? checked,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (runId != null) 'run_id': runId,
      if (label != null) 'label': label,
      if (checked != null) 'checked': checked,
      if (position != null) 'position': position,
    });
  }

  ChecklistRunItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? runId,
    Value<String>? label,
    Value<int>? checked,
    Value<int>? position,
  }) {
    return ChecklistRunItemsCompanion(
      id: id ?? this.id,
      runId: runId ?? this.runId,
      label: label ?? this.label,
      checked: checked ?? this.checked,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (runId.present) {
      map['run_id'] = Variable<int>(runId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (checked.present) {
      map['checked'] = Variable<int>(checked.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistRunItemsCompanion(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('label: $label, ')
          ..write('checked: $checked, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class ChecklistTemplateItems extends Table
    with TableInfo<ChecklistTemplateItems, ChecklistTemplateItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ChecklistTemplateItems(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  late final GeneratedColumn<int> templateId = GeneratedColumn<int>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES checklist_templates(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, templateId, label, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checklist_template_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChecklistTemplateItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChecklistTemplateItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChecklistTemplateItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}template_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  ChecklistTemplateItems createAlias(String alias) {
    return ChecklistTemplateItems(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ChecklistTemplateItem extends DataClass
    implements Insertable<ChecklistTemplateItem> {
  final int id;
  final int templateId;
  final String label;
  final int position;
  const ChecklistTemplateItem({
    required this.id,
    required this.templateId,
    required this.label,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['template_id'] = Variable<int>(templateId);
    map['label'] = Variable<String>(label);
    map['position'] = Variable<int>(position);
    return map;
  }

  ChecklistTemplateItemsCompanion toCompanion(bool nullToAbsent) {
    return ChecklistTemplateItemsCompanion(
      id: Value(id),
      templateId: Value(templateId),
      label: Value(label),
      position: Value(position),
    );
  }

  factory ChecklistTemplateItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChecklistTemplateItem(
      id: serializer.fromJson<int>(json['id']),
      templateId: serializer.fromJson<int>(json['template_id']),
      label: serializer.fromJson<String>(json['label']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'template_id': serializer.toJson<int>(templateId),
      'label': serializer.toJson<String>(label),
      'position': serializer.toJson<int>(position),
    };
  }

  ChecklistTemplateItem copyWith({
    int? id,
    int? templateId,
    String? label,
    int? position,
  }) => ChecklistTemplateItem(
    id: id ?? this.id,
    templateId: templateId ?? this.templateId,
    label: label ?? this.label,
    position: position ?? this.position,
  );
  ChecklistTemplateItem copyWithCompanion(
    ChecklistTemplateItemsCompanion data,
  ) {
    return ChecklistTemplateItem(
      id: data.id.present ? data.id.value : this.id,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      label: data.label.present ? data.label.value : this.label,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistTemplateItem(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('label: $label, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, templateId, label, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChecklistTemplateItem &&
          other.id == this.id &&
          other.templateId == this.templateId &&
          other.label == this.label &&
          other.position == this.position);
}

class ChecklistTemplateItemsCompanion
    extends UpdateCompanion<ChecklistTemplateItem> {
  final Value<int> id;
  final Value<int> templateId;
  final Value<String> label;
  final Value<int> position;
  const ChecklistTemplateItemsCompanion({
    this.id = const Value.absent(),
    this.templateId = const Value.absent(),
    this.label = const Value.absent(),
    this.position = const Value.absent(),
  });
  ChecklistTemplateItemsCompanion.insert({
    this.id = const Value.absent(),
    required int templateId,
    required String label,
    this.position = const Value.absent(),
  }) : templateId = Value(templateId),
       label = Value(label);
  static Insertable<ChecklistTemplateItem> custom({
    Expression<int>? id,
    Expression<int>? templateId,
    Expression<String>? label,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (templateId != null) 'template_id': templateId,
      if (label != null) 'label': label,
      if (position != null) 'position': position,
    });
  }

  ChecklistTemplateItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? templateId,
    Value<String>? label,
    Value<int>? position,
  }) {
    return ChecklistTemplateItemsCompanion(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      label: label ?? this.label,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<int>(templateId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChecklistTemplateItemsCompanion(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('label: $label, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class DataLists extends Table with TableInfo<DataLists, DataList> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  DataLists(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, category, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'data_lists';
  @override
  VerificationContext validateIntegrity(
    Insertable<DataList> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {category, name},
  ];
  @override
  DataList map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DataList(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  DataLists createAlias(String alias) {
    return DataLists(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE (category, name)'];
  @override
  bool get dontWriteConstraints => true;
}

class DataList extends DataClass implements Insertable<DataList> {
  final int id;
  final String category;
  final String name;
  final String createdAt;
  const DataList({
    required this.id,
    required this.category,
    required this.name,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['category'] = Variable<String>(category);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  DataListsCompanion toCompanion(bool nullToAbsent) {
    return DataListsCompanion(
      id: Value(id),
      category: Value(category),
      name: Value(name),
      createdAt: Value(createdAt),
    );
  }

  factory DataList.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DataList(
      id: serializer.fromJson<int>(json['id']),
      category: serializer.fromJson<String>(json['category']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<String>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'category': serializer.toJson<String>(category),
      'name': serializer.toJson<String>(name),
      'created_at': serializer.toJson<String>(createdAt),
    };
  }

  DataList copyWith({
    int? id,
    String? category,
    String? name,
    String? createdAt,
  }) => DataList(
    id: id ?? this.id,
    category: category ?? this.category,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
  );
  DataList copyWithCompanion(DataListsCompanion data) {
    return DataList(
      id: data.id.present ? data.id.value : this.id,
      category: data.category.present ? data.category.value : this.category,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DataList(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, category, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DataList &&
          other.id == this.id &&
          other.category == this.category &&
          other.name == this.name &&
          other.createdAt == this.createdAt);
}

class DataListsCompanion extends UpdateCompanion<DataList> {
  final Value<int> id;
  final Value<String> category;
  final Value<String> name;
  final Value<String> createdAt;
  const DataListsCompanion({
    this.id = const Value.absent(),
    this.category = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DataListsCompanion.insert({
    this.id = const Value.absent(),
    required String category,
    required String name,
    this.createdAt = const Value.absent(),
  }) : category = Value(category),
       name = Value(name);
  static Insertable<DataList> custom({
    Expression<int>? id,
    Expression<String>? category,
    Expression<String>? name,
    Expression<String>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (category != null) 'category': category,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DataListsCompanion copyWith({
    Value<int>? id,
    Value<String>? category,
    Value<String>? name,
    Value<String>? createdAt,
  }) {
    return DataListsCompanion(
      id: id ?? this.id,
      category: category ?? this.category,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DataListsCompanion(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class Drivers extends Table with TableInfo<Drivers, Driver> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Drivers(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _licenseNumberMeta = const VerificationMeta(
    'licenseNumber',
  );
  late final GeneratedColumn<String> licenseNumber = GeneratedColumn<String>(
    'license_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _licenseClassMeta = const VerificationMeta(
    'licenseClass',
  );
  late final GeneratedColumn<String> licenseClass = GeneratedColumn<String>(
    'license_class',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _licenseExpiryMeta = const VerificationMeta(
    'licenseExpiry',
  );
  late final GeneratedColumn<String> licenseExpiry = GeneratedColumn<String>(
    'license_expiry',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    phone,
    email,
    licenseNumber,
    licenseClass,
    licenseExpiry,
    notes,
    isActive,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'drivers';
  @override
  VerificationContext validateIntegrity(
    Insertable<Driver> instance, {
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
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('license_number')) {
      context.handle(
        _licenseNumberMeta,
        licenseNumber.isAcceptableOrUnknown(
          data['license_number']!,
          _licenseNumberMeta,
        ),
      );
    }
    if (data.containsKey('license_class')) {
      context.handle(
        _licenseClassMeta,
        licenseClass.isAcceptableOrUnknown(
          data['license_class']!,
          _licenseClassMeta,
        ),
      );
    }
    if (data.containsKey('license_expiry')) {
      context.handle(
        _licenseExpiryMeta,
        licenseExpiry.isAcceptableOrUnknown(
          data['license_expiry']!,
          _licenseExpiryMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Driver map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Driver(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      ),
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      licenseNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license_number'],
      ),
      licenseClass: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license_class'],
      ),
      licenseExpiry: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license_expiry'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_active'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  Drivers createAlias(String alias) {
    return Drivers(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Driver extends DataClass implements Insertable<Driver> {
  final int id;
  final String name;
  final String? phone;
  final String? email;
  final String? licenseNumber;
  final String? licenseClass;
  final String? licenseExpiry;
  final String? notes;
  final int isActive;
  final String createdAt;
  final String updatedAt;
  const Driver({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.licenseNumber,
    this.licenseClass,
    this.licenseExpiry,
    this.notes,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    if (!nullToAbsent || licenseNumber != null) {
      map['license_number'] = Variable<String>(licenseNumber);
    }
    if (!nullToAbsent || licenseClass != null) {
      map['license_class'] = Variable<String>(licenseClass);
    }
    if (!nullToAbsent || licenseExpiry != null) {
      map['license_expiry'] = Variable<String>(licenseExpiry);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['is_active'] = Variable<int>(isActive);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  DriversCompanion toCompanion(bool nullToAbsent) {
    return DriversCompanion(
      id: Value(id),
      name: Value(name),
      phone: phone == null && nullToAbsent
          ? const Value.absent()
          : Value(phone),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      licenseNumber: licenseNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(licenseNumber),
      licenseClass: licenseClass == null && nullToAbsent
          ? const Value.absent()
          : Value(licenseClass),
      licenseExpiry: licenseExpiry == null && nullToAbsent
          ? const Value.absent()
          : Value(licenseExpiry),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Driver.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Driver(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String?>(json['phone']),
      email: serializer.fromJson<String?>(json['email']),
      licenseNumber: serializer.fromJson<String?>(json['license_number']),
      licenseClass: serializer.fromJson<String?>(json['license_class']),
      licenseExpiry: serializer.fromJson<String?>(json['license_expiry']),
      notes: serializer.fromJson<String?>(json['notes']),
      isActive: serializer.fromJson<int>(json['is_active']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String?>(phone),
      'email': serializer.toJson<String?>(email),
      'license_number': serializer.toJson<String?>(licenseNumber),
      'license_class': serializer.toJson<String?>(licenseClass),
      'license_expiry': serializer.toJson<String?>(licenseExpiry),
      'notes': serializer.toJson<String?>(notes),
      'is_active': serializer.toJson<int>(isActive),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
    };
  }

  Driver copyWith({
    int? id,
    String? name,
    Value<String?> phone = const Value.absent(),
    Value<String?> email = const Value.absent(),
    Value<String?> licenseNumber = const Value.absent(),
    Value<String?> licenseClass = const Value.absent(),
    Value<String?> licenseExpiry = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    int? isActive,
    String? createdAt,
    String? updatedAt,
  }) => Driver(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone.present ? phone.value : this.phone,
    email: email.present ? email.value : this.email,
    licenseNumber: licenseNumber.present
        ? licenseNumber.value
        : this.licenseNumber,
    licenseClass: licenseClass.present ? licenseClass.value : this.licenseClass,
    licenseExpiry: licenseExpiry.present
        ? licenseExpiry.value
        : this.licenseExpiry,
    notes: notes.present ? notes.value : this.notes,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Driver copyWithCompanion(DriversCompanion data) {
    return Driver(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      email: data.email.present ? data.email.value : this.email,
      licenseNumber: data.licenseNumber.present
          ? data.licenseNumber.value
          : this.licenseNumber,
      licenseClass: data.licenseClass.present
          ? data.licenseClass.value
          : this.licenseClass,
      licenseExpiry: data.licenseExpiry.present
          ? data.licenseExpiry.value
          : this.licenseExpiry,
      notes: data.notes.present ? data.notes.value : this.notes,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Driver(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('licenseNumber: $licenseNumber, ')
          ..write('licenseClass: $licenseClass, ')
          ..write('licenseExpiry: $licenseExpiry, ')
          ..write('notes: $notes, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    phone,
    email,
    licenseNumber,
    licenseClass,
    licenseExpiry,
    notes,
    isActive,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Driver &&
          other.id == this.id &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.email == this.email &&
          other.licenseNumber == this.licenseNumber &&
          other.licenseClass == this.licenseClass &&
          other.licenseExpiry == this.licenseExpiry &&
          other.notes == this.notes &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DriversCompanion extends UpdateCompanion<Driver> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> phone;
  final Value<String?> email;
  final Value<String?> licenseNumber;
  final Value<String?> licenseClass;
  final Value<String?> licenseExpiry;
  final Value<String?> notes;
  final Value<int> isActive;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  const DriversCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.email = const Value.absent(),
    this.licenseNumber = const Value.absent(),
    this.licenseClass = const Value.absent(),
    this.licenseExpiry = const Value.absent(),
    this.notes = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  DriversCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.phone = const Value.absent(),
    this.email = const Value.absent(),
    this.licenseNumber = const Value.absent(),
    this.licenseClass = const Value.absent(),
    this.licenseExpiry = const Value.absent(),
    this.notes = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Driver> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? email,
    Expression<String>? licenseNumber,
    Expression<String>? licenseClass,
    Expression<String>? licenseExpiry,
    Expression<String>? notes,
    Expression<int>? isActive,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (licenseNumber != null) 'license_number': licenseNumber,
      if (licenseClass != null) 'license_class': licenseClass,
      if (licenseExpiry != null) 'license_expiry': licenseExpiry,
      if (notes != null) 'notes': notes,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  DriversCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? phone,
    Value<String?>? email,
    Value<String?>? licenseNumber,
    Value<String?>? licenseClass,
    Value<String?>? licenseExpiry,
    Value<String?>? notes,
    Value<int>? isActive,
    Value<String>? createdAt,
    Value<String>? updatedAt,
  }) {
    return DriversCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      licenseClass: licenseClass ?? this.licenseClass,
      licenseExpiry: licenseExpiry ?? this.licenseExpiry,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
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
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (licenseNumber.present) {
      map['license_number'] = Variable<String>(licenseNumber.value);
    }
    if (licenseClass.present) {
      map['license_class'] = Variable<String>(licenseClass.value);
    }
    if (licenseExpiry.present) {
      map['license_expiry'] = Variable<String>(licenseExpiry.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DriversCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('licenseNumber: $licenseNumber, ')
          ..write('licenseClass: $licenseClass, ')
          ..write('licenseExpiry: $licenseExpiry, ')
          ..write('notes: $notes, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class Expenses extends Table with TableInfo<Expenses, Expense> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Expenses(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (date(\'now\'))',
    defaultValue: const CustomExpression('date(\'now\')'),
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
    'time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _discountMeta = const VerificationMeta(
    'discount',
  );
  late final GeneratedColumn<double> discount = GeneratedColumn<double>(
    'discount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _odometerMeta = const VerificationMeta(
    'odometer',
  );
  late final GeneratedColumn<int> odometer = GeneratedColumn<int>(
    'odometer',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _locationIdMeta = const VerificationMeta(
    'locationId',
  );
  late final GeneratedColumn<int> locationId = GeneratedColumn<int>(
    'location_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _driverIdMeta = const VerificationMeta(
    'driverId',
  );
  late final GeneratedColumn<int> driverId = GeneratedColumn<int>(
    'driver_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _paymentMethodMeta = const VerificationMeta(
    'paymentMethod',
  );
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
    'payment_method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _attachmentsMeta = const VerificationMeta(
    'attachments',
  );
  late final GeneratedColumn<String> attachments = GeneratedColumn<String>(
    'attachments',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    date,
    time,
    title,
    category,
    description,
    amount,
    discount,
    odometer,
    locationId,
    driverId,
    paymentMethod,
    notes,
    attachments,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expenses';
  @override
  VerificationContext validateIntegrity(
    Insertable<Expense> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('discount')) {
      context.handle(
        _discountMeta,
        discount.isAcceptableOrUnknown(data['discount']!, _discountMeta),
      );
    }
    if (data.containsKey('odometer')) {
      context.handle(
        _odometerMeta,
        odometer.isAcceptableOrUnknown(data['odometer']!, _odometerMeta),
      );
    }
    if (data.containsKey('location_id')) {
      context.handle(
        _locationIdMeta,
        locationId.isAcceptableOrUnknown(data['location_id']!, _locationIdMeta),
      );
    }
    if (data.containsKey('driver_id')) {
      context.handle(
        _driverIdMeta,
        driverId.isAcceptableOrUnknown(data['driver_id']!, _driverIdMeta),
      );
    }
    if (data.containsKey('payment_method')) {
      context.handle(
        _paymentMethodMeta,
        paymentMethod.isAcceptableOrUnknown(
          data['payment_method']!,
          _paymentMethodMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('attachments')) {
      context.handle(
        _attachmentsMeta,
        attachments.isAcceptableOrUnknown(
          data['attachments']!,
          _attachmentsMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Expense map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Expense(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
      discount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}discount'],
      )!,
      odometer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}odometer'],
      ),
      locationId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}location_id'],
      ),
      driverId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}driver_id'],
      ),
      paymentMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_method'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      attachments: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  Expenses createAlias(String alias) {
    return Expenses(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Expense extends DataClass implements Insertable<Expense> {
  final int id;
  final int vehicleId;
  final String date;
  final String? time;
  final String? title;
  final String category;
  final String? description;
  final double amount;
  final double discount;
  final int? odometer;
  final int? locationId;
  final int? driverId;
  final String? paymentMethod;
  final String? notes;
  final String? attachments;
  final String createdAt;
  const Expense({
    required this.id,
    required this.vehicleId,
    required this.date,
    this.time,
    this.title,
    required this.category,
    this.description,
    required this.amount,
    required this.discount,
    this.odometer,
    this.locationId,
    this.driverId,
    this.paymentMethod,
    this.notes,
    this.attachments,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['date'] = Variable<String>(date);
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['amount'] = Variable<double>(amount);
    map['discount'] = Variable<double>(discount);
    if (!nullToAbsent || odometer != null) {
      map['odometer'] = Variable<int>(odometer);
    }
    if (!nullToAbsent || locationId != null) {
      map['location_id'] = Variable<int>(locationId);
    }
    if (!nullToAbsent || driverId != null) {
      map['driver_id'] = Variable<int>(driverId);
    }
    if (!nullToAbsent || paymentMethod != null) {
      map['payment_method'] = Variable<String>(paymentMethod);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || attachments != null) {
      map['attachments'] = Variable<String>(attachments);
    }
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  ExpensesCompanion toCompanion(bool nullToAbsent) {
    return ExpensesCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      date: Value(date),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      category: Value(category),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      amount: Value(amount),
      discount: Value(discount),
      odometer: odometer == null && nullToAbsent
          ? const Value.absent()
          : Value(odometer),
      locationId: locationId == null && nullToAbsent
          ? const Value.absent()
          : Value(locationId),
      driverId: driverId == null && nullToAbsent
          ? const Value.absent()
          : Value(driverId),
      paymentMethod: paymentMethod == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentMethod),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      attachments: attachments == null && nullToAbsent
          ? const Value.absent()
          : Value(attachments),
      createdAt: Value(createdAt),
    );
  }

  factory Expense.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Expense(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      date: serializer.fromJson<String>(json['date']),
      time: serializer.fromJson<String?>(json['time']),
      title: serializer.fromJson<String?>(json['title']),
      category: serializer.fromJson<String>(json['category']),
      description: serializer.fromJson<String?>(json['description']),
      amount: serializer.fromJson<double>(json['amount']),
      discount: serializer.fromJson<double>(json['discount']),
      odometer: serializer.fromJson<int?>(json['odometer']),
      locationId: serializer.fromJson<int?>(json['location_id']),
      driverId: serializer.fromJson<int?>(json['driver_id']),
      paymentMethod: serializer.fromJson<String?>(json['payment_method']),
      notes: serializer.fromJson<String?>(json['notes']),
      attachments: serializer.fromJson<String?>(json['attachments']),
      createdAt: serializer.fromJson<String>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'date': serializer.toJson<String>(date),
      'time': serializer.toJson<String?>(time),
      'title': serializer.toJson<String?>(title),
      'category': serializer.toJson<String>(category),
      'description': serializer.toJson<String?>(description),
      'amount': serializer.toJson<double>(amount),
      'discount': serializer.toJson<double>(discount),
      'odometer': serializer.toJson<int?>(odometer),
      'location_id': serializer.toJson<int?>(locationId),
      'driver_id': serializer.toJson<int?>(driverId),
      'payment_method': serializer.toJson<String?>(paymentMethod),
      'notes': serializer.toJson<String?>(notes),
      'attachments': serializer.toJson<String?>(attachments),
      'created_at': serializer.toJson<String>(createdAt),
    };
  }

  Expense copyWith({
    int? id,
    int? vehicleId,
    String? date,
    Value<String?> time = const Value.absent(),
    Value<String?> title = const Value.absent(),
    String? category,
    Value<String?> description = const Value.absent(),
    double? amount,
    double? discount,
    Value<int?> odometer = const Value.absent(),
    Value<int?> locationId = const Value.absent(),
    Value<int?> driverId = const Value.absent(),
    Value<String?> paymentMethod = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> attachments = const Value.absent(),
    String? createdAt,
  }) => Expense(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    date: date ?? this.date,
    time: time.present ? time.value : this.time,
    title: title.present ? title.value : this.title,
    category: category ?? this.category,
    description: description.present ? description.value : this.description,
    amount: amount ?? this.amount,
    discount: discount ?? this.discount,
    odometer: odometer.present ? odometer.value : this.odometer,
    locationId: locationId.present ? locationId.value : this.locationId,
    driverId: driverId.present ? driverId.value : this.driverId,
    paymentMethod: paymentMethod.present
        ? paymentMethod.value
        : this.paymentMethod,
    notes: notes.present ? notes.value : this.notes,
    attachments: attachments.present ? attachments.value : this.attachments,
    createdAt: createdAt ?? this.createdAt,
  );
  Expense copyWithCompanion(ExpensesCompanion data) {
    return Expense(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      date: data.date.present ? data.date.value : this.date,
      time: data.time.present ? data.time.value : this.time,
      title: data.title.present ? data.title.value : this.title,
      category: data.category.present ? data.category.value : this.category,
      description: data.description.present
          ? data.description.value
          : this.description,
      amount: data.amount.present ? data.amount.value : this.amount,
      discount: data.discount.present ? data.discount.value : this.discount,
      odometer: data.odometer.present ? data.odometer.value : this.odometer,
      locationId: data.locationId.present
          ? data.locationId.value
          : this.locationId,
      driverId: data.driverId.present ? data.driverId.value : this.driverId,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      notes: data.notes.present ? data.notes.value : this.notes,
      attachments: data.attachments.present
          ? data.attachments.value
          : this.attachments,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Expense(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('title: $title, ')
          ..write('category: $category, ')
          ..write('description: $description, ')
          ..write('amount: $amount, ')
          ..write('discount: $discount, ')
          ..write('odometer: $odometer, ')
          ..write('locationId: $locationId, ')
          ..write('driverId: $driverId, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('notes: $notes, ')
          ..write('attachments: $attachments, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehicleId,
    date,
    time,
    title,
    category,
    description,
    amount,
    discount,
    odometer,
    locationId,
    driverId,
    paymentMethod,
    notes,
    attachments,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Expense &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.date == this.date &&
          other.time == this.time &&
          other.title == this.title &&
          other.category == this.category &&
          other.description == this.description &&
          other.amount == this.amount &&
          other.discount == this.discount &&
          other.odometer == this.odometer &&
          other.locationId == this.locationId &&
          other.driverId == this.driverId &&
          other.paymentMethod == this.paymentMethod &&
          other.notes == this.notes &&
          other.attachments == this.attachments &&
          other.createdAt == this.createdAt);
}

class ExpensesCompanion extends UpdateCompanion<Expense> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<String> date;
  final Value<String?> time;
  final Value<String?> title;
  final Value<String> category;
  final Value<String?> description;
  final Value<double> amount;
  final Value<double> discount;
  final Value<int?> odometer;
  final Value<int?> locationId;
  final Value<int?> driverId;
  final Value<String?> paymentMethod;
  final Value<String?> notes;
  final Value<String?> attachments;
  final Value<String> createdAt;
  const ExpensesCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.title = const Value.absent(),
    this.category = const Value.absent(),
    this.description = const Value.absent(),
    this.amount = const Value.absent(),
    this.discount = const Value.absent(),
    this.odometer = const Value.absent(),
    this.locationId = const Value.absent(),
    this.driverId = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachments = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ExpensesCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.title = const Value.absent(),
    required String category,
    this.description = const Value.absent(),
    required double amount,
    this.discount = const Value.absent(),
    this.odometer = const Value.absent(),
    this.locationId = const Value.absent(),
    this.driverId = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachments = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : vehicleId = Value(vehicleId),
       category = Value(category),
       amount = Value(amount);
  static Insertable<Expense> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? date,
    Expression<String>? time,
    Expression<String>? title,
    Expression<String>? category,
    Expression<String>? description,
    Expression<double>? amount,
    Expression<double>? discount,
    Expression<int>? odometer,
    Expression<int>? locationId,
    Expression<int>? driverId,
    Expression<String>? paymentMethod,
    Expression<String>? notes,
    Expression<String>? attachments,
    Expression<String>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (date != null) 'date': date,
      if (time != null) 'time': time,
      if (title != null) 'title': title,
      if (category != null) 'category': category,
      if (description != null) 'description': description,
      if (amount != null) 'amount': amount,
      if (discount != null) 'discount': discount,
      if (odometer != null) 'odometer': odometer,
      if (locationId != null) 'location_id': locationId,
      if (driverId != null) 'driver_id': driverId,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (notes != null) 'notes': notes,
      if (attachments != null) 'attachments': attachments,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ExpensesCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<String>? date,
    Value<String?>? time,
    Value<String?>? title,
    Value<String>? category,
    Value<String?>? description,
    Value<double>? amount,
    Value<double>? discount,
    Value<int?>? odometer,
    Value<int?>? locationId,
    Value<int?>? driverId,
    Value<String?>? paymentMethod,
    Value<String?>? notes,
    Value<String?>? attachments,
    Value<String>? createdAt,
  }) {
    return ExpensesCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      date: date ?? this.date,
      time: time ?? this.time,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      discount: discount ?? this.discount,
      odometer: odometer ?? this.odometer,
      locationId: locationId ?? this.locationId,
      driverId: driverId ?? this.driverId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      attachments: attachments ?? this.attachments,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (discount.present) {
      map['discount'] = Variable<double>(discount.value);
    }
    if (odometer.present) {
      map['odometer'] = Variable<int>(odometer.value);
    }
    if (locationId.present) {
      map['location_id'] = Variable<int>(locationId.value);
    }
    if (driverId.present) {
      map['driver_id'] = Variable<int>(driverId.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (attachments.present) {
      map['attachments'] = Variable<String>(attachments.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpensesCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('title: $title, ')
          ..write('category: $category, ')
          ..write('description: $description, ')
          ..write('amount: $amount, ')
          ..write('discount: $discount, ')
          ..write('odometer: $odometer, ')
          ..write('locationId: $locationId, ')
          ..write('driverId: $driverId, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('notes: $notes, ')
          ..write('attachments: $attachments, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class ExpenseItems extends Table with TableInfo<ExpenseItems, ExpenseItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ExpenseItems(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _expenseIdMeta = const VerificationMeta(
    'expenseId',
  );
  late final GeneratedColumn<int> expenseId = GeneratedColumn<int>(
    'expense_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES expenses(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, expenseId, category, amount];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expense_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExpenseItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('expense_id')) {
      context.handle(
        _expenseIdMeta,
        expenseId.isAcceptableOrUnknown(data['expense_id']!, _expenseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_expenseIdMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {expenseId, category},
  ];
  @override
  ExpenseItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExpenseItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      expenseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expense_id'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
    );
  }

  @override
  ExpenseItems createAlias(String alias) {
    return ExpenseItems(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE (expense_id, category)'];
  @override
  bool get dontWriteConstraints => true;
}

class ExpenseItem extends DataClass implements Insertable<ExpenseItem> {
  final int id;
  final int expenseId;
  final String category;
  final double amount;
  const ExpenseItem({
    required this.id,
    required this.expenseId,
    required this.category,
    required this.amount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['expense_id'] = Variable<int>(expenseId);
    map['category'] = Variable<String>(category);
    map['amount'] = Variable<double>(amount);
    return map;
  }

  ExpenseItemsCompanion toCompanion(bool nullToAbsent) {
    return ExpenseItemsCompanion(
      id: Value(id),
      expenseId: Value(expenseId),
      category: Value(category),
      amount: Value(amount),
    );
  }

  factory ExpenseItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExpenseItem(
      id: serializer.fromJson<int>(json['id']),
      expenseId: serializer.fromJson<int>(json['expense_id']),
      category: serializer.fromJson<String>(json['category']),
      amount: serializer.fromJson<double>(json['amount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'expense_id': serializer.toJson<int>(expenseId),
      'category': serializer.toJson<String>(category),
      'amount': serializer.toJson<double>(amount),
    };
  }

  ExpenseItem copyWith({
    int? id,
    int? expenseId,
    String? category,
    double? amount,
  }) => ExpenseItem(
    id: id ?? this.id,
    expenseId: expenseId ?? this.expenseId,
    category: category ?? this.category,
    amount: amount ?? this.amount,
  );
  ExpenseItem copyWithCompanion(ExpenseItemsCompanion data) {
    return ExpenseItem(
      id: data.id.present ? data.id.value : this.id,
      expenseId: data.expenseId.present ? data.expenseId.value : this.expenseId,
      category: data.category.present ? data.category.value : this.category,
      amount: data.amount.present ? data.amount.value : this.amount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExpenseItem(')
          ..write('id: $id, ')
          ..write('expenseId: $expenseId, ')
          ..write('category: $category, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, expenseId, category, amount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExpenseItem &&
          other.id == this.id &&
          other.expenseId == this.expenseId &&
          other.category == this.category &&
          other.amount == this.amount);
}

class ExpenseItemsCompanion extends UpdateCompanion<ExpenseItem> {
  final Value<int> id;
  final Value<int> expenseId;
  final Value<String> category;
  final Value<double> amount;
  const ExpenseItemsCompanion({
    this.id = const Value.absent(),
    this.expenseId = const Value.absent(),
    this.category = const Value.absent(),
    this.amount = const Value.absent(),
  });
  ExpenseItemsCompanion.insert({
    this.id = const Value.absent(),
    required int expenseId,
    required String category,
    this.amount = const Value.absent(),
  }) : expenseId = Value(expenseId),
       category = Value(category);
  static Insertable<ExpenseItem> custom({
    Expression<int>? id,
    Expression<int>? expenseId,
    Expression<String>? category,
    Expression<double>? amount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (expenseId != null) 'expense_id': expenseId,
      if (category != null) 'category': category,
      if (amount != null) 'amount': amount,
    });
  }

  ExpenseItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? expenseId,
    Value<String>? category,
    Value<double>? amount,
  }) {
    return ExpenseItemsCompanion(
      id: id ?? this.id,
      expenseId: expenseId ?? this.expenseId,
      category: category ?? this.category,
      amount: amount ?? this.amount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (expenseId.present) {
      map['expense_id'] = Variable<int>(expenseId.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpenseItemsCompanion(')
          ..write('id: $id, ')
          ..write('expenseId: $expenseId, ')
          ..write('category: $category, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }
}

class FuelLogs extends Table with TableInfo<FuelLogs, FuelLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  FuelLogs(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (date(\'now\'))',
    defaultValue: const CustomExpression('date(\'now\')'),
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
    'time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _odometerMeta = const VerificationMeta(
    'odometer',
  );
  late final GeneratedColumn<int> odometer = GeneratedColumn<int>(
    'odometer',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _fuelTypeMeta = const VerificationMeta(
    'fuelType',
  );
  late final GeneratedColumn<String> fuelType = GeneratedColumn<String>(
    'fuel_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _litersMeta = const VerificationMeta('liters');
  late final GeneratedColumn<double> liters = GeneratedColumn<double>(
    'liters',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _costMeta = const VerificationMeta('cost');
  late final GeneratedColumn<double> cost = GeneratedColumn<double>(
    'cost',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _pricePerLiterMeta = const VerificationMeta(
    'pricePerLiter',
  );
  late final GeneratedColumn<double> pricePerLiter = GeneratedColumn<double>(
    'price_per_liter',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _fullTankMeta = const VerificationMeta(
    'fullTank',
  );
  late final GeneratedColumn<int> fullTank = GeneratedColumn<int>(
    'full_tank',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _stationMeta = const VerificationMeta(
    'station',
  );
  late final GeneratedColumn<String> station = GeneratedColumn<String>(
    'station',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _chargingKwhMeta = const VerificationMeta(
    'chargingKwh',
  );
  late final GeneratedColumn<double> chargingKwh = GeneratedColumn<double>(
    'charging_kwh',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _chargingSpeedKwMeta = const VerificationMeta(
    'chargingSpeedKw',
  );
  late final GeneratedColumn<double> chargingSpeedKw = GeneratedColumn<double>(
    'charging_speed_kw',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _chargingDurationMinMeta =
      const VerificationMeta('chargingDurationMin');
  late final GeneratedColumn<int> chargingDurationMin = GeneratedColumn<int>(
    'charging_duration_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _chargingTypeMeta = const VerificationMeta(
    'chargingType',
  );
  late final GeneratedColumn<String> chargingType = GeneratedColumn<String>(
    'charging_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _chargingStationMeta = const VerificationMeta(
    'chargingStation',
  );
  late final GeneratedColumn<String> chargingStation = GeneratedColumn<String>(
    'charging_station',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _chargingNetworkMeta = const VerificationMeta(
    'chargingNetwork',
  );
  late final GeneratedColumn<String> chargingNetwork = GeneratedColumn<String>(
    'charging_network',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _chargingCostPerKwhMeta =
      const VerificationMeta('chargingCostPerKwh');
  late final GeneratedColumn<double> chargingCostPerKwh =
      GeneratedColumn<double>(
        'charging_cost_per_kwh',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _chargingLocationMeta = const VerificationMeta(
    'chargingLocation',
  );
  late final GeneratedColumn<String> chargingLocation = GeneratedColumn<String>(
    'charging_location',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _batteryCapacityKwhMeta =
      const VerificationMeta('batteryCapacityKwh');
  late final GeneratedColumn<double> batteryCapacityKwh =
      GeneratedColumn<double>(
        'battery_capacity_kwh',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _attachmentsMeta = const VerificationMeta(
    'attachments',
  );
  late final GeneratedColumn<String> attachments = GeneratedColumn<String>(
    'attachments',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _fillUnitAtWriteMeta = const VerificationMeta(
    'fillUnitAtWrite',
  );
  late final GeneratedColumn<String> fillUnitAtWrite = GeneratedColumn<String>(
    'fill_unit_at_write',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _conversionVersionMeta = const VerificationMeta(
    'conversionVersion',
  );
  late final GeneratedColumn<int> conversionVersion = GeneratedColumn<int>(
    'conversion_version',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    date,
    time,
    odometer,
    fuelType,
    liters,
    cost,
    pricePerLiter,
    fullTank,
    station,
    notes,
    chargingKwh,
    chargingSpeedKw,
    chargingDurationMin,
    chargingType,
    chargingStation,
    chargingNetwork,
    chargingCostPerKwh,
    chargingLocation,
    batteryCapacityKwh,
    createdAt,
    attachments,
    fillUnitAtWrite,
    conversionVersion,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fuel_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<FuelLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    }
    if (data.containsKey('odometer')) {
      context.handle(
        _odometerMeta,
        odometer.isAcceptableOrUnknown(data['odometer']!, _odometerMeta),
      );
    }
    if (data.containsKey('fuel_type')) {
      context.handle(
        _fuelTypeMeta,
        fuelType.isAcceptableOrUnknown(data['fuel_type']!, _fuelTypeMeta),
      );
    }
    if (data.containsKey('liters')) {
      context.handle(
        _litersMeta,
        liters.isAcceptableOrUnknown(data['liters']!, _litersMeta),
      );
    } else if (isInserting) {
      context.missing(_litersMeta);
    }
    if (data.containsKey('cost')) {
      context.handle(
        _costMeta,
        cost.isAcceptableOrUnknown(data['cost']!, _costMeta),
      );
    } else if (isInserting) {
      context.missing(_costMeta);
    }
    if (data.containsKey('price_per_liter')) {
      context.handle(
        _pricePerLiterMeta,
        pricePerLiter.isAcceptableOrUnknown(
          data['price_per_liter']!,
          _pricePerLiterMeta,
        ),
      );
    }
    if (data.containsKey('full_tank')) {
      context.handle(
        _fullTankMeta,
        fullTank.isAcceptableOrUnknown(data['full_tank']!, _fullTankMeta),
      );
    }
    if (data.containsKey('station')) {
      context.handle(
        _stationMeta,
        station.isAcceptableOrUnknown(data['station']!, _stationMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('charging_kwh')) {
      context.handle(
        _chargingKwhMeta,
        chargingKwh.isAcceptableOrUnknown(
          data['charging_kwh']!,
          _chargingKwhMeta,
        ),
      );
    }
    if (data.containsKey('charging_speed_kw')) {
      context.handle(
        _chargingSpeedKwMeta,
        chargingSpeedKw.isAcceptableOrUnknown(
          data['charging_speed_kw']!,
          _chargingSpeedKwMeta,
        ),
      );
    }
    if (data.containsKey('charging_duration_min')) {
      context.handle(
        _chargingDurationMinMeta,
        chargingDurationMin.isAcceptableOrUnknown(
          data['charging_duration_min']!,
          _chargingDurationMinMeta,
        ),
      );
    }
    if (data.containsKey('charging_type')) {
      context.handle(
        _chargingTypeMeta,
        chargingType.isAcceptableOrUnknown(
          data['charging_type']!,
          _chargingTypeMeta,
        ),
      );
    }
    if (data.containsKey('charging_station')) {
      context.handle(
        _chargingStationMeta,
        chargingStation.isAcceptableOrUnknown(
          data['charging_station']!,
          _chargingStationMeta,
        ),
      );
    }
    if (data.containsKey('charging_network')) {
      context.handle(
        _chargingNetworkMeta,
        chargingNetwork.isAcceptableOrUnknown(
          data['charging_network']!,
          _chargingNetworkMeta,
        ),
      );
    }
    if (data.containsKey('charging_cost_per_kwh')) {
      context.handle(
        _chargingCostPerKwhMeta,
        chargingCostPerKwh.isAcceptableOrUnknown(
          data['charging_cost_per_kwh']!,
          _chargingCostPerKwhMeta,
        ),
      );
    }
    if (data.containsKey('charging_location')) {
      context.handle(
        _chargingLocationMeta,
        chargingLocation.isAcceptableOrUnknown(
          data['charging_location']!,
          _chargingLocationMeta,
        ),
      );
    }
    if (data.containsKey('battery_capacity_kwh')) {
      context.handle(
        _batteryCapacityKwhMeta,
        batteryCapacityKwh.isAcceptableOrUnknown(
          data['battery_capacity_kwh']!,
          _batteryCapacityKwhMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('attachments')) {
      context.handle(
        _attachmentsMeta,
        attachments.isAcceptableOrUnknown(
          data['attachments']!,
          _attachmentsMeta,
        ),
      );
    }
    if (data.containsKey('fill_unit_at_write')) {
      context.handle(
        _fillUnitAtWriteMeta,
        fillUnitAtWrite.isAcceptableOrUnknown(
          data['fill_unit_at_write']!,
          _fillUnitAtWriteMeta,
        ),
      );
    }
    if (data.containsKey('conversion_version')) {
      context.handle(
        _conversionVersionMeta,
        conversionVersion.isAcceptableOrUnknown(
          data['conversion_version']!,
          _conversionVersionMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FuelLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FuelLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time'],
      ),
      odometer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}odometer'],
      ),
      fuelType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fuel_type'],
      ),
      liters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}liters'],
      )!,
      cost: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}cost'],
      )!,
      pricePerLiter: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}price_per_liter'],
      ),
      fullTank: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}full_tank'],
      )!,
      station: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}station'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      chargingKwh: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}charging_kwh'],
      ),
      chargingSpeedKw: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}charging_speed_kw'],
      ),
      chargingDurationMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}charging_duration_min'],
      ),
      chargingType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}charging_type'],
      ),
      chargingStation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}charging_station'],
      ),
      chargingNetwork: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}charging_network'],
      ),
      chargingCostPerKwh: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}charging_cost_per_kwh'],
      ),
      chargingLocation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}charging_location'],
      ),
      batteryCapacityKwh: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}battery_capacity_kwh'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      attachments: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments'],
      ),
      fillUnitAtWrite: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fill_unit_at_write'],
      ),
      conversionVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}conversion_version'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  FuelLogs createAlias(String alias) {
    return FuelLogs(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class FuelLog extends DataClass implements Insertable<FuelLog> {
  final int id;
  final int vehicleId;
  final String date;
  final String? time;
  final int? odometer;
  final String? fuelType;
  final double liters;
  final double cost;
  final double? pricePerLiter;
  final int fullTank;
  final String? station;
  final String? notes;
  final double? chargingKwh;
  final double? chargingSpeedKw;
  final int? chargingDurationMin;
  final String? chargingType;
  final String? chargingStation;
  final String? chargingNetwork;
  final double? chargingCostPerKwh;
  final String? chargingLocation;
  final double? batteryCapacityKwh;
  final String createdAt;
  final String? attachments;
  final String? fillUnitAtWrite;
  final int? conversionVersion;
  final String? updatedAt;
  const FuelLog({
    required this.id,
    required this.vehicleId,
    required this.date,
    this.time,
    this.odometer,
    this.fuelType,
    required this.liters,
    required this.cost,
    this.pricePerLiter,
    required this.fullTank,
    this.station,
    this.notes,
    this.chargingKwh,
    this.chargingSpeedKw,
    this.chargingDurationMin,
    this.chargingType,
    this.chargingStation,
    this.chargingNetwork,
    this.chargingCostPerKwh,
    this.chargingLocation,
    this.batteryCapacityKwh,
    required this.createdAt,
    this.attachments,
    this.fillUnitAtWrite,
    this.conversionVersion,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['date'] = Variable<String>(date);
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    if (!nullToAbsent || odometer != null) {
      map['odometer'] = Variable<int>(odometer);
    }
    if (!nullToAbsent || fuelType != null) {
      map['fuel_type'] = Variable<String>(fuelType);
    }
    map['liters'] = Variable<double>(liters);
    map['cost'] = Variable<double>(cost);
    if (!nullToAbsent || pricePerLiter != null) {
      map['price_per_liter'] = Variable<double>(pricePerLiter);
    }
    map['full_tank'] = Variable<int>(fullTank);
    if (!nullToAbsent || station != null) {
      map['station'] = Variable<String>(station);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || chargingKwh != null) {
      map['charging_kwh'] = Variable<double>(chargingKwh);
    }
    if (!nullToAbsent || chargingSpeedKw != null) {
      map['charging_speed_kw'] = Variable<double>(chargingSpeedKw);
    }
    if (!nullToAbsent || chargingDurationMin != null) {
      map['charging_duration_min'] = Variable<int>(chargingDurationMin);
    }
    if (!nullToAbsent || chargingType != null) {
      map['charging_type'] = Variable<String>(chargingType);
    }
    if (!nullToAbsent || chargingStation != null) {
      map['charging_station'] = Variable<String>(chargingStation);
    }
    if (!nullToAbsent || chargingNetwork != null) {
      map['charging_network'] = Variable<String>(chargingNetwork);
    }
    if (!nullToAbsent || chargingCostPerKwh != null) {
      map['charging_cost_per_kwh'] = Variable<double>(chargingCostPerKwh);
    }
    if (!nullToAbsent || chargingLocation != null) {
      map['charging_location'] = Variable<String>(chargingLocation);
    }
    if (!nullToAbsent || batteryCapacityKwh != null) {
      map['battery_capacity_kwh'] = Variable<double>(batteryCapacityKwh);
    }
    map['created_at'] = Variable<String>(createdAt);
    if (!nullToAbsent || attachments != null) {
      map['attachments'] = Variable<String>(attachments);
    }
    if (!nullToAbsent || fillUnitAtWrite != null) {
      map['fill_unit_at_write'] = Variable<String>(fillUnitAtWrite);
    }
    if (!nullToAbsent || conversionVersion != null) {
      map['conversion_version'] = Variable<int>(conversionVersion);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<String>(updatedAt);
    }
    return map;
  }

  FuelLogsCompanion toCompanion(bool nullToAbsent) {
    return FuelLogsCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      date: Value(date),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      odometer: odometer == null && nullToAbsent
          ? const Value.absent()
          : Value(odometer),
      fuelType: fuelType == null && nullToAbsent
          ? const Value.absent()
          : Value(fuelType),
      liters: Value(liters),
      cost: Value(cost),
      pricePerLiter: pricePerLiter == null && nullToAbsent
          ? const Value.absent()
          : Value(pricePerLiter),
      fullTank: Value(fullTank),
      station: station == null && nullToAbsent
          ? const Value.absent()
          : Value(station),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      chargingKwh: chargingKwh == null && nullToAbsent
          ? const Value.absent()
          : Value(chargingKwh),
      chargingSpeedKw: chargingSpeedKw == null && nullToAbsent
          ? const Value.absent()
          : Value(chargingSpeedKw),
      chargingDurationMin: chargingDurationMin == null && nullToAbsent
          ? const Value.absent()
          : Value(chargingDurationMin),
      chargingType: chargingType == null && nullToAbsent
          ? const Value.absent()
          : Value(chargingType),
      chargingStation: chargingStation == null && nullToAbsent
          ? const Value.absent()
          : Value(chargingStation),
      chargingNetwork: chargingNetwork == null && nullToAbsent
          ? const Value.absent()
          : Value(chargingNetwork),
      chargingCostPerKwh: chargingCostPerKwh == null && nullToAbsent
          ? const Value.absent()
          : Value(chargingCostPerKwh),
      chargingLocation: chargingLocation == null && nullToAbsent
          ? const Value.absent()
          : Value(chargingLocation),
      batteryCapacityKwh: batteryCapacityKwh == null && nullToAbsent
          ? const Value.absent()
          : Value(batteryCapacityKwh),
      createdAt: Value(createdAt),
      attachments: attachments == null && nullToAbsent
          ? const Value.absent()
          : Value(attachments),
      fillUnitAtWrite: fillUnitAtWrite == null && nullToAbsent
          ? const Value.absent()
          : Value(fillUnitAtWrite),
      conversionVersion: conversionVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(conversionVersion),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory FuelLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FuelLog(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      date: serializer.fromJson<String>(json['date']),
      time: serializer.fromJson<String?>(json['time']),
      odometer: serializer.fromJson<int?>(json['odometer']),
      fuelType: serializer.fromJson<String?>(json['fuel_type']),
      liters: serializer.fromJson<double>(json['liters']),
      cost: serializer.fromJson<double>(json['cost']),
      pricePerLiter: serializer.fromJson<double?>(json['price_per_liter']),
      fullTank: serializer.fromJson<int>(json['full_tank']),
      station: serializer.fromJson<String?>(json['station']),
      notes: serializer.fromJson<String?>(json['notes']),
      chargingKwh: serializer.fromJson<double?>(json['charging_kwh']),
      chargingSpeedKw: serializer.fromJson<double?>(json['charging_speed_kw']),
      chargingDurationMin: serializer.fromJson<int?>(
        json['charging_duration_min'],
      ),
      chargingType: serializer.fromJson<String?>(json['charging_type']),
      chargingStation: serializer.fromJson<String?>(json['charging_station']),
      chargingNetwork: serializer.fromJson<String?>(json['charging_network']),
      chargingCostPerKwh: serializer.fromJson<double?>(
        json['charging_cost_per_kwh'],
      ),
      chargingLocation: serializer.fromJson<String?>(json['charging_location']),
      batteryCapacityKwh: serializer.fromJson<double?>(
        json['battery_capacity_kwh'],
      ),
      createdAt: serializer.fromJson<String>(json['created_at']),
      attachments: serializer.fromJson<String?>(json['attachments']),
      fillUnitAtWrite: serializer.fromJson<String?>(json['fill_unit_at_write']),
      conversionVersion: serializer.fromJson<int?>(json['conversion_version']),
      updatedAt: serializer.fromJson<String?>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'date': serializer.toJson<String>(date),
      'time': serializer.toJson<String?>(time),
      'odometer': serializer.toJson<int?>(odometer),
      'fuel_type': serializer.toJson<String?>(fuelType),
      'liters': serializer.toJson<double>(liters),
      'cost': serializer.toJson<double>(cost),
      'price_per_liter': serializer.toJson<double?>(pricePerLiter),
      'full_tank': serializer.toJson<int>(fullTank),
      'station': serializer.toJson<String?>(station),
      'notes': serializer.toJson<String?>(notes),
      'charging_kwh': serializer.toJson<double?>(chargingKwh),
      'charging_speed_kw': serializer.toJson<double?>(chargingSpeedKw),
      'charging_duration_min': serializer.toJson<int?>(chargingDurationMin),
      'charging_type': serializer.toJson<String?>(chargingType),
      'charging_station': serializer.toJson<String?>(chargingStation),
      'charging_network': serializer.toJson<String?>(chargingNetwork),
      'charging_cost_per_kwh': serializer.toJson<double?>(chargingCostPerKwh),
      'charging_location': serializer.toJson<String?>(chargingLocation),
      'battery_capacity_kwh': serializer.toJson<double?>(batteryCapacityKwh),
      'created_at': serializer.toJson<String>(createdAt),
      'attachments': serializer.toJson<String?>(attachments),
      'fill_unit_at_write': serializer.toJson<String?>(fillUnitAtWrite),
      'conversion_version': serializer.toJson<int?>(conversionVersion),
      'updated_at': serializer.toJson<String?>(updatedAt),
    };
  }

  FuelLog copyWith({
    int? id,
    int? vehicleId,
    String? date,
    Value<String?> time = const Value.absent(),
    Value<int?> odometer = const Value.absent(),
    Value<String?> fuelType = const Value.absent(),
    double? liters,
    double? cost,
    Value<double?> pricePerLiter = const Value.absent(),
    int? fullTank,
    Value<String?> station = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<double?> chargingKwh = const Value.absent(),
    Value<double?> chargingSpeedKw = const Value.absent(),
    Value<int?> chargingDurationMin = const Value.absent(),
    Value<String?> chargingType = const Value.absent(),
    Value<String?> chargingStation = const Value.absent(),
    Value<String?> chargingNetwork = const Value.absent(),
    Value<double?> chargingCostPerKwh = const Value.absent(),
    Value<String?> chargingLocation = const Value.absent(),
    Value<double?> batteryCapacityKwh = const Value.absent(),
    String? createdAt,
    Value<String?> attachments = const Value.absent(),
    Value<String?> fillUnitAtWrite = const Value.absent(),
    Value<int?> conversionVersion = const Value.absent(),
    Value<String?> updatedAt = const Value.absent(),
  }) => FuelLog(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    date: date ?? this.date,
    time: time.present ? time.value : this.time,
    odometer: odometer.present ? odometer.value : this.odometer,
    fuelType: fuelType.present ? fuelType.value : this.fuelType,
    liters: liters ?? this.liters,
    cost: cost ?? this.cost,
    pricePerLiter: pricePerLiter.present
        ? pricePerLiter.value
        : this.pricePerLiter,
    fullTank: fullTank ?? this.fullTank,
    station: station.present ? station.value : this.station,
    notes: notes.present ? notes.value : this.notes,
    chargingKwh: chargingKwh.present ? chargingKwh.value : this.chargingKwh,
    chargingSpeedKw: chargingSpeedKw.present
        ? chargingSpeedKw.value
        : this.chargingSpeedKw,
    chargingDurationMin: chargingDurationMin.present
        ? chargingDurationMin.value
        : this.chargingDurationMin,
    chargingType: chargingType.present ? chargingType.value : this.chargingType,
    chargingStation: chargingStation.present
        ? chargingStation.value
        : this.chargingStation,
    chargingNetwork: chargingNetwork.present
        ? chargingNetwork.value
        : this.chargingNetwork,
    chargingCostPerKwh: chargingCostPerKwh.present
        ? chargingCostPerKwh.value
        : this.chargingCostPerKwh,
    chargingLocation: chargingLocation.present
        ? chargingLocation.value
        : this.chargingLocation,
    batteryCapacityKwh: batteryCapacityKwh.present
        ? batteryCapacityKwh.value
        : this.batteryCapacityKwh,
    createdAt: createdAt ?? this.createdAt,
    attachments: attachments.present ? attachments.value : this.attachments,
    fillUnitAtWrite: fillUnitAtWrite.present
        ? fillUnitAtWrite.value
        : this.fillUnitAtWrite,
    conversionVersion: conversionVersion.present
        ? conversionVersion.value
        : this.conversionVersion,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  FuelLog copyWithCompanion(FuelLogsCompanion data) {
    return FuelLog(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      date: data.date.present ? data.date.value : this.date,
      time: data.time.present ? data.time.value : this.time,
      odometer: data.odometer.present ? data.odometer.value : this.odometer,
      fuelType: data.fuelType.present ? data.fuelType.value : this.fuelType,
      liters: data.liters.present ? data.liters.value : this.liters,
      cost: data.cost.present ? data.cost.value : this.cost,
      pricePerLiter: data.pricePerLiter.present
          ? data.pricePerLiter.value
          : this.pricePerLiter,
      fullTank: data.fullTank.present ? data.fullTank.value : this.fullTank,
      station: data.station.present ? data.station.value : this.station,
      notes: data.notes.present ? data.notes.value : this.notes,
      chargingKwh: data.chargingKwh.present
          ? data.chargingKwh.value
          : this.chargingKwh,
      chargingSpeedKw: data.chargingSpeedKw.present
          ? data.chargingSpeedKw.value
          : this.chargingSpeedKw,
      chargingDurationMin: data.chargingDurationMin.present
          ? data.chargingDurationMin.value
          : this.chargingDurationMin,
      chargingType: data.chargingType.present
          ? data.chargingType.value
          : this.chargingType,
      chargingStation: data.chargingStation.present
          ? data.chargingStation.value
          : this.chargingStation,
      chargingNetwork: data.chargingNetwork.present
          ? data.chargingNetwork.value
          : this.chargingNetwork,
      chargingCostPerKwh: data.chargingCostPerKwh.present
          ? data.chargingCostPerKwh.value
          : this.chargingCostPerKwh,
      chargingLocation: data.chargingLocation.present
          ? data.chargingLocation.value
          : this.chargingLocation,
      batteryCapacityKwh: data.batteryCapacityKwh.present
          ? data.batteryCapacityKwh.value
          : this.batteryCapacityKwh,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      attachments: data.attachments.present
          ? data.attachments.value
          : this.attachments,
      fillUnitAtWrite: data.fillUnitAtWrite.present
          ? data.fillUnitAtWrite.value
          : this.fillUnitAtWrite,
      conversionVersion: data.conversionVersion.present
          ? data.conversionVersion.value
          : this.conversionVersion,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FuelLog(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('odometer: $odometer, ')
          ..write('fuelType: $fuelType, ')
          ..write('liters: $liters, ')
          ..write('cost: $cost, ')
          ..write('pricePerLiter: $pricePerLiter, ')
          ..write('fullTank: $fullTank, ')
          ..write('station: $station, ')
          ..write('notes: $notes, ')
          ..write('chargingKwh: $chargingKwh, ')
          ..write('chargingSpeedKw: $chargingSpeedKw, ')
          ..write('chargingDurationMin: $chargingDurationMin, ')
          ..write('chargingType: $chargingType, ')
          ..write('chargingStation: $chargingStation, ')
          ..write('chargingNetwork: $chargingNetwork, ')
          ..write('chargingCostPerKwh: $chargingCostPerKwh, ')
          ..write('chargingLocation: $chargingLocation, ')
          ..write('batteryCapacityKwh: $batteryCapacityKwh, ')
          ..write('createdAt: $createdAt, ')
          ..write('attachments: $attachments, ')
          ..write('fillUnitAtWrite: $fillUnitAtWrite, ')
          ..write('conversionVersion: $conversionVersion, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    vehicleId,
    date,
    time,
    odometer,
    fuelType,
    liters,
    cost,
    pricePerLiter,
    fullTank,
    station,
    notes,
    chargingKwh,
    chargingSpeedKw,
    chargingDurationMin,
    chargingType,
    chargingStation,
    chargingNetwork,
    chargingCostPerKwh,
    chargingLocation,
    batteryCapacityKwh,
    createdAt,
    attachments,
    fillUnitAtWrite,
    conversionVersion,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FuelLog &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.date == this.date &&
          other.time == this.time &&
          other.odometer == this.odometer &&
          other.fuelType == this.fuelType &&
          other.liters == this.liters &&
          other.cost == this.cost &&
          other.pricePerLiter == this.pricePerLiter &&
          other.fullTank == this.fullTank &&
          other.station == this.station &&
          other.notes == this.notes &&
          other.chargingKwh == this.chargingKwh &&
          other.chargingSpeedKw == this.chargingSpeedKw &&
          other.chargingDurationMin == this.chargingDurationMin &&
          other.chargingType == this.chargingType &&
          other.chargingStation == this.chargingStation &&
          other.chargingNetwork == this.chargingNetwork &&
          other.chargingCostPerKwh == this.chargingCostPerKwh &&
          other.chargingLocation == this.chargingLocation &&
          other.batteryCapacityKwh == this.batteryCapacityKwh &&
          other.createdAt == this.createdAt &&
          other.attachments == this.attachments &&
          other.fillUnitAtWrite == this.fillUnitAtWrite &&
          other.conversionVersion == this.conversionVersion &&
          other.updatedAt == this.updatedAt);
}

class FuelLogsCompanion extends UpdateCompanion<FuelLog> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<String> date;
  final Value<String?> time;
  final Value<int?> odometer;
  final Value<String?> fuelType;
  final Value<double> liters;
  final Value<double> cost;
  final Value<double?> pricePerLiter;
  final Value<int> fullTank;
  final Value<String?> station;
  final Value<String?> notes;
  final Value<double?> chargingKwh;
  final Value<double?> chargingSpeedKw;
  final Value<int?> chargingDurationMin;
  final Value<String?> chargingType;
  final Value<String?> chargingStation;
  final Value<String?> chargingNetwork;
  final Value<double?> chargingCostPerKwh;
  final Value<String?> chargingLocation;
  final Value<double?> batteryCapacityKwh;
  final Value<String> createdAt;
  final Value<String?> attachments;
  final Value<String?> fillUnitAtWrite;
  final Value<int?> conversionVersion;
  final Value<String?> updatedAt;
  const FuelLogsCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.odometer = const Value.absent(),
    this.fuelType = const Value.absent(),
    this.liters = const Value.absent(),
    this.cost = const Value.absent(),
    this.pricePerLiter = const Value.absent(),
    this.fullTank = const Value.absent(),
    this.station = const Value.absent(),
    this.notes = const Value.absent(),
    this.chargingKwh = const Value.absent(),
    this.chargingSpeedKw = const Value.absent(),
    this.chargingDurationMin = const Value.absent(),
    this.chargingType = const Value.absent(),
    this.chargingStation = const Value.absent(),
    this.chargingNetwork = const Value.absent(),
    this.chargingCostPerKwh = const Value.absent(),
    this.chargingLocation = const Value.absent(),
    this.batteryCapacityKwh = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attachments = const Value.absent(),
    this.fillUnitAtWrite = const Value.absent(),
    this.conversionVersion = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  FuelLogsCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.odometer = const Value.absent(),
    this.fuelType = const Value.absent(),
    required double liters,
    required double cost,
    this.pricePerLiter = const Value.absent(),
    this.fullTank = const Value.absent(),
    this.station = const Value.absent(),
    this.notes = const Value.absent(),
    this.chargingKwh = const Value.absent(),
    this.chargingSpeedKw = const Value.absent(),
    this.chargingDurationMin = const Value.absent(),
    this.chargingType = const Value.absent(),
    this.chargingStation = const Value.absent(),
    this.chargingNetwork = const Value.absent(),
    this.chargingCostPerKwh = const Value.absent(),
    this.chargingLocation = const Value.absent(),
    this.batteryCapacityKwh = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attachments = const Value.absent(),
    this.fillUnitAtWrite = const Value.absent(),
    this.conversionVersion = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : vehicleId = Value(vehicleId),
       liters = Value(liters),
       cost = Value(cost);
  static Insertable<FuelLog> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? date,
    Expression<String>? time,
    Expression<int>? odometer,
    Expression<String>? fuelType,
    Expression<double>? liters,
    Expression<double>? cost,
    Expression<double>? pricePerLiter,
    Expression<int>? fullTank,
    Expression<String>? station,
    Expression<String>? notes,
    Expression<double>? chargingKwh,
    Expression<double>? chargingSpeedKw,
    Expression<int>? chargingDurationMin,
    Expression<String>? chargingType,
    Expression<String>? chargingStation,
    Expression<String>? chargingNetwork,
    Expression<double>? chargingCostPerKwh,
    Expression<String>? chargingLocation,
    Expression<double>? batteryCapacityKwh,
    Expression<String>? createdAt,
    Expression<String>? attachments,
    Expression<String>? fillUnitAtWrite,
    Expression<int>? conversionVersion,
    Expression<String>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (date != null) 'date': date,
      if (time != null) 'time': time,
      if (odometer != null) 'odometer': odometer,
      if (fuelType != null) 'fuel_type': fuelType,
      if (liters != null) 'liters': liters,
      if (cost != null) 'cost': cost,
      if (pricePerLiter != null) 'price_per_liter': pricePerLiter,
      if (fullTank != null) 'full_tank': fullTank,
      if (station != null) 'station': station,
      if (notes != null) 'notes': notes,
      if (chargingKwh != null) 'charging_kwh': chargingKwh,
      if (chargingSpeedKw != null) 'charging_speed_kw': chargingSpeedKw,
      if (chargingDurationMin != null)
        'charging_duration_min': chargingDurationMin,
      if (chargingType != null) 'charging_type': chargingType,
      if (chargingStation != null) 'charging_station': chargingStation,
      if (chargingNetwork != null) 'charging_network': chargingNetwork,
      if (chargingCostPerKwh != null)
        'charging_cost_per_kwh': chargingCostPerKwh,
      if (chargingLocation != null) 'charging_location': chargingLocation,
      if (batteryCapacityKwh != null)
        'battery_capacity_kwh': batteryCapacityKwh,
      if (createdAt != null) 'created_at': createdAt,
      if (attachments != null) 'attachments': attachments,
      if (fillUnitAtWrite != null) 'fill_unit_at_write': fillUnitAtWrite,
      if (conversionVersion != null) 'conversion_version': conversionVersion,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  FuelLogsCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<String>? date,
    Value<String?>? time,
    Value<int?>? odometer,
    Value<String?>? fuelType,
    Value<double>? liters,
    Value<double>? cost,
    Value<double?>? pricePerLiter,
    Value<int>? fullTank,
    Value<String?>? station,
    Value<String?>? notes,
    Value<double?>? chargingKwh,
    Value<double?>? chargingSpeedKw,
    Value<int?>? chargingDurationMin,
    Value<String?>? chargingType,
    Value<String?>? chargingStation,
    Value<String?>? chargingNetwork,
    Value<double?>? chargingCostPerKwh,
    Value<String?>? chargingLocation,
    Value<double?>? batteryCapacityKwh,
    Value<String>? createdAt,
    Value<String?>? attachments,
    Value<String?>? fillUnitAtWrite,
    Value<int?>? conversionVersion,
    Value<String?>? updatedAt,
  }) {
    return FuelLogsCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      date: date ?? this.date,
      time: time ?? this.time,
      odometer: odometer ?? this.odometer,
      fuelType: fuelType ?? this.fuelType,
      liters: liters ?? this.liters,
      cost: cost ?? this.cost,
      pricePerLiter: pricePerLiter ?? this.pricePerLiter,
      fullTank: fullTank ?? this.fullTank,
      station: station ?? this.station,
      notes: notes ?? this.notes,
      chargingKwh: chargingKwh ?? this.chargingKwh,
      chargingSpeedKw: chargingSpeedKw ?? this.chargingSpeedKw,
      chargingDurationMin: chargingDurationMin ?? this.chargingDurationMin,
      chargingType: chargingType ?? this.chargingType,
      chargingStation: chargingStation ?? this.chargingStation,
      chargingNetwork: chargingNetwork ?? this.chargingNetwork,
      chargingCostPerKwh: chargingCostPerKwh ?? this.chargingCostPerKwh,
      chargingLocation: chargingLocation ?? this.chargingLocation,
      batteryCapacityKwh: batteryCapacityKwh ?? this.batteryCapacityKwh,
      createdAt: createdAt ?? this.createdAt,
      attachments: attachments ?? this.attachments,
      fillUnitAtWrite: fillUnitAtWrite ?? this.fillUnitAtWrite,
      conversionVersion: conversionVersion ?? this.conversionVersion,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (odometer.present) {
      map['odometer'] = Variable<int>(odometer.value);
    }
    if (fuelType.present) {
      map['fuel_type'] = Variable<String>(fuelType.value);
    }
    if (liters.present) {
      map['liters'] = Variable<double>(liters.value);
    }
    if (cost.present) {
      map['cost'] = Variable<double>(cost.value);
    }
    if (pricePerLiter.present) {
      map['price_per_liter'] = Variable<double>(pricePerLiter.value);
    }
    if (fullTank.present) {
      map['full_tank'] = Variable<int>(fullTank.value);
    }
    if (station.present) {
      map['station'] = Variable<String>(station.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (chargingKwh.present) {
      map['charging_kwh'] = Variable<double>(chargingKwh.value);
    }
    if (chargingSpeedKw.present) {
      map['charging_speed_kw'] = Variable<double>(chargingSpeedKw.value);
    }
    if (chargingDurationMin.present) {
      map['charging_duration_min'] = Variable<int>(chargingDurationMin.value);
    }
    if (chargingType.present) {
      map['charging_type'] = Variable<String>(chargingType.value);
    }
    if (chargingStation.present) {
      map['charging_station'] = Variable<String>(chargingStation.value);
    }
    if (chargingNetwork.present) {
      map['charging_network'] = Variable<String>(chargingNetwork.value);
    }
    if (chargingCostPerKwh.present) {
      map['charging_cost_per_kwh'] = Variable<double>(chargingCostPerKwh.value);
    }
    if (chargingLocation.present) {
      map['charging_location'] = Variable<String>(chargingLocation.value);
    }
    if (batteryCapacityKwh.present) {
      map['battery_capacity_kwh'] = Variable<double>(batteryCapacityKwh.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (attachments.present) {
      map['attachments'] = Variable<String>(attachments.value);
    }
    if (fillUnitAtWrite.present) {
      map['fill_unit_at_write'] = Variable<String>(fillUnitAtWrite.value);
    }
    if (conversionVersion.present) {
      map['conversion_version'] = Variable<int>(conversionVersion.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FuelLogsCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('odometer: $odometer, ')
          ..write('fuelType: $fuelType, ')
          ..write('liters: $liters, ')
          ..write('cost: $cost, ')
          ..write('pricePerLiter: $pricePerLiter, ')
          ..write('fullTank: $fullTank, ')
          ..write('station: $station, ')
          ..write('notes: $notes, ')
          ..write('chargingKwh: $chargingKwh, ')
          ..write('chargingSpeedKw: $chargingSpeedKw, ')
          ..write('chargingDurationMin: $chargingDurationMin, ')
          ..write('chargingType: $chargingType, ')
          ..write('chargingStation: $chargingStation, ')
          ..write('chargingNetwork: $chargingNetwork, ')
          ..write('chargingCostPerKwh: $chargingCostPerKwh, ')
          ..write('chargingLocation: $chargingLocation, ')
          ..write('batteryCapacityKwh: $batteryCapacityKwh, ')
          ..write('createdAt: $createdAt, ')
          ..write('attachments: $attachments, ')
          ..write('fillUnitAtWrite: $fillUnitAtWrite, ')
          ..write('conversionVersion: $conversionVersion, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class Incomes extends Table with TableInfo<Incomes, Income> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Incomes(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (date(\'now\'))',
    defaultValue: const CustomExpression('date(\'now\')'),
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
    'time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'Other\'',
    defaultValue: const CustomExpression('\'Other\''),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _routeIdMeta = const VerificationMeta(
    'routeId',
  );
  late final GeneratedColumn<int> routeId = GeneratedColumn<int>(
    'route_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _driverIdMeta = const VerificationMeta(
    'driverId',
  );
  late final GeneratedColumn<int> driverId = GeneratedColumn<int>(
    'driver_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _odometerMeta = const VerificationMeta(
    'odometer',
  );
  late final GeneratedColumn<int> odometer = GeneratedColumn<int>(
    'odometer',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _paymentMethodMeta = const VerificationMeta(
    'paymentMethod',
  );
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
    'payment_method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _attachmentsMeta = const VerificationMeta(
    'attachments',
  );
  late final GeneratedColumn<String> attachments = GeneratedColumn<String>(
    'attachments',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    date,
    time,
    source,
    description,
    amount,
    routeId,
    driverId,
    odometer,
    paymentMethod,
    notes,
    createdAt,
    attachments,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'incomes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Income> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('route_id')) {
      context.handle(
        _routeIdMeta,
        routeId.isAcceptableOrUnknown(data['route_id']!, _routeIdMeta),
      );
    }
    if (data.containsKey('driver_id')) {
      context.handle(
        _driverIdMeta,
        driverId.isAcceptableOrUnknown(data['driver_id']!, _driverIdMeta),
      );
    }
    if (data.containsKey('odometer')) {
      context.handle(
        _odometerMeta,
        odometer.isAcceptableOrUnknown(data['odometer']!, _odometerMeta),
      );
    }
    if (data.containsKey('payment_method')) {
      context.handle(
        _paymentMethodMeta,
        paymentMethod.isAcceptableOrUnknown(
          data['payment_method']!,
          _paymentMethodMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('attachments')) {
      context.handle(
        _attachmentsMeta,
        attachments.isAcceptableOrUnknown(
          data['attachments']!,
          _attachmentsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Income map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Income(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
      routeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}route_id'],
      ),
      driverId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}driver_id'],
      ),
      odometer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}odometer'],
      ),
      paymentMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_method'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      attachments: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments'],
      ),
    );
  }

  @override
  Incomes createAlias(String alias) {
    return Incomes(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Income extends DataClass implements Insertable<Income> {
  final int id;
  final int vehicleId;
  final String date;
  final String? time;
  final String source;
  final String? description;
  final double amount;
  final int? routeId;
  final int? driverId;
  final int? odometer;
  final String? paymentMethod;
  final String? notes;
  final String createdAt;
  final String? attachments;
  const Income({
    required this.id,
    required this.vehicleId,
    required this.date,
    this.time,
    required this.source,
    this.description,
    required this.amount,
    this.routeId,
    this.driverId,
    this.odometer,
    this.paymentMethod,
    this.notes,
    required this.createdAt,
    this.attachments,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['date'] = Variable<String>(date);
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['amount'] = Variable<double>(amount);
    if (!nullToAbsent || routeId != null) {
      map['route_id'] = Variable<int>(routeId);
    }
    if (!nullToAbsent || driverId != null) {
      map['driver_id'] = Variable<int>(driverId);
    }
    if (!nullToAbsent || odometer != null) {
      map['odometer'] = Variable<int>(odometer);
    }
    if (!nullToAbsent || paymentMethod != null) {
      map['payment_method'] = Variable<String>(paymentMethod);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<String>(createdAt);
    if (!nullToAbsent || attachments != null) {
      map['attachments'] = Variable<String>(attachments);
    }
    return map;
  }

  IncomesCompanion toCompanion(bool nullToAbsent) {
    return IncomesCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      date: Value(date),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      source: Value(source),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      amount: Value(amount),
      routeId: routeId == null && nullToAbsent
          ? const Value.absent()
          : Value(routeId),
      driverId: driverId == null && nullToAbsent
          ? const Value.absent()
          : Value(driverId),
      odometer: odometer == null && nullToAbsent
          ? const Value.absent()
          : Value(odometer),
      paymentMethod: paymentMethod == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentMethod),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
      attachments: attachments == null && nullToAbsent
          ? const Value.absent()
          : Value(attachments),
    );
  }

  factory Income.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Income(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      date: serializer.fromJson<String>(json['date']),
      time: serializer.fromJson<String?>(json['time']),
      source: serializer.fromJson<String>(json['source']),
      description: serializer.fromJson<String?>(json['description']),
      amount: serializer.fromJson<double>(json['amount']),
      routeId: serializer.fromJson<int?>(json['route_id']),
      driverId: serializer.fromJson<int?>(json['driver_id']),
      odometer: serializer.fromJson<int?>(json['odometer']),
      paymentMethod: serializer.fromJson<String?>(json['payment_method']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      attachments: serializer.fromJson<String?>(json['attachments']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'date': serializer.toJson<String>(date),
      'time': serializer.toJson<String?>(time),
      'source': serializer.toJson<String>(source),
      'description': serializer.toJson<String?>(description),
      'amount': serializer.toJson<double>(amount),
      'route_id': serializer.toJson<int?>(routeId),
      'driver_id': serializer.toJson<int?>(driverId),
      'odometer': serializer.toJson<int?>(odometer),
      'payment_method': serializer.toJson<String?>(paymentMethod),
      'notes': serializer.toJson<String?>(notes),
      'created_at': serializer.toJson<String>(createdAt),
      'attachments': serializer.toJson<String?>(attachments),
    };
  }

  Income copyWith({
    int? id,
    int? vehicleId,
    String? date,
    Value<String?> time = const Value.absent(),
    String? source,
    Value<String?> description = const Value.absent(),
    double? amount,
    Value<int?> routeId = const Value.absent(),
    Value<int?> driverId = const Value.absent(),
    Value<int?> odometer = const Value.absent(),
    Value<String?> paymentMethod = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    String? createdAt,
    Value<String?> attachments = const Value.absent(),
  }) => Income(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    date: date ?? this.date,
    time: time.present ? time.value : this.time,
    source: source ?? this.source,
    description: description.present ? description.value : this.description,
    amount: amount ?? this.amount,
    routeId: routeId.present ? routeId.value : this.routeId,
    driverId: driverId.present ? driverId.value : this.driverId,
    odometer: odometer.present ? odometer.value : this.odometer,
    paymentMethod: paymentMethod.present
        ? paymentMethod.value
        : this.paymentMethod,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
    attachments: attachments.present ? attachments.value : this.attachments,
  );
  Income copyWithCompanion(IncomesCompanion data) {
    return Income(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      date: data.date.present ? data.date.value : this.date,
      time: data.time.present ? data.time.value : this.time,
      source: data.source.present ? data.source.value : this.source,
      description: data.description.present
          ? data.description.value
          : this.description,
      amount: data.amount.present ? data.amount.value : this.amount,
      routeId: data.routeId.present ? data.routeId.value : this.routeId,
      driverId: data.driverId.present ? data.driverId.value : this.driverId,
      odometer: data.odometer.present ? data.odometer.value : this.odometer,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      attachments: data.attachments.present
          ? data.attachments.value
          : this.attachments,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Income(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('source: $source, ')
          ..write('description: $description, ')
          ..write('amount: $amount, ')
          ..write('routeId: $routeId, ')
          ..write('driverId: $driverId, ')
          ..write('odometer: $odometer, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('attachments: $attachments')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehicleId,
    date,
    time,
    source,
    description,
    amount,
    routeId,
    driverId,
    odometer,
    paymentMethod,
    notes,
    createdAt,
    attachments,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Income &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.date == this.date &&
          other.time == this.time &&
          other.source == this.source &&
          other.description == this.description &&
          other.amount == this.amount &&
          other.routeId == this.routeId &&
          other.driverId == this.driverId &&
          other.odometer == this.odometer &&
          other.paymentMethod == this.paymentMethod &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.attachments == this.attachments);
}

class IncomesCompanion extends UpdateCompanion<Income> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<String> date;
  final Value<String?> time;
  final Value<String> source;
  final Value<String?> description;
  final Value<double> amount;
  final Value<int?> routeId;
  final Value<int?> driverId;
  final Value<int?> odometer;
  final Value<String?> paymentMethod;
  final Value<String?> notes;
  final Value<String> createdAt;
  final Value<String?> attachments;
  const IncomesCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.source = const Value.absent(),
    this.description = const Value.absent(),
    this.amount = const Value.absent(),
    this.routeId = const Value.absent(),
    this.driverId = const Value.absent(),
    this.odometer = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attachments = const Value.absent(),
  });
  IncomesCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.source = const Value.absent(),
    this.description = const Value.absent(),
    this.amount = const Value.absent(),
    this.routeId = const Value.absent(),
    this.driverId = const Value.absent(),
    this.odometer = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attachments = const Value.absent(),
  }) : vehicleId = Value(vehicleId);
  static Insertable<Income> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? date,
    Expression<String>? time,
    Expression<String>? source,
    Expression<String>? description,
    Expression<double>? amount,
    Expression<int>? routeId,
    Expression<int>? driverId,
    Expression<int>? odometer,
    Expression<String>? paymentMethod,
    Expression<String>? notes,
    Expression<String>? createdAt,
    Expression<String>? attachments,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (date != null) 'date': date,
      if (time != null) 'time': time,
      if (source != null) 'source': source,
      if (description != null) 'description': description,
      if (amount != null) 'amount': amount,
      if (routeId != null) 'route_id': routeId,
      if (driverId != null) 'driver_id': driverId,
      if (odometer != null) 'odometer': odometer,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (attachments != null) 'attachments': attachments,
    });
  }

  IncomesCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<String>? date,
    Value<String?>? time,
    Value<String>? source,
    Value<String?>? description,
    Value<double>? amount,
    Value<int?>? routeId,
    Value<int?>? driverId,
    Value<int?>? odometer,
    Value<String?>? paymentMethod,
    Value<String?>? notes,
    Value<String>? createdAt,
    Value<String?>? attachments,
  }) {
    return IncomesCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      date: date ?? this.date,
      time: time ?? this.time,
      source: source ?? this.source,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      routeId: routeId ?? this.routeId,
      driverId: driverId ?? this.driverId,
      odometer: odometer ?? this.odometer,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      attachments: attachments ?? this.attachments,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (routeId.present) {
      map['route_id'] = Variable<int>(routeId.value);
    }
    if (driverId.present) {
      map['driver_id'] = Variable<int>(driverId.value);
    }
    if (odometer.present) {
      map['odometer'] = Variable<int>(odometer.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (attachments.present) {
      map['attachments'] = Variable<String>(attachments.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IncomesCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('source: $source, ')
          ..write('description: $description, ')
          ..write('amount: $amount, ')
          ..write('routeId: $routeId, ')
          ..write('driverId: $driverId, ')
          ..write('odometer: $odometer, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('attachments: $attachments')
          ..write(')'))
        .toString();
  }
}

class InsurancePolicies extends Table
    with TableInfo<InsurancePolicies, InsurancePolicy> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  InsurancePolicies(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _providerMeta = const VerificationMeta(
    'provider',
  );
  late final GeneratedColumn<String> provider = GeneratedColumn<String>(
    'provider',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _policyNumberMeta = const VerificationMeta(
    'policyNumber',
  );
  late final GeneratedColumn<String> policyNumber = GeneratedColumn<String>(
    'policy_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _policyTypeMeta = const VerificationMeta(
    'policyType',
  );
  late final GeneratedColumn<String> policyType = GeneratedColumn<String>(
    'policy_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'Comprehensive\'',
    defaultValue: const CustomExpression('\'Comprehensive\''),
  );
  static const VerificationMeta _premiumMeta = const VerificationMeta(
    'premium',
  );
  late final GeneratedColumn<double> premium = GeneratedColumn<double>(
    'premium',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _deductibleMeta = const VerificationMeta(
    'deductible',
  );
  late final GeneratedColumn<double> deductible = GeneratedColumn<double>(
    'deductible',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _coverageAmountMeta = const VerificationMeta(
    'coverageAmount',
  );
  late final GeneratedColumn<double> coverageAmount = GeneratedColumn<double>(
    'coverage_amount',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  late final GeneratedColumn<String> startDate = GeneratedColumn<String>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _endDateMeta = const VerificationMeta(
    'endDate',
  );
  late final GeneratedColumn<String> endDate = GeneratedColumn<String>(
    'end_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'active\'',
    defaultValue: const CustomExpression('\'active\''),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _attachmentsMeta = const VerificationMeta(
    'attachments',
  );
  late final GeneratedColumn<String> attachments = GeneratedColumn<String>(
    'attachments',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    provider,
    policyNumber,
    policyType,
    premium,
    currency,
    deductible,
    coverageAmount,
    startDate,
    endDate,
    status,
    notes,
    attachments,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'insurance_policies';
  @override
  VerificationContext validateIntegrity(
    Insertable<InsurancePolicy> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('provider')) {
      context.handle(
        _providerMeta,
        provider.isAcceptableOrUnknown(data['provider']!, _providerMeta),
      );
    } else if (isInserting) {
      context.missing(_providerMeta);
    }
    if (data.containsKey('policy_number')) {
      context.handle(
        _policyNumberMeta,
        policyNumber.isAcceptableOrUnknown(
          data['policy_number']!,
          _policyNumberMeta,
        ),
      );
    }
    if (data.containsKey('policy_type')) {
      context.handle(
        _policyTypeMeta,
        policyType.isAcceptableOrUnknown(data['policy_type']!, _policyTypeMeta),
      );
    }
    if (data.containsKey('premium')) {
      context.handle(
        _premiumMeta,
        premium.isAcceptableOrUnknown(data['premium']!, _premiumMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('deductible')) {
      context.handle(
        _deductibleMeta,
        deductible.isAcceptableOrUnknown(data['deductible']!, _deductibleMeta),
      );
    }
    if (data.containsKey('coverage_amount')) {
      context.handle(
        _coverageAmountMeta,
        coverageAmount.isAcceptableOrUnknown(
          data['coverage_amount']!,
          _coverageAmountMeta,
        ),
      );
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('end_date')) {
      context.handle(
        _endDateMeta,
        endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('attachments')) {
      context.handle(
        _attachmentsMeta,
        attachments.isAcceptableOrUnknown(
          data['attachments']!,
          _attachmentsMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InsurancePolicy map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InsurancePolicy(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      provider: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider'],
      )!,
      policyNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}policy_number'],
      ),
      policyType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}policy_type'],
      )!,
      premium: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}premium'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      deductible: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}deductible'],
      ),
      coverageAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}coverage_amount'],
      ),
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_date'],
      )!,
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_date'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      attachments: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  InsurancePolicies createAlias(String alias) {
    return InsurancePolicies(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class InsurancePolicy extends DataClass implements Insertable<InsurancePolicy> {
  final int id;
  final int vehicleId;
  final String provider;
  final String? policyNumber;
  final String policyType;
  final double premium;
  final String? currency;
  final double? deductible;
  final double? coverageAmount;
  final String startDate;
  final String? endDate;

  /// 'active' | 'expired' | 'cancelled' | 'pending'
  final String status;
  final String? notes;
  final String? attachments;
  final String createdAt;
  final String updatedAt;
  const InsurancePolicy({
    required this.id,
    required this.vehicleId,
    required this.provider,
    this.policyNumber,
    required this.policyType,
    required this.premium,
    this.currency,
    this.deductible,
    this.coverageAmount,
    required this.startDate,
    this.endDate,
    required this.status,
    this.notes,
    this.attachments,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['provider'] = Variable<String>(provider);
    if (!nullToAbsent || policyNumber != null) {
      map['policy_number'] = Variable<String>(policyNumber);
    }
    map['policy_type'] = Variable<String>(policyType);
    map['premium'] = Variable<double>(premium);
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    if (!nullToAbsent || deductible != null) {
      map['deductible'] = Variable<double>(deductible);
    }
    if (!nullToAbsent || coverageAmount != null) {
      map['coverage_amount'] = Variable<double>(coverageAmount);
    }
    map['start_date'] = Variable<String>(startDate);
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<String>(endDate);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || attachments != null) {
      map['attachments'] = Variable<String>(attachments);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  InsurancePoliciesCompanion toCompanion(bool nullToAbsent) {
    return InsurancePoliciesCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      provider: Value(provider),
      policyNumber: policyNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(policyNumber),
      policyType: Value(policyType),
      premium: Value(premium),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      deductible: deductible == null && nullToAbsent
          ? const Value.absent()
          : Value(deductible),
      coverageAmount: coverageAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(coverageAmount),
      startDate: Value(startDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      status: Value(status),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      attachments: attachments == null && nullToAbsent
          ? const Value.absent()
          : Value(attachments),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory InsurancePolicy.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InsurancePolicy(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      provider: serializer.fromJson<String>(json['provider']),
      policyNumber: serializer.fromJson<String?>(json['policy_number']),
      policyType: serializer.fromJson<String>(json['policy_type']),
      premium: serializer.fromJson<double>(json['premium']),
      currency: serializer.fromJson<String?>(json['currency']),
      deductible: serializer.fromJson<double?>(json['deductible']),
      coverageAmount: serializer.fromJson<double?>(json['coverage_amount']),
      startDate: serializer.fromJson<String>(json['start_date']),
      endDate: serializer.fromJson<String?>(json['end_date']),
      status: serializer.fromJson<String>(json['status']),
      notes: serializer.fromJson<String?>(json['notes']),
      attachments: serializer.fromJson<String?>(json['attachments']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'provider': serializer.toJson<String>(provider),
      'policy_number': serializer.toJson<String?>(policyNumber),
      'policy_type': serializer.toJson<String>(policyType),
      'premium': serializer.toJson<double>(premium),
      'currency': serializer.toJson<String?>(currency),
      'deductible': serializer.toJson<double?>(deductible),
      'coverage_amount': serializer.toJson<double?>(coverageAmount),
      'start_date': serializer.toJson<String>(startDate),
      'end_date': serializer.toJson<String?>(endDate),
      'status': serializer.toJson<String>(status),
      'notes': serializer.toJson<String?>(notes),
      'attachments': serializer.toJson<String?>(attachments),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
    };
  }

  InsurancePolicy copyWith({
    int? id,
    int? vehicleId,
    String? provider,
    Value<String?> policyNumber = const Value.absent(),
    String? policyType,
    double? premium,
    Value<String?> currency = const Value.absent(),
    Value<double?> deductible = const Value.absent(),
    Value<double?> coverageAmount = const Value.absent(),
    String? startDate,
    Value<String?> endDate = const Value.absent(),
    String? status,
    Value<String?> notes = const Value.absent(),
    Value<String?> attachments = const Value.absent(),
    String? createdAt,
    String? updatedAt,
  }) => InsurancePolicy(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    provider: provider ?? this.provider,
    policyNumber: policyNumber.present ? policyNumber.value : this.policyNumber,
    policyType: policyType ?? this.policyType,
    premium: premium ?? this.premium,
    currency: currency.present ? currency.value : this.currency,
    deductible: deductible.present ? deductible.value : this.deductible,
    coverageAmount: coverageAmount.present
        ? coverageAmount.value
        : this.coverageAmount,
    startDate: startDate ?? this.startDate,
    endDate: endDate.present ? endDate.value : this.endDate,
    status: status ?? this.status,
    notes: notes.present ? notes.value : this.notes,
    attachments: attachments.present ? attachments.value : this.attachments,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  InsurancePolicy copyWithCompanion(InsurancePoliciesCompanion data) {
    return InsurancePolicy(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      provider: data.provider.present ? data.provider.value : this.provider,
      policyNumber: data.policyNumber.present
          ? data.policyNumber.value
          : this.policyNumber,
      policyType: data.policyType.present
          ? data.policyType.value
          : this.policyType,
      premium: data.premium.present ? data.premium.value : this.premium,
      currency: data.currency.present ? data.currency.value : this.currency,
      deductible: data.deductible.present
          ? data.deductible.value
          : this.deductible,
      coverageAmount: data.coverageAmount.present
          ? data.coverageAmount.value
          : this.coverageAmount,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      status: data.status.present ? data.status.value : this.status,
      notes: data.notes.present ? data.notes.value : this.notes,
      attachments: data.attachments.present
          ? data.attachments.value
          : this.attachments,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InsurancePolicy(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('provider: $provider, ')
          ..write('policyNumber: $policyNumber, ')
          ..write('policyType: $policyType, ')
          ..write('premium: $premium, ')
          ..write('currency: $currency, ')
          ..write('deductible: $deductible, ')
          ..write('coverageAmount: $coverageAmount, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('attachments: $attachments, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehicleId,
    provider,
    policyNumber,
    policyType,
    premium,
    currency,
    deductible,
    coverageAmount,
    startDate,
    endDate,
    status,
    notes,
    attachments,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InsurancePolicy &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.provider == this.provider &&
          other.policyNumber == this.policyNumber &&
          other.policyType == this.policyType &&
          other.premium == this.premium &&
          other.currency == this.currency &&
          other.deductible == this.deductible &&
          other.coverageAmount == this.coverageAmount &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.status == this.status &&
          other.notes == this.notes &&
          other.attachments == this.attachments &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class InsurancePoliciesCompanion extends UpdateCompanion<InsurancePolicy> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<String> provider;
  final Value<String?> policyNumber;
  final Value<String> policyType;
  final Value<double> premium;
  final Value<String?> currency;
  final Value<double?> deductible;
  final Value<double?> coverageAmount;
  final Value<String> startDate;
  final Value<String?> endDate;
  final Value<String> status;
  final Value<String?> notes;
  final Value<String?> attachments;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  const InsurancePoliciesCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.provider = const Value.absent(),
    this.policyNumber = const Value.absent(),
    this.policyType = const Value.absent(),
    this.premium = const Value.absent(),
    this.currency = const Value.absent(),
    this.deductible = const Value.absent(),
    this.coverageAmount = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachments = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  InsurancePoliciesCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    required String provider,
    this.policyNumber = const Value.absent(),
    this.policyType = const Value.absent(),
    this.premium = const Value.absent(),
    this.currency = const Value.absent(),
    this.deductible = const Value.absent(),
    this.coverageAmount = const Value.absent(),
    required String startDate,
    this.endDate = const Value.absent(),
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachments = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : vehicleId = Value(vehicleId),
       provider = Value(provider),
       startDate = Value(startDate);
  static Insertable<InsurancePolicy> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? provider,
    Expression<String>? policyNumber,
    Expression<String>? policyType,
    Expression<double>? premium,
    Expression<String>? currency,
    Expression<double>? deductible,
    Expression<double>? coverageAmount,
    Expression<String>? startDate,
    Expression<String>? endDate,
    Expression<String>? status,
    Expression<String>? notes,
    Expression<String>? attachments,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (provider != null) 'provider': provider,
      if (policyNumber != null) 'policy_number': policyNumber,
      if (policyType != null) 'policy_type': policyType,
      if (premium != null) 'premium': premium,
      if (currency != null) 'currency': currency,
      if (deductible != null) 'deductible': deductible,
      if (coverageAmount != null) 'coverage_amount': coverageAmount,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (status != null) 'status': status,
      if (notes != null) 'notes': notes,
      if (attachments != null) 'attachments': attachments,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  InsurancePoliciesCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<String>? provider,
    Value<String?>? policyNumber,
    Value<String>? policyType,
    Value<double>? premium,
    Value<String?>? currency,
    Value<double?>? deductible,
    Value<double?>? coverageAmount,
    Value<String>? startDate,
    Value<String?>? endDate,
    Value<String>? status,
    Value<String?>? notes,
    Value<String?>? attachments,
    Value<String>? createdAt,
    Value<String>? updatedAt,
  }) {
    return InsurancePoliciesCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      provider: provider ?? this.provider,
      policyNumber: policyNumber ?? this.policyNumber,
      policyType: policyType ?? this.policyType,
      premium: premium ?? this.premium,
      currency: currency ?? this.currency,
      deductible: deductible ?? this.deductible,
      coverageAmount: coverageAmount ?? this.coverageAmount,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      attachments: attachments ?? this.attachments,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (provider.present) {
      map['provider'] = Variable<String>(provider.value);
    }
    if (policyNumber.present) {
      map['policy_number'] = Variable<String>(policyNumber.value);
    }
    if (policyType.present) {
      map['policy_type'] = Variable<String>(policyType.value);
    }
    if (premium.present) {
      map['premium'] = Variable<double>(premium.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (deductible.present) {
      map['deductible'] = Variable<double>(deductible.value);
    }
    if (coverageAmount.present) {
      map['coverage_amount'] = Variable<double>(coverageAmount.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<String>(endDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (attachments.present) {
      map['attachments'] = Variable<String>(attachments.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InsurancePoliciesCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('provider: $provider, ')
          ..write('policyNumber: $policyNumber, ')
          ..write('policyType: $policyType, ')
          ..write('premium: $premium, ')
          ..write('currency: $currency, ')
          ..write('deductible: $deductible, ')
          ..write('coverageAmount: $coverageAmount, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('attachments: $attachments, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class LogValidationAcknowledgements extends Table
    with
        TableInfo<LogValidationAcknowledgements, LogValidationAcknowledgement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LogValidationAcknowledgements(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  late final GeneratedColumn<int> recordId = GeneratedColumn<int>(
    'record_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _draftJsonMeta = const VerificationMeta(
    'draftJson',
  );
  late final GeneratedColumn<String> draftJson = GeneratedColumn<String>(
    'draft_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _warningsJsonMeta = const VerificationMeta(
    'warningsJson',
  );
  late final GeneratedColumn<String> warningsJson = GeneratedColumn<String>(
    'warnings_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _acknowledgedAtMeta = const VerificationMeta(
    'acknowledgedAt',
  );
  late final GeneratedColumn<String> acknowledgedAt = GeneratedColumn<String>(
    'acknowledged_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    kind,
    recordId,
    draftJson,
    warningsJson,
    acknowledgedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'log_validation_acknowledgements';
  @override
  VerificationContext validateIntegrity(
    Insertable<LogValidationAcknowledgement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    }
    if (data.containsKey('draft_json')) {
      context.handle(
        _draftJsonMeta,
        draftJson.isAcceptableOrUnknown(data['draft_json']!, _draftJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_draftJsonMeta);
    }
    if (data.containsKey('warnings_json')) {
      context.handle(
        _warningsJsonMeta,
        warningsJson.isAcceptableOrUnknown(
          data['warnings_json']!,
          _warningsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_warningsJsonMeta);
    }
    if (data.containsKey('acknowledged_at')) {
      context.handle(
        _acknowledgedAtMeta,
        acknowledgedAt.isAcceptableOrUnknown(
          data['acknowledged_at']!,
          _acknowledgedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LogValidationAcknowledgement map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LogValidationAcknowledgement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}record_id'],
      ),
      draftJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_json'],
      )!,
      warningsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}warnings_json'],
      )!,
      acknowledgedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acknowledged_at'],
      )!,
    );
  }

  @override
  LogValidationAcknowledgements createAlias(String alias) {
    return LogValidationAcknowledgements(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LogValidationAcknowledgement extends DataClass
    implements Insertable<LogValidationAcknowledgement> {
  final int id;
  final int vehicleId;
  final String kind;
  final int? recordId;
  final String draftJson;
  final String warningsJson;
  final String acknowledgedAt;
  const LogValidationAcknowledgement({
    required this.id,
    required this.vehicleId,
    required this.kind,
    this.recordId,
    required this.draftJson,
    required this.warningsJson,
    required this.acknowledgedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || recordId != null) {
      map['record_id'] = Variable<int>(recordId);
    }
    map['draft_json'] = Variable<String>(draftJson);
    map['warnings_json'] = Variable<String>(warningsJson);
    map['acknowledged_at'] = Variable<String>(acknowledgedAt);
    return map;
  }

  LogValidationAcknowledgementsCompanion toCompanion(bool nullToAbsent) {
    return LogValidationAcknowledgementsCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      kind: Value(kind),
      recordId: recordId == null && nullToAbsent
          ? const Value.absent()
          : Value(recordId),
      draftJson: Value(draftJson),
      warningsJson: Value(warningsJson),
      acknowledgedAt: Value(acknowledgedAt),
    );
  }

  factory LogValidationAcknowledgement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LogValidationAcknowledgement(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      kind: serializer.fromJson<String>(json['kind']),
      recordId: serializer.fromJson<int?>(json['record_id']),
      draftJson: serializer.fromJson<String>(json['draft_json']),
      warningsJson: serializer.fromJson<String>(json['warnings_json']),
      acknowledgedAt: serializer.fromJson<String>(json['acknowledged_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'kind': serializer.toJson<String>(kind),
      'record_id': serializer.toJson<int?>(recordId),
      'draft_json': serializer.toJson<String>(draftJson),
      'warnings_json': serializer.toJson<String>(warningsJson),
      'acknowledged_at': serializer.toJson<String>(acknowledgedAt),
    };
  }

  LogValidationAcknowledgement copyWith({
    int? id,
    int? vehicleId,
    String? kind,
    Value<int?> recordId = const Value.absent(),
    String? draftJson,
    String? warningsJson,
    String? acknowledgedAt,
  }) => LogValidationAcknowledgement(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    kind: kind ?? this.kind,
    recordId: recordId.present ? recordId.value : this.recordId,
    draftJson: draftJson ?? this.draftJson,
    warningsJson: warningsJson ?? this.warningsJson,
    acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
  );
  LogValidationAcknowledgement copyWithCompanion(
    LogValidationAcknowledgementsCompanion data,
  ) {
    return LogValidationAcknowledgement(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      kind: data.kind.present ? data.kind.value : this.kind,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      draftJson: data.draftJson.present ? data.draftJson.value : this.draftJson,
      warningsJson: data.warningsJson.present
          ? data.warningsJson.value
          : this.warningsJson,
      acknowledgedAt: data.acknowledgedAt.present
          ? data.acknowledgedAt.value
          : this.acknowledgedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LogValidationAcknowledgement(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('kind: $kind, ')
          ..write('recordId: $recordId, ')
          ..write('draftJson: $draftJson, ')
          ..write('warningsJson: $warningsJson, ')
          ..write('acknowledgedAt: $acknowledgedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehicleId,
    kind,
    recordId,
    draftJson,
    warningsJson,
    acknowledgedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LogValidationAcknowledgement &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.kind == this.kind &&
          other.recordId == this.recordId &&
          other.draftJson == this.draftJson &&
          other.warningsJson == this.warningsJson &&
          other.acknowledgedAt == this.acknowledgedAt);
}

class LogValidationAcknowledgementsCompanion
    extends UpdateCompanion<LogValidationAcknowledgement> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<String> kind;
  final Value<int?> recordId;
  final Value<String> draftJson;
  final Value<String> warningsJson;
  final Value<String> acknowledgedAt;
  const LogValidationAcknowledgementsCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.kind = const Value.absent(),
    this.recordId = const Value.absent(),
    this.draftJson = const Value.absent(),
    this.warningsJson = const Value.absent(),
    this.acknowledgedAt = const Value.absent(),
  });
  LogValidationAcknowledgementsCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    required String kind,
    this.recordId = const Value.absent(),
    required String draftJson,
    required String warningsJson,
    this.acknowledgedAt = const Value.absent(),
  }) : vehicleId = Value(vehicleId),
       kind = Value(kind),
       draftJson = Value(draftJson),
       warningsJson = Value(warningsJson);
  static Insertable<LogValidationAcknowledgement> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? kind,
    Expression<int>? recordId,
    Expression<String>? draftJson,
    Expression<String>? warningsJson,
    Expression<String>? acknowledgedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (kind != null) 'kind': kind,
      if (recordId != null) 'record_id': recordId,
      if (draftJson != null) 'draft_json': draftJson,
      if (warningsJson != null) 'warnings_json': warningsJson,
      if (acknowledgedAt != null) 'acknowledged_at': acknowledgedAt,
    });
  }

  LogValidationAcknowledgementsCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<String>? kind,
    Value<int?>? recordId,
    Value<String>? draftJson,
    Value<String>? warningsJson,
    Value<String>? acknowledgedAt,
  }) {
    return LogValidationAcknowledgementsCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      kind: kind ?? this.kind,
      recordId: recordId ?? this.recordId,
      draftJson: draftJson ?? this.draftJson,
      warningsJson: warningsJson ?? this.warningsJson,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<int>(recordId.value);
    }
    if (draftJson.present) {
      map['draft_json'] = Variable<String>(draftJson.value);
    }
    if (warningsJson.present) {
      map['warnings_json'] = Variable<String>(warningsJson.value);
    }
    if (acknowledgedAt.present) {
      map['acknowledged_at'] = Variable<String>(acknowledgedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LogValidationAcknowledgementsCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('kind: $kind, ')
          ..write('recordId: $recordId, ')
          ..write('draftJson: $draftJson, ')
          ..write('warningsJson: $warningsJson, ')
          ..write('acknowledgedAt: $acknowledgedAt')
          ..write(')'))
        .toString();
  }
}

class MaintenanceRecords extends Table
    with TableInfo<MaintenanceRecords, MaintenanceRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  MaintenanceRecords(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (date(\'now\'))',
    defaultValue: const CustomExpression('date(\'now\')'),
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
    'time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'other\'',
    defaultValue: const CustomExpression('\'other\''),
  );
  static const VerificationMeta _serviceTypeMeta = const VerificationMeta(
    'serviceType',
  );
  late final GeneratedColumn<String> serviceType = GeneratedColumn<String>(
    'service_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _costMeta = const VerificationMeta('cost');
  late final GeneratedColumn<double> cost = GeneratedColumn<double>(
    'cost',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _partsCostMeta = const VerificationMeta(
    'partsCost',
  );
  late final GeneratedColumn<double> partsCost = GeneratedColumn<double>(
    'parts_cost',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _laborCostMeta = const VerificationMeta(
    'laborCost',
  );
  late final GeneratedColumn<double> laborCost = GeneratedColumn<double>(
    'labor_cost',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _totalCostMeta = const VerificationMeta(
    'totalCost',
  );
  late final GeneratedColumn<double> totalCost = GeneratedColumn<double>(
    'total_cost',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _discountMeta = const VerificationMeta(
    'discount',
  );
  late final GeneratedColumn<double> discount = GeneratedColumn<double>(
    'discount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _odometerMeta = const VerificationMeta(
    'odometer',
  );
  late final GeneratedColumn<int> odometer = GeneratedColumn<int>(
    'odometer',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _locationIdMeta = const VerificationMeta(
    'locationId',
  );
  late final GeneratedColumn<int> locationId = GeneratedColumn<int>(
    'location_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _driverIdMeta = const VerificationMeta(
    'driverId',
  );
  late final GeneratedColumn<int> driverId = GeneratedColumn<int>(
    'driver_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _paymentMethodMeta = const VerificationMeta(
    'paymentMethod',
  );
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
    'payment_method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _attachmentsMeta = const VerificationMeta(
    'attachments',
  );
  late final GeneratedColumn<String> attachments = GeneratedColumn<String>(
    'attachments',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    date,
    time,
    title,
    type,
    serviceType,
    description,
    cost,
    partsCost,
    laborCost,
    totalCost,
    discount,
    odometer,
    locationId,
    driverId,
    paymentMethod,
    notes,
    attachments,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'maintenance_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<MaintenanceRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('service_type')) {
      context.handle(
        _serviceTypeMeta,
        serviceType.isAcceptableOrUnknown(
          data['service_type']!,
          _serviceTypeMeta,
        ),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('cost')) {
      context.handle(
        _costMeta,
        cost.isAcceptableOrUnknown(data['cost']!, _costMeta),
      );
    }
    if (data.containsKey('parts_cost')) {
      context.handle(
        _partsCostMeta,
        partsCost.isAcceptableOrUnknown(data['parts_cost']!, _partsCostMeta),
      );
    }
    if (data.containsKey('labor_cost')) {
      context.handle(
        _laborCostMeta,
        laborCost.isAcceptableOrUnknown(data['labor_cost']!, _laborCostMeta),
      );
    }
    if (data.containsKey('total_cost')) {
      context.handle(
        _totalCostMeta,
        totalCost.isAcceptableOrUnknown(data['total_cost']!, _totalCostMeta),
      );
    }
    if (data.containsKey('discount')) {
      context.handle(
        _discountMeta,
        discount.isAcceptableOrUnknown(data['discount']!, _discountMeta),
      );
    }
    if (data.containsKey('odometer')) {
      context.handle(
        _odometerMeta,
        odometer.isAcceptableOrUnknown(data['odometer']!, _odometerMeta),
      );
    }
    if (data.containsKey('location_id')) {
      context.handle(
        _locationIdMeta,
        locationId.isAcceptableOrUnknown(data['location_id']!, _locationIdMeta),
      );
    }
    if (data.containsKey('driver_id')) {
      context.handle(
        _driverIdMeta,
        driverId.isAcceptableOrUnknown(data['driver_id']!, _driverIdMeta),
      );
    }
    if (data.containsKey('payment_method')) {
      context.handle(
        _paymentMethodMeta,
        paymentMethod.isAcceptableOrUnknown(
          data['payment_method']!,
          _paymentMethodMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('attachments')) {
      context.handle(
        _attachmentsMeta,
        attachments.isAcceptableOrUnknown(
          data['attachments']!,
          _attachmentsMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MaintenanceRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MaintenanceRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      serviceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}service_type'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      cost: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}cost'],
      )!,
      partsCost: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}parts_cost'],
      )!,
      laborCost: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}labor_cost'],
      )!,
      totalCost: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_cost'],
      )!,
      discount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}discount'],
      )!,
      odometer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}odometer'],
      ),
      locationId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}location_id'],
      ),
      driverId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}driver_id'],
      ),
      paymentMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_method'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      attachments: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  MaintenanceRecords createAlias(String alias) {
    return MaintenanceRecords(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class MaintenanceRecord extends DataClass
    implements Insertable<MaintenanceRecord> {
  final int id;
  final int vehicleId;
  final String date;
  final String? time;
  final String? title;
  final String type;
  final String? serviceType;
  final String? description;
  final double cost;
  final double partsCost;
  final double laborCost;
  final double totalCost;
  final double discount;
  final int? odometer;
  final int? locationId;
  final int? driverId;
  final String? paymentMethod;
  final String? notes;
  final String? attachments;
  final String createdAt;
  const MaintenanceRecord({
    required this.id,
    required this.vehicleId,
    required this.date,
    this.time,
    this.title,
    required this.type,
    this.serviceType,
    this.description,
    required this.cost,
    required this.partsCost,
    required this.laborCost,
    required this.totalCost,
    required this.discount,
    this.odometer,
    this.locationId,
    this.driverId,
    this.paymentMethod,
    this.notes,
    this.attachments,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['date'] = Variable<String>(date);
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || serviceType != null) {
      map['service_type'] = Variable<String>(serviceType);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['cost'] = Variable<double>(cost);
    map['parts_cost'] = Variable<double>(partsCost);
    map['labor_cost'] = Variable<double>(laborCost);
    map['total_cost'] = Variable<double>(totalCost);
    map['discount'] = Variable<double>(discount);
    if (!nullToAbsent || odometer != null) {
      map['odometer'] = Variable<int>(odometer);
    }
    if (!nullToAbsent || locationId != null) {
      map['location_id'] = Variable<int>(locationId);
    }
    if (!nullToAbsent || driverId != null) {
      map['driver_id'] = Variable<int>(driverId);
    }
    if (!nullToAbsent || paymentMethod != null) {
      map['payment_method'] = Variable<String>(paymentMethod);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || attachments != null) {
      map['attachments'] = Variable<String>(attachments);
    }
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  MaintenanceRecordsCompanion toCompanion(bool nullToAbsent) {
    return MaintenanceRecordsCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      date: Value(date),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      type: Value(type),
      serviceType: serviceType == null && nullToAbsent
          ? const Value.absent()
          : Value(serviceType),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      cost: Value(cost),
      partsCost: Value(partsCost),
      laborCost: Value(laborCost),
      totalCost: Value(totalCost),
      discount: Value(discount),
      odometer: odometer == null && nullToAbsent
          ? const Value.absent()
          : Value(odometer),
      locationId: locationId == null && nullToAbsent
          ? const Value.absent()
          : Value(locationId),
      driverId: driverId == null && nullToAbsent
          ? const Value.absent()
          : Value(driverId),
      paymentMethod: paymentMethod == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentMethod),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      attachments: attachments == null && nullToAbsent
          ? const Value.absent()
          : Value(attachments),
      createdAt: Value(createdAt),
    );
  }

  factory MaintenanceRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MaintenanceRecord(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      date: serializer.fromJson<String>(json['date']),
      time: serializer.fromJson<String?>(json['time']),
      title: serializer.fromJson<String?>(json['title']),
      type: serializer.fromJson<String>(json['type']),
      serviceType: serializer.fromJson<String?>(json['service_type']),
      description: serializer.fromJson<String?>(json['description']),
      cost: serializer.fromJson<double>(json['cost']),
      partsCost: serializer.fromJson<double>(json['parts_cost']),
      laborCost: serializer.fromJson<double>(json['labor_cost']),
      totalCost: serializer.fromJson<double>(json['total_cost']),
      discount: serializer.fromJson<double>(json['discount']),
      odometer: serializer.fromJson<int?>(json['odometer']),
      locationId: serializer.fromJson<int?>(json['location_id']),
      driverId: serializer.fromJson<int?>(json['driver_id']),
      paymentMethod: serializer.fromJson<String?>(json['payment_method']),
      notes: serializer.fromJson<String?>(json['notes']),
      attachments: serializer.fromJson<String?>(json['attachments']),
      createdAt: serializer.fromJson<String>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'date': serializer.toJson<String>(date),
      'time': serializer.toJson<String?>(time),
      'title': serializer.toJson<String?>(title),
      'type': serializer.toJson<String>(type),
      'service_type': serializer.toJson<String?>(serviceType),
      'description': serializer.toJson<String?>(description),
      'cost': serializer.toJson<double>(cost),
      'parts_cost': serializer.toJson<double>(partsCost),
      'labor_cost': serializer.toJson<double>(laborCost),
      'total_cost': serializer.toJson<double>(totalCost),
      'discount': serializer.toJson<double>(discount),
      'odometer': serializer.toJson<int?>(odometer),
      'location_id': serializer.toJson<int?>(locationId),
      'driver_id': serializer.toJson<int?>(driverId),
      'payment_method': serializer.toJson<String?>(paymentMethod),
      'notes': serializer.toJson<String?>(notes),
      'attachments': serializer.toJson<String?>(attachments),
      'created_at': serializer.toJson<String>(createdAt),
    };
  }

  MaintenanceRecord copyWith({
    int? id,
    int? vehicleId,
    String? date,
    Value<String?> time = const Value.absent(),
    Value<String?> title = const Value.absent(),
    String? type,
    Value<String?> serviceType = const Value.absent(),
    Value<String?> description = const Value.absent(),
    double? cost,
    double? partsCost,
    double? laborCost,
    double? totalCost,
    double? discount,
    Value<int?> odometer = const Value.absent(),
    Value<int?> locationId = const Value.absent(),
    Value<int?> driverId = const Value.absent(),
    Value<String?> paymentMethod = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> attachments = const Value.absent(),
    String? createdAt,
  }) => MaintenanceRecord(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    date: date ?? this.date,
    time: time.present ? time.value : this.time,
    title: title.present ? title.value : this.title,
    type: type ?? this.type,
    serviceType: serviceType.present ? serviceType.value : this.serviceType,
    description: description.present ? description.value : this.description,
    cost: cost ?? this.cost,
    partsCost: partsCost ?? this.partsCost,
    laborCost: laborCost ?? this.laborCost,
    totalCost: totalCost ?? this.totalCost,
    discount: discount ?? this.discount,
    odometer: odometer.present ? odometer.value : this.odometer,
    locationId: locationId.present ? locationId.value : this.locationId,
    driverId: driverId.present ? driverId.value : this.driverId,
    paymentMethod: paymentMethod.present
        ? paymentMethod.value
        : this.paymentMethod,
    notes: notes.present ? notes.value : this.notes,
    attachments: attachments.present ? attachments.value : this.attachments,
    createdAt: createdAt ?? this.createdAt,
  );
  MaintenanceRecord copyWithCompanion(MaintenanceRecordsCompanion data) {
    return MaintenanceRecord(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      date: data.date.present ? data.date.value : this.date,
      time: data.time.present ? data.time.value : this.time,
      title: data.title.present ? data.title.value : this.title,
      type: data.type.present ? data.type.value : this.type,
      serviceType: data.serviceType.present
          ? data.serviceType.value
          : this.serviceType,
      description: data.description.present
          ? data.description.value
          : this.description,
      cost: data.cost.present ? data.cost.value : this.cost,
      partsCost: data.partsCost.present ? data.partsCost.value : this.partsCost,
      laborCost: data.laborCost.present ? data.laborCost.value : this.laborCost,
      totalCost: data.totalCost.present ? data.totalCost.value : this.totalCost,
      discount: data.discount.present ? data.discount.value : this.discount,
      odometer: data.odometer.present ? data.odometer.value : this.odometer,
      locationId: data.locationId.present
          ? data.locationId.value
          : this.locationId,
      driverId: data.driverId.present ? data.driverId.value : this.driverId,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      notes: data.notes.present ? data.notes.value : this.notes,
      attachments: data.attachments.present
          ? data.attachments.value
          : this.attachments,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MaintenanceRecord(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('title: $title, ')
          ..write('type: $type, ')
          ..write('serviceType: $serviceType, ')
          ..write('description: $description, ')
          ..write('cost: $cost, ')
          ..write('partsCost: $partsCost, ')
          ..write('laborCost: $laborCost, ')
          ..write('totalCost: $totalCost, ')
          ..write('discount: $discount, ')
          ..write('odometer: $odometer, ')
          ..write('locationId: $locationId, ')
          ..write('driverId: $driverId, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('notes: $notes, ')
          ..write('attachments: $attachments, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehicleId,
    date,
    time,
    title,
    type,
    serviceType,
    description,
    cost,
    partsCost,
    laborCost,
    totalCost,
    discount,
    odometer,
    locationId,
    driverId,
    paymentMethod,
    notes,
    attachments,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MaintenanceRecord &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.date == this.date &&
          other.time == this.time &&
          other.title == this.title &&
          other.type == this.type &&
          other.serviceType == this.serviceType &&
          other.description == this.description &&
          other.cost == this.cost &&
          other.partsCost == this.partsCost &&
          other.laborCost == this.laborCost &&
          other.totalCost == this.totalCost &&
          other.discount == this.discount &&
          other.odometer == this.odometer &&
          other.locationId == this.locationId &&
          other.driverId == this.driverId &&
          other.paymentMethod == this.paymentMethod &&
          other.notes == this.notes &&
          other.attachments == this.attachments &&
          other.createdAt == this.createdAt);
}

class MaintenanceRecordsCompanion extends UpdateCompanion<MaintenanceRecord> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<String> date;
  final Value<String?> time;
  final Value<String?> title;
  final Value<String> type;
  final Value<String?> serviceType;
  final Value<String?> description;
  final Value<double> cost;
  final Value<double> partsCost;
  final Value<double> laborCost;
  final Value<double> totalCost;
  final Value<double> discount;
  final Value<int?> odometer;
  final Value<int?> locationId;
  final Value<int?> driverId;
  final Value<String?> paymentMethod;
  final Value<String?> notes;
  final Value<String?> attachments;
  final Value<String> createdAt;
  const MaintenanceRecordsCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.title = const Value.absent(),
    this.type = const Value.absent(),
    this.serviceType = const Value.absent(),
    this.description = const Value.absent(),
    this.cost = const Value.absent(),
    this.partsCost = const Value.absent(),
    this.laborCost = const Value.absent(),
    this.totalCost = const Value.absent(),
    this.discount = const Value.absent(),
    this.odometer = const Value.absent(),
    this.locationId = const Value.absent(),
    this.driverId = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachments = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  MaintenanceRecordsCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.title = const Value.absent(),
    this.type = const Value.absent(),
    this.serviceType = const Value.absent(),
    this.description = const Value.absent(),
    this.cost = const Value.absent(),
    this.partsCost = const Value.absent(),
    this.laborCost = const Value.absent(),
    this.totalCost = const Value.absent(),
    this.discount = const Value.absent(),
    this.odometer = const Value.absent(),
    this.locationId = const Value.absent(),
    this.driverId = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachments = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : vehicleId = Value(vehicleId);
  static Insertable<MaintenanceRecord> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? date,
    Expression<String>? time,
    Expression<String>? title,
    Expression<String>? type,
    Expression<String>? serviceType,
    Expression<String>? description,
    Expression<double>? cost,
    Expression<double>? partsCost,
    Expression<double>? laborCost,
    Expression<double>? totalCost,
    Expression<double>? discount,
    Expression<int>? odometer,
    Expression<int>? locationId,
    Expression<int>? driverId,
    Expression<String>? paymentMethod,
    Expression<String>? notes,
    Expression<String>? attachments,
    Expression<String>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (date != null) 'date': date,
      if (time != null) 'time': time,
      if (title != null) 'title': title,
      if (type != null) 'type': type,
      if (serviceType != null) 'service_type': serviceType,
      if (description != null) 'description': description,
      if (cost != null) 'cost': cost,
      if (partsCost != null) 'parts_cost': partsCost,
      if (laborCost != null) 'labor_cost': laborCost,
      if (totalCost != null) 'total_cost': totalCost,
      if (discount != null) 'discount': discount,
      if (odometer != null) 'odometer': odometer,
      if (locationId != null) 'location_id': locationId,
      if (driverId != null) 'driver_id': driverId,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (notes != null) 'notes': notes,
      if (attachments != null) 'attachments': attachments,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  MaintenanceRecordsCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<String>? date,
    Value<String?>? time,
    Value<String?>? title,
    Value<String>? type,
    Value<String?>? serviceType,
    Value<String?>? description,
    Value<double>? cost,
    Value<double>? partsCost,
    Value<double>? laborCost,
    Value<double>? totalCost,
    Value<double>? discount,
    Value<int?>? odometer,
    Value<int?>? locationId,
    Value<int?>? driverId,
    Value<String?>? paymentMethod,
    Value<String?>? notes,
    Value<String?>? attachments,
    Value<String>? createdAt,
  }) {
    return MaintenanceRecordsCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      date: date ?? this.date,
      time: time ?? this.time,
      title: title ?? this.title,
      type: type ?? this.type,
      serviceType: serviceType ?? this.serviceType,
      description: description ?? this.description,
      cost: cost ?? this.cost,
      partsCost: partsCost ?? this.partsCost,
      laborCost: laborCost ?? this.laborCost,
      totalCost: totalCost ?? this.totalCost,
      discount: discount ?? this.discount,
      odometer: odometer ?? this.odometer,
      locationId: locationId ?? this.locationId,
      driverId: driverId ?? this.driverId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      attachments: attachments ?? this.attachments,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (serviceType.present) {
      map['service_type'] = Variable<String>(serviceType.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (cost.present) {
      map['cost'] = Variable<double>(cost.value);
    }
    if (partsCost.present) {
      map['parts_cost'] = Variable<double>(partsCost.value);
    }
    if (laborCost.present) {
      map['labor_cost'] = Variable<double>(laborCost.value);
    }
    if (totalCost.present) {
      map['total_cost'] = Variable<double>(totalCost.value);
    }
    if (discount.present) {
      map['discount'] = Variable<double>(discount.value);
    }
    if (odometer.present) {
      map['odometer'] = Variable<int>(odometer.value);
    }
    if (locationId.present) {
      map['location_id'] = Variable<int>(locationId.value);
    }
    if (driverId.present) {
      map['driver_id'] = Variable<int>(driverId.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (attachments.present) {
      map['attachments'] = Variable<String>(attachments.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MaintenanceRecordsCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('title: $title, ')
          ..write('type: $type, ')
          ..write('serviceType: $serviceType, ')
          ..write('description: $description, ')
          ..write('cost: $cost, ')
          ..write('partsCost: $partsCost, ')
          ..write('laborCost: $laborCost, ')
          ..write('totalCost: $totalCost, ')
          ..write('discount: $discount, ')
          ..write('odometer: $odometer, ')
          ..write('locationId: $locationId, ')
          ..write('driverId: $driverId, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('notes: $notes, ')
          ..write('attachments: $attachments, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class MaintenanceItems extends Table
    with TableInfo<MaintenanceItems, MaintenanceItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  MaintenanceItems(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _maintenanceIdMeta = const VerificationMeta(
    'maintenanceId',
  );
  late final GeneratedColumn<int> maintenanceId = GeneratedColumn<int>(
    'maintenance_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES maintenance_records(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _serviceTypeMeta = const VerificationMeta(
    'serviceType',
  );
  late final GeneratedColumn<String> serviceType = GeneratedColumn<String>(
    'service_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    maintenanceId,
    serviceType,
    amount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'maintenance_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<MaintenanceItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('maintenance_id')) {
      context.handle(
        _maintenanceIdMeta,
        maintenanceId.isAcceptableOrUnknown(
          data['maintenance_id']!,
          _maintenanceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_maintenanceIdMeta);
    }
    if (data.containsKey('service_type')) {
      context.handle(
        _serviceTypeMeta,
        serviceType.isAcceptableOrUnknown(
          data['service_type']!,
          _serviceTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serviceTypeMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {maintenanceId, serviceType},
  ];
  @override
  MaintenanceItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MaintenanceItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      maintenanceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}maintenance_id'],
      )!,
      serviceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}service_type'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
    );
  }

  @override
  MaintenanceItems createAlias(String alias) {
    return MaintenanceItems(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'UNIQUE (maintenance_id, service_type)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class MaintenanceItem extends DataClass implements Insertable<MaintenanceItem> {
  final int id;
  final int maintenanceId;
  final String serviceType;
  final double amount;
  const MaintenanceItem({
    required this.id,
    required this.maintenanceId,
    required this.serviceType,
    required this.amount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['maintenance_id'] = Variable<int>(maintenanceId);
    map['service_type'] = Variable<String>(serviceType);
    map['amount'] = Variable<double>(amount);
    return map;
  }

  MaintenanceItemsCompanion toCompanion(bool nullToAbsent) {
    return MaintenanceItemsCompanion(
      id: Value(id),
      maintenanceId: Value(maintenanceId),
      serviceType: Value(serviceType),
      amount: Value(amount),
    );
  }

  factory MaintenanceItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MaintenanceItem(
      id: serializer.fromJson<int>(json['id']),
      maintenanceId: serializer.fromJson<int>(json['maintenance_id']),
      serviceType: serializer.fromJson<String>(json['service_type']),
      amount: serializer.fromJson<double>(json['amount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'maintenance_id': serializer.toJson<int>(maintenanceId),
      'service_type': serializer.toJson<String>(serviceType),
      'amount': serializer.toJson<double>(amount),
    };
  }

  MaintenanceItem copyWith({
    int? id,
    int? maintenanceId,
    String? serviceType,
    double? amount,
  }) => MaintenanceItem(
    id: id ?? this.id,
    maintenanceId: maintenanceId ?? this.maintenanceId,
    serviceType: serviceType ?? this.serviceType,
    amount: amount ?? this.amount,
  );
  MaintenanceItem copyWithCompanion(MaintenanceItemsCompanion data) {
    return MaintenanceItem(
      id: data.id.present ? data.id.value : this.id,
      maintenanceId: data.maintenanceId.present
          ? data.maintenanceId.value
          : this.maintenanceId,
      serviceType: data.serviceType.present
          ? data.serviceType.value
          : this.serviceType,
      amount: data.amount.present ? data.amount.value : this.amount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MaintenanceItem(')
          ..write('id: $id, ')
          ..write('maintenanceId: $maintenanceId, ')
          ..write('serviceType: $serviceType, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, maintenanceId, serviceType, amount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MaintenanceItem &&
          other.id == this.id &&
          other.maintenanceId == this.maintenanceId &&
          other.serviceType == this.serviceType &&
          other.amount == this.amount);
}

class MaintenanceItemsCompanion extends UpdateCompanion<MaintenanceItem> {
  final Value<int> id;
  final Value<int> maintenanceId;
  final Value<String> serviceType;
  final Value<double> amount;
  const MaintenanceItemsCompanion({
    this.id = const Value.absent(),
    this.maintenanceId = const Value.absent(),
    this.serviceType = const Value.absent(),
    this.amount = const Value.absent(),
  });
  MaintenanceItemsCompanion.insert({
    this.id = const Value.absent(),
    required int maintenanceId,
    required String serviceType,
    this.amount = const Value.absent(),
  }) : maintenanceId = Value(maintenanceId),
       serviceType = Value(serviceType);
  static Insertable<MaintenanceItem> custom({
    Expression<int>? id,
    Expression<int>? maintenanceId,
    Expression<String>? serviceType,
    Expression<double>? amount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (maintenanceId != null) 'maintenance_id': maintenanceId,
      if (serviceType != null) 'service_type': serviceType,
      if (amount != null) 'amount': amount,
    });
  }

  MaintenanceItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? maintenanceId,
    Value<String>? serviceType,
    Value<double>? amount,
  }) {
    return MaintenanceItemsCompanion(
      id: id ?? this.id,
      maintenanceId: maintenanceId ?? this.maintenanceId,
      serviceType: serviceType ?? this.serviceType,
      amount: amount ?? this.amount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (maintenanceId.present) {
      map['maintenance_id'] = Variable<int>(maintenanceId.value);
    }
    if (serviceType.present) {
      map['service_type'] = Variable<String>(serviceType.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MaintenanceItemsCompanion(')
          ..write('id: $id, ')
          ..write('maintenanceId: $maintenanceId, ')
          ..write('serviceType: $serviceType, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }
}

class MaintenanceSchedules extends Table
    with TableInfo<MaintenanceSchedules, MaintenanceSchedule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  MaintenanceSchedules(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'Other\'',
    defaultValue: const CustomExpression('\'Other\''),
  );
  static const VerificationMeta _distanceIntervalMeta = const VerificationMeta(
    'distanceInterval',
  );
  late final GeneratedColumn<int> distanceInterval = GeneratedColumn<int>(
    'distance_interval',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _timeIntervalDaysMeta = const VerificationMeta(
    'timeIntervalDays',
  );
  late final GeneratedColumn<int> timeIntervalDays = GeneratedColumn<int>(
    'time_interval_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _lastDistanceMeta = const VerificationMeta(
    'lastDistance',
  );
  late final GeneratedColumn<int> lastDistance = GeneratedColumn<int>(
    'last_distance',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _lastServiceDateMeta = const VerificationMeta(
    'lastServiceDate',
  );
  late final GeneratedColumn<String> lastServiceDate = GeneratedColumn<String>(
    'last_service_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _nextDueDistanceMeta = const VerificationMeta(
    'nextDueDistance',
  );
  late final GeneratedColumn<int> nextDueDistance = GeneratedColumn<int>(
    'next_due_distance',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _nextDueDateMeta = const VerificationMeta(
    'nextDueDate',
  );
  late final GeneratedColumn<String> nextDueDate = GeneratedColumn<String>(
    'next_due_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'normal\'',
    defaultValue: const CustomExpression('\'normal\''),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    name,
    category,
    distanceInterval,
    timeIntervalDays,
    lastDistance,
    lastServiceDate,
    nextDueDistance,
    nextDueDate,
    status,
    notes,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'maintenance_schedules';
  @override
  VerificationContext validateIntegrity(
    Insertable<MaintenanceSchedule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('distance_interval')) {
      context.handle(
        _distanceIntervalMeta,
        distanceInterval.isAcceptableOrUnknown(
          data['distance_interval']!,
          _distanceIntervalMeta,
        ),
      );
    }
    if (data.containsKey('time_interval_days')) {
      context.handle(
        _timeIntervalDaysMeta,
        timeIntervalDays.isAcceptableOrUnknown(
          data['time_interval_days']!,
          _timeIntervalDaysMeta,
        ),
      );
    }
    if (data.containsKey('last_distance')) {
      context.handle(
        _lastDistanceMeta,
        lastDistance.isAcceptableOrUnknown(
          data['last_distance']!,
          _lastDistanceMeta,
        ),
      );
    }
    if (data.containsKey('last_service_date')) {
      context.handle(
        _lastServiceDateMeta,
        lastServiceDate.isAcceptableOrUnknown(
          data['last_service_date']!,
          _lastServiceDateMeta,
        ),
      );
    }
    if (data.containsKey('next_due_distance')) {
      context.handle(
        _nextDueDistanceMeta,
        nextDueDistance.isAcceptableOrUnknown(
          data['next_due_distance']!,
          _nextDueDistanceMeta,
        ),
      );
    }
    if (data.containsKey('next_due_date')) {
      context.handle(
        _nextDueDateMeta,
        nextDueDate.isAcceptableOrUnknown(
          data['next_due_date']!,
          _nextDueDateMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MaintenanceSchedule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MaintenanceSchedule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      distanceInterval: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}distance_interval'],
      ),
      timeIntervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time_interval_days'],
      ),
      lastDistance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_distance'],
      ),
      lastServiceDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_service_date'],
      ),
      nextDueDistance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_due_distance'],
      ),
      nextDueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}next_due_date'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  MaintenanceSchedules createAlias(String alias) {
    return MaintenanceSchedules(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class MaintenanceSchedule extends DataClass
    implements Insertable<MaintenanceSchedule> {
  final int id;
  final int vehicleId;
  final String name;
  final String category;

  /// NULL on either interval disables that half of the trigger; both NULL
  /// would be a schedule that can never come due, so it is rejected in the
  /// repository rather than by the schema.
  final int? distanceInterval;
  final int? timeIntervalDays;
  final int? lastDistance;
  final String? lastServiceDate;
  final int? nextDueDistance;
  final String? nextDueDate;

  /// Last computed status. Reads always re-derive it, so a stale stored value
  /// can never misreport a service as NORMAL.
  final String status;
  final String? notes;
  final String createdAt;
  final String updatedAt;
  const MaintenanceSchedule({
    required this.id,
    required this.vehicleId,
    required this.name,
    required this.category,
    this.distanceInterval,
    this.timeIntervalDays,
    this.lastDistance,
    this.lastServiceDate,
    this.nextDueDistance,
    this.nextDueDate,
    required this.status,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || distanceInterval != null) {
      map['distance_interval'] = Variable<int>(distanceInterval);
    }
    if (!nullToAbsent || timeIntervalDays != null) {
      map['time_interval_days'] = Variable<int>(timeIntervalDays);
    }
    if (!nullToAbsent || lastDistance != null) {
      map['last_distance'] = Variable<int>(lastDistance);
    }
    if (!nullToAbsent || lastServiceDate != null) {
      map['last_service_date'] = Variable<String>(lastServiceDate);
    }
    if (!nullToAbsent || nextDueDistance != null) {
      map['next_due_distance'] = Variable<int>(nextDueDistance);
    }
    if (!nullToAbsent || nextDueDate != null) {
      map['next_due_date'] = Variable<String>(nextDueDate);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  MaintenanceSchedulesCompanion toCompanion(bool nullToAbsent) {
    return MaintenanceSchedulesCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      name: Value(name),
      category: Value(category),
      distanceInterval: distanceInterval == null && nullToAbsent
          ? const Value.absent()
          : Value(distanceInterval),
      timeIntervalDays: timeIntervalDays == null && nullToAbsent
          ? const Value.absent()
          : Value(timeIntervalDays),
      lastDistance: lastDistance == null && nullToAbsent
          ? const Value.absent()
          : Value(lastDistance),
      lastServiceDate: lastServiceDate == null && nullToAbsent
          ? const Value.absent()
          : Value(lastServiceDate),
      nextDueDistance: nextDueDistance == null && nullToAbsent
          ? const Value.absent()
          : Value(nextDueDistance),
      nextDueDate: nextDueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(nextDueDate),
      status: Value(status),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory MaintenanceSchedule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MaintenanceSchedule(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      distanceInterval: serializer.fromJson<int?>(json['distance_interval']),
      timeIntervalDays: serializer.fromJson<int?>(json['time_interval_days']),
      lastDistance: serializer.fromJson<int?>(json['last_distance']),
      lastServiceDate: serializer.fromJson<String?>(json['last_service_date']),
      nextDueDistance: serializer.fromJson<int?>(json['next_due_distance']),
      nextDueDate: serializer.fromJson<String?>(json['next_due_date']),
      status: serializer.fromJson<String>(json['status']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'distance_interval': serializer.toJson<int?>(distanceInterval),
      'time_interval_days': serializer.toJson<int?>(timeIntervalDays),
      'last_distance': serializer.toJson<int?>(lastDistance),
      'last_service_date': serializer.toJson<String?>(lastServiceDate),
      'next_due_distance': serializer.toJson<int?>(nextDueDistance),
      'next_due_date': serializer.toJson<String?>(nextDueDate),
      'status': serializer.toJson<String>(status),
      'notes': serializer.toJson<String?>(notes),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
    };
  }

  MaintenanceSchedule copyWith({
    int? id,
    int? vehicleId,
    String? name,
    String? category,
    Value<int?> distanceInterval = const Value.absent(),
    Value<int?> timeIntervalDays = const Value.absent(),
    Value<int?> lastDistance = const Value.absent(),
    Value<String?> lastServiceDate = const Value.absent(),
    Value<int?> nextDueDistance = const Value.absent(),
    Value<String?> nextDueDate = const Value.absent(),
    String? status,
    Value<String?> notes = const Value.absent(),
    String? createdAt,
    String? updatedAt,
  }) => MaintenanceSchedule(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    name: name ?? this.name,
    category: category ?? this.category,
    distanceInterval: distanceInterval.present
        ? distanceInterval.value
        : this.distanceInterval,
    timeIntervalDays: timeIntervalDays.present
        ? timeIntervalDays.value
        : this.timeIntervalDays,
    lastDistance: lastDistance.present ? lastDistance.value : this.lastDistance,
    lastServiceDate: lastServiceDate.present
        ? lastServiceDate.value
        : this.lastServiceDate,
    nextDueDistance: nextDueDistance.present
        ? nextDueDistance.value
        : this.nextDueDistance,
    nextDueDate: nextDueDate.present ? nextDueDate.value : this.nextDueDate,
    status: status ?? this.status,
    notes: notes.present ? notes.value : this.notes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MaintenanceSchedule copyWithCompanion(MaintenanceSchedulesCompanion data) {
    return MaintenanceSchedule(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      distanceInterval: data.distanceInterval.present
          ? data.distanceInterval.value
          : this.distanceInterval,
      timeIntervalDays: data.timeIntervalDays.present
          ? data.timeIntervalDays.value
          : this.timeIntervalDays,
      lastDistance: data.lastDistance.present
          ? data.lastDistance.value
          : this.lastDistance,
      lastServiceDate: data.lastServiceDate.present
          ? data.lastServiceDate.value
          : this.lastServiceDate,
      nextDueDistance: data.nextDueDistance.present
          ? data.nextDueDistance.value
          : this.nextDueDistance,
      nextDueDate: data.nextDueDate.present
          ? data.nextDueDate.value
          : this.nextDueDate,
      status: data.status.present ? data.status.value : this.status,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MaintenanceSchedule(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('distanceInterval: $distanceInterval, ')
          ..write('timeIntervalDays: $timeIntervalDays, ')
          ..write('lastDistance: $lastDistance, ')
          ..write('lastServiceDate: $lastServiceDate, ')
          ..write('nextDueDistance: $nextDueDistance, ')
          ..write('nextDueDate: $nextDueDate, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehicleId,
    name,
    category,
    distanceInterval,
    timeIntervalDays,
    lastDistance,
    lastServiceDate,
    nextDueDistance,
    nextDueDate,
    status,
    notes,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MaintenanceSchedule &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.name == this.name &&
          other.category == this.category &&
          other.distanceInterval == this.distanceInterval &&
          other.timeIntervalDays == this.timeIntervalDays &&
          other.lastDistance == this.lastDistance &&
          other.lastServiceDate == this.lastServiceDate &&
          other.nextDueDistance == this.nextDueDistance &&
          other.nextDueDate == this.nextDueDate &&
          other.status == this.status &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class MaintenanceSchedulesCompanion
    extends UpdateCompanion<MaintenanceSchedule> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<String> name;
  final Value<String> category;
  final Value<int?> distanceInterval;
  final Value<int?> timeIntervalDays;
  final Value<int?> lastDistance;
  final Value<String?> lastServiceDate;
  final Value<int?> nextDueDistance;
  final Value<String?> nextDueDate;
  final Value<String> status;
  final Value<String?> notes;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  const MaintenanceSchedulesCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.distanceInterval = const Value.absent(),
    this.timeIntervalDays = const Value.absent(),
    this.lastDistance = const Value.absent(),
    this.lastServiceDate = const Value.absent(),
    this.nextDueDistance = const Value.absent(),
    this.nextDueDate = const Value.absent(),
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  MaintenanceSchedulesCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    required String name,
    this.category = const Value.absent(),
    this.distanceInterval = const Value.absent(),
    this.timeIntervalDays = const Value.absent(),
    this.lastDistance = const Value.absent(),
    this.lastServiceDate = const Value.absent(),
    this.nextDueDistance = const Value.absent(),
    this.nextDueDate = const Value.absent(),
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : vehicleId = Value(vehicleId),
       name = Value(name);
  static Insertable<MaintenanceSchedule> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? name,
    Expression<String>? category,
    Expression<int>? distanceInterval,
    Expression<int>? timeIntervalDays,
    Expression<int>? lastDistance,
    Expression<String>? lastServiceDate,
    Expression<int>? nextDueDistance,
    Expression<String>? nextDueDate,
    Expression<String>? status,
    Expression<String>? notes,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (distanceInterval != null) 'distance_interval': distanceInterval,
      if (timeIntervalDays != null) 'time_interval_days': timeIntervalDays,
      if (lastDistance != null) 'last_distance': lastDistance,
      if (lastServiceDate != null) 'last_service_date': lastServiceDate,
      if (nextDueDistance != null) 'next_due_distance': nextDueDistance,
      if (nextDueDate != null) 'next_due_date': nextDueDate,
      if (status != null) 'status': status,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  MaintenanceSchedulesCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<String>? name,
    Value<String>? category,
    Value<int?>? distanceInterval,
    Value<int?>? timeIntervalDays,
    Value<int?>? lastDistance,
    Value<String?>? lastServiceDate,
    Value<int?>? nextDueDistance,
    Value<String?>? nextDueDate,
    Value<String>? status,
    Value<String?>? notes,
    Value<String>? createdAt,
    Value<String>? updatedAt,
  }) {
    return MaintenanceSchedulesCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      name: name ?? this.name,
      category: category ?? this.category,
      distanceInterval: distanceInterval ?? this.distanceInterval,
      timeIntervalDays: timeIntervalDays ?? this.timeIntervalDays,
      lastDistance: lastDistance ?? this.lastDistance,
      lastServiceDate: lastServiceDate ?? this.lastServiceDate,
      nextDueDistance: nextDueDistance ?? this.nextDueDistance,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (distanceInterval.present) {
      map['distance_interval'] = Variable<int>(distanceInterval.value);
    }
    if (timeIntervalDays.present) {
      map['time_interval_days'] = Variable<int>(timeIntervalDays.value);
    }
    if (lastDistance.present) {
      map['last_distance'] = Variable<int>(lastDistance.value);
    }
    if (lastServiceDate.present) {
      map['last_service_date'] = Variable<String>(lastServiceDate.value);
    }
    if (nextDueDistance.present) {
      map['next_due_distance'] = Variable<int>(nextDueDistance.value);
    }
    if (nextDueDate.present) {
      map['next_due_date'] = Variable<String>(nextDueDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MaintenanceSchedulesCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('distanceInterval: $distanceInterval, ')
          ..write('timeIntervalDays: $timeIntervalDays, ')
          ..write('lastDistance: $lastDistance, ')
          ..write('lastServiceDate: $lastServiceDate, ')
          ..write('nextDueDistance: $nextDueDistance, ')
          ..write('nextDueDate: $nextDueDate, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class Readings extends Table with TableInfo<Readings, Reading> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Readings(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (date(\'now\'))',
    defaultValue: const CustomExpression('date(\'now\')'),
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
    'time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _odometerMeta = const VerificationMeta(
    'odometer',
  );
  late final GeneratedColumn<int> odometer = GeneratedColumn<int>(
    'odometer',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _driverIdMeta = const VerificationMeta(
    'driverId',
  );
  late final GeneratedColumn<int> driverId = GeneratedColumn<int>(
    'driver_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _attachmentsMeta = const VerificationMeta(
    'attachments',
  );
  late final GeneratedColumn<String> attachments = GeneratedColumn<String>(
    'attachments',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    date,
    time,
    odometer,
    driverId,
    notes,
    attachments,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'readings';
  @override
  VerificationContext validateIntegrity(
    Insertable<Reading> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    }
    if (data.containsKey('odometer')) {
      context.handle(
        _odometerMeta,
        odometer.isAcceptableOrUnknown(data['odometer']!, _odometerMeta),
      );
    } else if (isInserting) {
      context.missing(_odometerMeta);
    }
    if (data.containsKey('driver_id')) {
      context.handle(
        _driverIdMeta,
        driverId.isAcceptableOrUnknown(data['driver_id']!, _driverIdMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('attachments')) {
      context.handle(
        _attachmentsMeta,
        attachments.isAcceptableOrUnknown(
          data['attachments']!,
          _attachmentsMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Reading map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Reading(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time'],
      ),
      odometer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}odometer'],
      )!,
      driverId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}driver_id'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      attachments: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  Readings createAlias(String alias) {
    return Readings(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Reading extends DataClass implements Insertable<Reading> {
  final int id;
  final int vehicleId;
  final String date;
  final String? time;
  final int odometer;
  final int? driverId;
  final String? notes;
  final String? attachments;
  final String createdAt;
  const Reading({
    required this.id,
    required this.vehicleId,
    required this.date,
    this.time,
    required this.odometer,
    this.driverId,
    this.notes,
    this.attachments,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['date'] = Variable<String>(date);
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    map['odometer'] = Variable<int>(odometer);
    if (!nullToAbsent || driverId != null) {
      map['driver_id'] = Variable<int>(driverId);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || attachments != null) {
      map['attachments'] = Variable<String>(attachments);
    }
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  ReadingsCompanion toCompanion(bool nullToAbsent) {
    return ReadingsCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      date: Value(date),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      odometer: Value(odometer),
      driverId: driverId == null && nullToAbsent
          ? const Value.absent()
          : Value(driverId),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      attachments: attachments == null && nullToAbsent
          ? const Value.absent()
          : Value(attachments),
      createdAt: Value(createdAt),
    );
  }

  factory Reading.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Reading(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      date: serializer.fromJson<String>(json['date']),
      time: serializer.fromJson<String?>(json['time']),
      odometer: serializer.fromJson<int>(json['odometer']),
      driverId: serializer.fromJson<int?>(json['driver_id']),
      notes: serializer.fromJson<String?>(json['notes']),
      attachments: serializer.fromJson<String?>(json['attachments']),
      createdAt: serializer.fromJson<String>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'date': serializer.toJson<String>(date),
      'time': serializer.toJson<String?>(time),
      'odometer': serializer.toJson<int>(odometer),
      'driver_id': serializer.toJson<int?>(driverId),
      'notes': serializer.toJson<String?>(notes),
      'attachments': serializer.toJson<String?>(attachments),
      'created_at': serializer.toJson<String>(createdAt),
    };
  }

  Reading copyWith({
    int? id,
    int? vehicleId,
    String? date,
    Value<String?> time = const Value.absent(),
    int? odometer,
    Value<int?> driverId = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> attachments = const Value.absent(),
    String? createdAt,
  }) => Reading(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    date: date ?? this.date,
    time: time.present ? time.value : this.time,
    odometer: odometer ?? this.odometer,
    driverId: driverId.present ? driverId.value : this.driverId,
    notes: notes.present ? notes.value : this.notes,
    attachments: attachments.present ? attachments.value : this.attachments,
    createdAt: createdAt ?? this.createdAt,
  );
  Reading copyWithCompanion(ReadingsCompanion data) {
    return Reading(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      date: data.date.present ? data.date.value : this.date,
      time: data.time.present ? data.time.value : this.time,
      odometer: data.odometer.present ? data.odometer.value : this.odometer,
      driverId: data.driverId.present ? data.driverId.value : this.driverId,
      notes: data.notes.present ? data.notes.value : this.notes,
      attachments: data.attachments.present
          ? data.attachments.value
          : this.attachments,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Reading(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('odometer: $odometer, ')
          ..write('driverId: $driverId, ')
          ..write('notes: $notes, ')
          ..write('attachments: $attachments, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehicleId,
    date,
    time,
    odometer,
    driverId,
    notes,
    attachments,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Reading &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.date == this.date &&
          other.time == this.time &&
          other.odometer == this.odometer &&
          other.driverId == this.driverId &&
          other.notes == this.notes &&
          other.attachments == this.attachments &&
          other.createdAt == this.createdAt);
}

class ReadingsCompanion extends UpdateCompanion<Reading> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<String> date;
  final Value<String?> time;
  final Value<int> odometer;
  final Value<int?> driverId;
  final Value<String?> notes;
  final Value<String?> attachments;
  final Value<String> createdAt;
  const ReadingsCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.odometer = const Value.absent(),
    this.driverId = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachments = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ReadingsCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    required int odometer,
    this.driverId = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachments = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : vehicleId = Value(vehicleId),
       odometer = Value(odometer);
  static Insertable<Reading> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? date,
    Expression<String>? time,
    Expression<int>? odometer,
    Expression<int>? driverId,
    Expression<String>? notes,
    Expression<String>? attachments,
    Expression<String>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (date != null) 'date': date,
      if (time != null) 'time': time,
      if (odometer != null) 'odometer': odometer,
      if (driverId != null) 'driver_id': driverId,
      if (notes != null) 'notes': notes,
      if (attachments != null) 'attachments': attachments,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ReadingsCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<String>? date,
    Value<String?>? time,
    Value<int>? odometer,
    Value<int?>? driverId,
    Value<String?>? notes,
    Value<String?>? attachments,
    Value<String>? createdAt,
  }) {
    return ReadingsCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      date: date ?? this.date,
      time: time ?? this.time,
      odometer: odometer ?? this.odometer,
      driverId: driverId ?? this.driverId,
      notes: notes ?? this.notes,
      attachments: attachments ?? this.attachments,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (odometer.present) {
      map['odometer'] = Variable<int>(odometer.value);
    }
    if (driverId.present) {
      map['driver_id'] = Variable<int>(driverId.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (attachments.present) {
      map['attachments'] = Variable<String>(attachments.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingsCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('odometer: $odometer, ')
          ..write('driverId: $driverId, ')
          ..write('notes: $notes, ')
          ..write('attachments: $attachments, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class ReminderTemplates extends Table
    with TableInfo<ReminderTemplates, ReminderTemplate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ReminderTemplates(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'maintenance\'',
    defaultValue: const CustomExpression('\'maintenance\''),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _dueModeMeta = const VerificationMeta(
    'dueMode',
  );
  late final GeneratedColumn<String> dueMode = GeneratedColumn<String>(
    'due_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'odometer\'',
    defaultValue: const CustomExpression('\'odometer\''),
  );
  static const VerificationMeta _dueOdometerMeta = const VerificationMeta(
    'dueOdometer',
  );
  late final GeneratedColumn<int> dueOdometer = GeneratedColumn<int>(
    'due_odometer',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
    'time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _frequencyTypeMeta = const VerificationMeta(
    'frequencyType',
  );
  late final GeneratedColumn<String> frequencyType = GeneratedColumn<String>(
    'frequency_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _frequencyValueMeta = const VerificationMeta(
    'frequencyValue',
  );
  late final GeneratedColumn<int> frequencyValue = GeneratedColumn<int>(
    'frequency_value',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _periodUnitMeta = const VerificationMeta(
    'periodUnit',
  );
  late final GeneratedColumn<String> periodUnit = GeneratedColumn<String>(
    'period_unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _periodValueMeta = const VerificationMeta(
    'periodValue',
  );
  late final GeneratedColumn<double> periodValue = GeneratedColumn<double>(
    'period_value',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _repeatCountMeta = const VerificationMeta(
    'repeatCount',
  );
  late final GeneratedColumn<int> repeatCount = GeneratedColumn<int>(
    'repeat_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  late final GeneratedColumn<int> isDefault = GeneratedColumn<int>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    kind,
    category,
    description,
    dueMode,
    dueOdometer,
    time,
    frequencyType,
    frequencyValue,
    periodUnit,
    periodValue,
    repeatCount,
    isDefault,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderTemplate> instance, {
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
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('due_mode')) {
      context.handle(
        _dueModeMeta,
        dueMode.isAcceptableOrUnknown(data['due_mode']!, _dueModeMeta),
      );
    }
    if (data.containsKey('due_odometer')) {
      context.handle(
        _dueOdometerMeta,
        dueOdometer.isAcceptableOrUnknown(
          data['due_odometer']!,
          _dueOdometerMeta,
        ),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    }
    if (data.containsKey('frequency_type')) {
      context.handle(
        _frequencyTypeMeta,
        frequencyType.isAcceptableOrUnknown(
          data['frequency_type']!,
          _frequencyTypeMeta,
        ),
      );
    }
    if (data.containsKey('frequency_value')) {
      context.handle(
        _frequencyValueMeta,
        frequencyValue.isAcceptableOrUnknown(
          data['frequency_value']!,
          _frequencyValueMeta,
        ),
      );
    }
    if (data.containsKey('period_unit')) {
      context.handle(
        _periodUnitMeta,
        periodUnit.isAcceptableOrUnknown(data['period_unit']!, _periodUnitMeta),
      );
    }
    if (data.containsKey('period_value')) {
      context.handle(
        _periodValueMeta,
        periodValue.isAcceptableOrUnknown(
          data['period_value']!,
          _periodValueMeta,
        ),
      );
    }
    if (data.containsKey('repeat_count')) {
      context.handle(
        _repeatCountMeta,
        repeatCount.isAcceptableOrUnknown(
          data['repeat_count']!,
          _repeatCountMeta,
        ),
      );
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderTemplate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderTemplate(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      dueMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due_mode'],
      )!,
      dueOdometer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_odometer'],
      ),
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time'],
      ),
      frequencyType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency_type'],
      ),
      frequencyValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}frequency_value'],
      ),
      periodUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}period_unit'],
      ),
      periodValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}period_value'],
      ),
      repeatCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}repeat_count'],
      ),
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_default'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  ReminderTemplates createAlias(String alias) {
    return ReminderTemplates(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ReminderTemplate extends DataClass
    implements Insertable<ReminderTemplate> {
  final int id;
  final String name;
  final String kind;
  final String? category;
  final String? description;
  final String dueMode;
  final int? dueOdometer;
  final String? time;
  final String? frequencyType;
  final int? frequencyValue;
  final String? periodUnit;
  final double? periodValue;
  final int? repeatCount;
  final int isDefault;
  final String createdAt;
  final String updatedAt;
  const ReminderTemplate({
    required this.id,
    required this.name,
    required this.kind,
    this.category,
    this.description,
    required this.dueMode,
    this.dueOdometer,
    this.time,
    this.frequencyType,
    this.frequencyValue,
    this.periodUnit,
    this.periodValue,
    this.repeatCount,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['due_mode'] = Variable<String>(dueMode);
    if (!nullToAbsent || dueOdometer != null) {
      map['due_odometer'] = Variable<int>(dueOdometer);
    }
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    if (!nullToAbsent || frequencyType != null) {
      map['frequency_type'] = Variable<String>(frequencyType);
    }
    if (!nullToAbsent || frequencyValue != null) {
      map['frequency_value'] = Variable<int>(frequencyValue);
    }
    if (!nullToAbsent || periodUnit != null) {
      map['period_unit'] = Variable<String>(periodUnit);
    }
    if (!nullToAbsent || periodValue != null) {
      map['period_value'] = Variable<double>(periodValue);
    }
    if (!nullToAbsent || repeatCount != null) {
      map['repeat_count'] = Variable<int>(repeatCount);
    }
    map['is_default'] = Variable<int>(isDefault);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  ReminderTemplatesCompanion toCompanion(bool nullToAbsent) {
    return ReminderTemplatesCompanion(
      id: Value(id),
      name: Value(name),
      kind: Value(kind),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      dueMode: Value(dueMode),
      dueOdometer: dueOdometer == null && nullToAbsent
          ? const Value.absent()
          : Value(dueOdometer),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      frequencyType: frequencyType == null && nullToAbsent
          ? const Value.absent()
          : Value(frequencyType),
      frequencyValue: frequencyValue == null && nullToAbsent
          ? const Value.absent()
          : Value(frequencyValue),
      periodUnit: periodUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(periodUnit),
      periodValue: periodValue == null && nullToAbsent
          ? const Value.absent()
          : Value(periodValue),
      repeatCount: repeatCount == null && nullToAbsent
          ? const Value.absent()
          : Value(repeatCount),
      isDefault: Value(isDefault),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReminderTemplate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderTemplate(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: serializer.fromJson<String>(json['kind']),
      category: serializer.fromJson<String?>(json['category']),
      description: serializer.fromJson<String?>(json['description']),
      dueMode: serializer.fromJson<String>(json['due_mode']),
      dueOdometer: serializer.fromJson<int?>(json['due_odometer']),
      time: serializer.fromJson<String?>(json['time']),
      frequencyType: serializer.fromJson<String?>(json['frequency_type']),
      frequencyValue: serializer.fromJson<int?>(json['frequency_value']),
      periodUnit: serializer.fromJson<String?>(json['period_unit']),
      periodValue: serializer.fromJson<double?>(json['period_value']),
      repeatCount: serializer.fromJson<int?>(json['repeat_count']),
      isDefault: serializer.fromJson<int>(json['is_default']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(kind),
      'category': serializer.toJson<String?>(category),
      'description': serializer.toJson<String?>(description),
      'due_mode': serializer.toJson<String>(dueMode),
      'due_odometer': serializer.toJson<int?>(dueOdometer),
      'time': serializer.toJson<String?>(time),
      'frequency_type': serializer.toJson<String?>(frequencyType),
      'frequency_value': serializer.toJson<int?>(frequencyValue),
      'period_unit': serializer.toJson<String?>(periodUnit),
      'period_value': serializer.toJson<double?>(periodValue),
      'repeat_count': serializer.toJson<int?>(repeatCount),
      'is_default': serializer.toJson<int>(isDefault),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
    };
  }

  ReminderTemplate copyWith({
    int? id,
    String? name,
    String? kind,
    Value<String?> category = const Value.absent(),
    Value<String?> description = const Value.absent(),
    String? dueMode,
    Value<int?> dueOdometer = const Value.absent(),
    Value<String?> time = const Value.absent(),
    Value<String?> frequencyType = const Value.absent(),
    Value<int?> frequencyValue = const Value.absent(),
    Value<String?> periodUnit = const Value.absent(),
    Value<double?> periodValue = const Value.absent(),
    Value<int?> repeatCount = const Value.absent(),
    int? isDefault,
    String? createdAt,
    String? updatedAt,
  }) => ReminderTemplate(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    category: category.present ? category.value : this.category,
    description: description.present ? description.value : this.description,
    dueMode: dueMode ?? this.dueMode,
    dueOdometer: dueOdometer.present ? dueOdometer.value : this.dueOdometer,
    time: time.present ? time.value : this.time,
    frequencyType: frequencyType.present
        ? frequencyType.value
        : this.frequencyType,
    frequencyValue: frequencyValue.present
        ? frequencyValue.value
        : this.frequencyValue,
    periodUnit: periodUnit.present ? periodUnit.value : this.periodUnit,
    periodValue: periodValue.present ? periodValue.value : this.periodValue,
    repeatCount: repeatCount.present ? repeatCount.value : this.repeatCount,
    isDefault: isDefault ?? this.isDefault,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ReminderTemplate copyWithCompanion(ReminderTemplatesCompanion data) {
    return ReminderTemplate(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      category: data.category.present ? data.category.value : this.category,
      description: data.description.present
          ? data.description.value
          : this.description,
      dueMode: data.dueMode.present ? data.dueMode.value : this.dueMode,
      dueOdometer: data.dueOdometer.present
          ? data.dueOdometer.value
          : this.dueOdometer,
      time: data.time.present ? data.time.value : this.time,
      frequencyType: data.frequencyType.present
          ? data.frequencyType.value
          : this.frequencyType,
      frequencyValue: data.frequencyValue.present
          ? data.frequencyValue.value
          : this.frequencyValue,
      periodUnit: data.periodUnit.present
          ? data.periodUnit.value
          : this.periodUnit,
      periodValue: data.periodValue.present
          ? data.periodValue.value
          : this.periodValue,
      repeatCount: data.repeatCount.present
          ? data.repeatCount.value
          : this.repeatCount,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderTemplate(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('category: $category, ')
          ..write('description: $description, ')
          ..write('dueMode: $dueMode, ')
          ..write('dueOdometer: $dueOdometer, ')
          ..write('time: $time, ')
          ..write('frequencyType: $frequencyType, ')
          ..write('frequencyValue: $frequencyValue, ')
          ..write('periodUnit: $periodUnit, ')
          ..write('periodValue: $periodValue, ')
          ..write('repeatCount: $repeatCount, ')
          ..write('isDefault: $isDefault, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    kind,
    category,
    description,
    dueMode,
    dueOdometer,
    time,
    frequencyType,
    frequencyValue,
    periodUnit,
    periodValue,
    repeatCount,
    isDefault,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderTemplate &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.category == this.category &&
          other.description == this.description &&
          other.dueMode == this.dueMode &&
          other.dueOdometer == this.dueOdometer &&
          other.time == this.time &&
          other.frequencyType == this.frequencyType &&
          other.frequencyValue == this.frequencyValue &&
          other.periodUnit == this.periodUnit &&
          other.periodValue == this.periodValue &&
          other.repeatCount == this.repeatCount &&
          other.isDefault == this.isDefault &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ReminderTemplatesCompanion extends UpdateCompanion<ReminderTemplate> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> kind;
  final Value<String?> category;
  final Value<String?> description;
  final Value<String> dueMode;
  final Value<int?> dueOdometer;
  final Value<String?> time;
  final Value<String?> frequencyType;
  final Value<int?> frequencyValue;
  final Value<String?> periodUnit;
  final Value<double?> periodValue;
  final Value<int?> repeatCount;
  final Value<int> isDefault;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  const ReminderTemplatesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.category = const Value.absent(),
    this.description = const Value.absent(),
    this.dueMode = const Value.absent(),
    this.dueOdometer = const Value.absent(),
    this.time = const Value.absent(),
    this.frequencyType = const Value.absent(),
    this.frequencyValue = const Value.absent(),
    this.periodUnit = const Value.absent(),
    this.periodValue = const Value.absent(),
    this.repeatCount = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ReminderTemplatesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.kind = const Value.absent(),
    this.category = const Value.absent(),
    this.description = const Value.absent(),
    this.dueMode = const Value.absent(),
    this.dueOdometer = const Value.absent(),
    this.time = const Value.absent(),
    this.frequencyType = const Value.absent(),
    this.frequencyValue = const Value.absent(),
    this.periodUnit = const Value.absent(),
    this.periodValue = const Value.absent(),
    this.repeatCount = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<ReminderTemplate> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<String>? category,
    Expression<String>? description,
    Expression<String>? dueMode,
    Expression<int>? dueOdometer,
    Expression<String>? time,
    Expression<String>? frequencyType,
    Expression<int>? frequencyValue,
    Expression<String>? periodUnit,
    Expression<double>? periodValue,
    Expression<int>? repeatCount,
    Expression<int>? isDefault,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (category != null) 'category': category,
      if (description != null) 'description': description,
      if (dueMode != null) 'due_mode': dueMode,
      if (dueOdometer != null) 'due_odometer': dueOdometer,
      if (time != null) 'time': time,
      if (frequencyType != null) 'frequency_type': frequencyType,
      if (frequencyValue != null) 'frequency_value': frequencyValue,
      if (periodUnit != null) 'period_unit': periodUnit,
      if (periodValue != null) 'period_value': periodValue,
      if (repeatCount != null) 'repeat_count': repeatCount,
      if (isDefault != null) 'is_default': isDefault,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ReminderTemplatesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? kind,
    Value<String?>? category,
    Value<String?>? description,
    Value<String>? dueMode,
    Value<int?>? dueOdometer,
    Value<String?>? time,
    Value<String?>? frequencyType,
    Value<int?>? frequencyValue,
    Value<String?>? periodUnit,
    Value<double?>? periodValue,
    Value<int?>? repeatCount,
    Value<int>? isDefault,
    Value<String>? createdAt,
    Value<String>? updatedAt,
  }) {
    return ReminderTemplatesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      category: category ?? this.category,
      description: description ?? this.description,
      dueMode: dueMode ?? this.dueMode,
      dueOdometer: dueOdometer ?? this.dueOdometer,
      time: time ?? this.time,
      frequencyType: frequencyType ?? this.frequencyType,
      frequencyValue: frequencyValue ?? this.frequencyValue,
      periodUnit: periodUnit ?? this.periodUnit,
      periodValue: periodValue ?? this.periodValue,
      repeatCount: repeatCount ?? this.repeatCount,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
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
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (dueMode.present) {
      map['due_mode'] = Variable<String>(dueMode.value);
    }
    if (dueOdometer.present) {
      map['due_odometer'] = Variable<int>(dueOdometer.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (frequencyType.present) {
      map['frequency_type'] = Variable<String>(frequencyType.value);
    }
    if (frequencyValue.present) {
      map['frequency_value'] = Variable<int>(frequencyValue.value);
    }
    if (periodUnit.present) {
      map['period_unit'] = Variable<String>(periodUnit.value);
    }
    if (periodValue.present) {
      map['period_value'] = Variable<double>(periodValue.value);
    }
    if (repeatCount.present) {
      map['repeat_count'] = Variable<int>(repeatCount.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<int>(isDefault.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderTemplatesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('category: $category, ')
          ..write('description: $description, ')
          ..write('dueMode: $dueMode, ')
          ..write('dueOdometer: $dueOdometer, ')
          ..write('time: $time, ')
          ..write('frequencyType: $frequencyType, ')
          ..write('frequencyValue: $frequencyValue, ')
          ..write('periodUnit: $periodUnit, ')
          ..write('periodValue: $periodValue, ')
          ..write('repeatCount: $repeatCount, ')
          ..write('isDefault: $isDefault, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class Reminders extends Table with TableInfo<Reminders, Reminder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Reminders(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  late final GeneratedColumn<String> dueDate = GeneratedColumn<String>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _dueOdometerMeta = const VerificationMeta(
    'dueOdometer',
  );
  late final GeneratedColumn<int> dueOdometer = GeneratedColumn<int>(
    'due_odometer',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
    'time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _frequencyTypeMeta = const VerificationMeta(
    'frequencyType',
  );
  late final GeneratedColumn<String> frequencyType = GeneratedColumn<String>(
    'frequency_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _frequencyValueMeta = const VerificationMeta(
    'frequencyValue',
  );
  late final GeneratedColumn<int> frequencyValue = GeneratedColumn<int>(
    'frequency_value',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _periodUnitMeta = const VerificationMeta(
    'periodUnit',
  );
  late final GeneratedColumn<String> periodUnit = GeneratedColumn<String>(
    'period_unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _periodValueMeta = const VerificationMeta(
    'periodValue',
  );
  late final GeneratedColumn<double> periodValue = GeneratedColumn<double>(
    'period_value',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _repeatCountMeta = const VerificationMeta(
    'repeatCount',
  );
  late final GeneratedColumn<int> repeatCount = GeneratedColumn<int>(
    'repeat_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _completedCountMeta = const VerificationMeta(
    'completedCount',
  );
  late final GeneratedColumn<int> completedCount = GeneratedColumn<int>(
    'completed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'pending\'',
    defaultValue: const CustomExpression('\'pending\''),
  );
  static const VerificationMeta _notifiedMeta = const VerificationMeta(
    'notified',
  );
  late final GeneratedColumn<int> notified = GeneratedColumn<int>(
    'notified',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lastCompletedAtMeta = const VerificationMeta(
    'lastCompletedAt',
  );
  late final GeneratedColumn<String> lastCompletedAt = GeneratedColumn<String>(
    'last_completed_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _attachmentsMeta = const VerificationMeta(
    'attachments',
  );
  late final GeneratedColumn<String> attachments = GeneratedColumn<String>(
    'attachments',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    title,
    description,
    kind,
    category,
    dueDate,
    dueOdometer,
    time,
    frequencyType,
    frequencyValue,
    periodUnit,
    periodValue,
    repeatCount,
    completedCount,
    status,
    notified,
    lastCompletedAt,
    createdAt,
    updatedAt,
    attachments,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminders';
  @override
  VerificationContext validateIntegrity(
    Insertable<Reminder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    }
    if (data.containsKey('due_odometer')) {
      context.handle(
        _dueOdometerMeta,
        dueOdometer.isAcceptableOrUnknown(
          data['due_odometer']!,
          _dueOdometerMeta,
        ),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    }
    if (data.containsKey('frequency_type')) {
      context.handle(
        _frequencyTypeMeta,
        frequencyType.isAcceptableOrUnknown(
          data['frequency_type']!,
          _frequencyTypeMeta,
        ),
      );
    }
    if (data.containsKey('frequency_value')) {
      context.handle(
        _frequencyValueMeta,
        frequencyValue.isAcceptableOrUnknown(
          data['frequency_value']!,
          _frequencyValueMeta,
        ),
      );
    }
    if (data.containsKey('period_unit')) {
      context.handle(
        _periodUnitMeta,
        periodUnit.isAcceptableOrUnknown(data['period_unit']!, _periodUnitMeta),
      );
    }
    if (data.containsKey('period_value')) {
      context.handle(
        _periodValueMeta,
        periodValue.isAcceptableOrUnknown(
          data['period_value']!,
          _periodValueMeta,
        ),
      );
    }
    if (data.containsKey('repeat_count')) {
      context.handle(
        _repeatCountMeta,
        repeatCount.isAcceptableOrUnknown(
          data['repeat_count']!,
          _repeatCountMeta,
        ),
      );
    }
    if (data.containsKey('completed_count')) {
      context.handle(
        _completedCountMeta,
        completedCount.isAcceptableOrUnknown(
          data['completed_count']!,
          _completedCountMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('notified')) {
      context.handle(
        _notifiedMeta,
        notified.isAcceptableOrUnknown(data['notified']!, _notifiedMeta),
      );
    }
    if (data.containsKey('last_completed_at')) {
      context.handle(
        _lastCompletedAtMeta,
        lastCompletedAt.isAcceptableOrUnknown(
          data['last_completed_at']!,
          _lastCompletedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('attachments')) {
      context.handle(
        _attachmentsMeta,
        attachments.isAcceptableOrUnknown(
          data['attachments']!,
          _attachmentsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Reminder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Reminder(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      ),
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due_date'],
      ),
      dueOdometer: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_odometer'],
      ),
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time'],
      ),
      frequencyType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency_type'],
      ),
      frequencyValue: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}frequency_value'],
      ),
      periodUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}period_unit'],
      ),
      periodValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}period_value'],
      ),
      repeatCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}repeat_count'],
      ),
      completedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_count'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      notified: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notified'],
      )!,
      lastCompletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_completed_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      attachments: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments'],
      ),
    );
  }

  @override
  Reminders createAlias(String alias) {
    return Reminders(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Reminder extends DataClass implements Insertable<Reminder> {
  final int id;
  final int vehicleId;
  final String title;
  final String? description;
  final String? kind;
  final String? category;
  final String? dueDate;
  final int? dueOdometer;
  final String? time;
  final String? frequencyType;
  final int? frequencyValue;
  final String? periodUnit;
  final double? periodValue;
  final int? repeatCount;
  final int completedCount;
  final String status;
  final int notified;
  final String? lastCompletedAt;
  final String createdAt;
  final String updatedAt;
  final String? attachments;
  const Reminder({
    required this.id,
    required this.vehicleId,
    required this.title,
    this.description,
    this.kind,
    this.category,
    this.dueDate,
    this.dueOdometer,
    this.time,
    this.frequencyType,
    this.frequencyValue,
    this.periodUnit,
    this.periodValue,
    this.repeatCount,
    required this.completedCount,
    required this.status,
    required this.notified,
    this.lastCompletedAt,
    required this.createdAt,
    required this.updatedAt,
    this.attachments,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || kind != null) {
      map['kind'] = Variable<String>(kind);
    }
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<String>(dueDate);
    }
    if (!nullToAbsent || dueOdometer != null) {
      map['due_odometer'] = Variable<int>(dueOdometer);
    }
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    if (!nullToAbsent || frequencyType != null) {
      map['frequency_type'] = Variable<String>(frequencyType);
    }
    if (!nullToAbsent || frequencyValue != null) {
      map['frequency_value'] = Variable<int>(frequencyValue);
    }
    if (!nullToAbsent || periodUnit != null) {
      map['period_unit'] = Variable<String>(periodUnit);
    }
    if (!nullToAbsent || periodValue != null) {
      map['period_value'] = Variable<double>(periodValue);
    }
    if (!nullToAbsent || repeatCount != null) {
      map['repeat_count'] = Variable<int>(repeatCount);
    }
    map['completed_count'] = Variable<int>(completedCount);
    map['status'] = Variable<String>(status);
    map['notified'] = Variable<int>(notified);
    if (!nullToAbsent || lastCompletedAt != null) {
      map['last_completed_at'] = Variable<String>(lastCompletedAt);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    if (!nullToAbsent || attachments != null) {
      map['attachments'] = Variable<String>(attachments);
    }
    return map;
  }

  RemindersCompanion toCompanion(bool nullToAbsent) {
    return RemindersCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      kind: kind == null && nullToAbsent ? const Value.absent() : Value(kind),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      dueOdometer: dueOdometer == null && nullToAbsent
          ? const Value.absent()
          : Value(dueOdometer),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      frequencyType: frequencyType == null && nullToAbsent
          ? const Value.absent()
          : Value(frequencyType),
      frequencyValue: frequencyValue == null && nullToAbsent
          ? const Value.absent()
          : Value(frequencyValue),
      periodUnit: periodUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(periodUnit),
      periodValue: periodValue == null && nullToAbsent
          ? const Value.absent()
          : Value(periodValue),
      repeatCount: repeatCount == null && nullToAbsent
          ? const Value.absent()
          : Value(repeatCount),
      completedCount: Value(completedCount),
      status: Value(status),
      notified: Value(notified),
      lastCompletedAt: lastCompletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastCompletedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      attachments: attachments == null && nullToAbsent
          ? const Value.absent()
          : Value(attachments),
    );
  }

  factory Reminder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Reminder(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      kind: serializer.fromJson<String?>(json['kind']),
      category: serializer.fromJson<String?>(json['category']),
      dueDate: serializer.fromJson<String?>(json['due_date']),
      dueOdometer: serializer.fromJson<int?>(json['due_odometer']),
      time: serializer.fromJson<String?>(json['time']),
      frequencyType: serializer.fromJson<String?>(json['frequency_type']),
      frequencyValue: serializer.fromJson<int?>(json['frequency_value']),
      periodUnit: serializer.fromJson<String?>(json['period_unit']),
      periodValue: serializer.fromJson<double?>(json['period_value']),
      repeatCount: serializer.fromJson<int?>(json['repeat_count']),
      completedCount: serializer.fromJson<int>(json['completed_count']),
      status: serializer.fromJson<String>(json['status']),
      notified: serializer.fromJson<int>(json['notified']),
      lastCompletedAt: serializer.fromJson<String?>(json['last_completed_at']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      attachments: serializer.fromJson<String?>(json['attachments']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'kind': serializer.toJson<String?>(kind),
      'category': serializer.toJson<String?>(category),
      'due_date': serializer.toJson<String?>(dueDate),
      'due_odometer': serializer.toJson<int?>(dueOdometer),
      'time': serializer.toJson<String?>(time),
      'frequency_type': serializer.toJson<String?>(frequencyType),
      'frequency_value': serializer.toJson<int?>(frequencyValue),
      'period_unit': serializer.toJson<String?>(periodUnit),
      'period_value': serializer.toJson<double?>(periodValue),
      'repeat_count': serializer.toJson<int?>(repeatCount),
      'completed_count': serializer.toJson<int>(completedCount),
      'status': serializer.toJson<String>(status),
      'notified': serializer.toJson<int>(notified),
      'last_completed_at': serializer.toJson<String?>(lastCompletedAt),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'attachments': serializer.toJson<String?>(attachments),
    };
  }

  Reminder copyWith({
    int? id,
    int? vehicleId,
    String? title,
    Value<String?> description = const Value.absent(),
    Value<String?> kind = const Value.absent(),
    Value<String?> category = const Value.absent(),
    Value<String?> dueDate = const Value.absent(),
    Value<int?> dueOdometer = const Value.absent(),
    Value<String?> time = const Value.absent(),
    Value<String?> frequencyType = const Value.absent(),
    Value<int?> frequencyValue = const Value.absent(),
    Value<String?> periodUnit = const Value.absent(),
    Value<double?> periodValue = const Value.absent(),
    Value<int?> repeatCount = const Value.absent(),
    int? completedCount,
    String? status,
    int? notified,
    Value<String?> lastCompletedAt = const Value.absent(),
    String? createdAt,
    String? updatedAt,
    Value<String?> attachments = const Value.absent(),
  }) => Reminder(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    kind: kind.present ? kind.value : this.kind,
    category: category.present ? category.value : this.category,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    dueOdometer: dueOdometer.present ? dueOdometer.value : this.dueOdometer,
    time: time.present ? time.value : this.time,
    frequencyType: frequencyType.present
        ? frequencyType.value
        : this.frequencyType,
    frequencyValue: frequencyValue.present
        ? frequencyValue.value
        : this.frequencyValue,
    periodUnit: periodUnit.present ? periodUnit.value : this.periodUnit,
    periodValue: periodValue.present ? periodValue.value : this.periodValue,
    repeatCount: repeatCount.present ? repeatCount.value : this.repeatCount,
    completedCount: completedCount ?? this.completedCount,
    status: status ?? this.status,
    notified: notified ?? this.notified,
    lastCompletedAt: lastCompletedAt.present
        ? lastCompletedAt.value
        : this.lastCompletedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    attachments: attachments.present ? attachments.value : this.attachments,
  );
  Reminder copyWithCompanion(RemindersCompanion data) {
    return Reminder(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      kind: data.kind.present ? data.kind.value : this.kind,
      category: data.category.present ? data.category.value : this.category,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      dueOdometer: data.dueOdometer.present
          ? data.dueOdometer.value
          : this.dueOdometer,
      time: data.time.present ? data.time.value : this.time,
      frequencyType: data.frequencyType.present
          ? data.frequencyType.value
          : this.frequencyType,
      frequencyValue: data.frequencyValue.present
          ? data.frequencyValue.value
          : this.frequencyValue,
      periodUnit: data.periodUnit.present
          ? data.periodUnit.value
          : this.periodUnit,
      periodValue: data.periodValue.present
          ? data.periodValue.value
          : this.periodValue,
      repeatCount: data.repeatCount.present
          ? data.repeatCount.value
          : this.repeatCount,
      completedCount: data.completedCount.present
          ? data.completedCount.value
          : this.completedCount,
      status: data.status.present ? data.status.value : this.status,
      notified: data.notified.present ? data.notified.value : this.notified,
      lastCompletedAt: data.lastCompletedAt.present
          ? data.lastCompletedAt.value
          : this.lastCompletedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      attachments: data.attachments.present
          ? data.attachments.value
          : this.attachments,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Reminder(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('kind: $kind, ')
          ..write('category: $category, ')
          ..write('dueDate: $dueDate, ')
          ..write('dueOdometer: $dueOdometer, ')
          ..write('time: $time, ')
          ..write('frequencyType: $frequencyType, ')
          ..write('frequencyValue: $frequencyValue, ')
          ..write('periodUnit: $periodUnit, ')
          ..write('periodValue: $periodValue, ')
          ..write('repeatCount: $repeatCount, ')
          ..write('completedCount: $completedCount, ')
          ..write('status: $status, ')
          ..write('notified: $notified, ')
          ..write('lastCompletedAt: $lastCompletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('attachments: $attachments')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    vehicleId,
    title,
    description,
    kind,
    category,
    dueDate,
    dueOdometer,
    time,
    frequencyType,
    frequencyValue,
    periodUnit,
    periodValue,
    repeatCount,
    completedCount,
    status,
    notified,
    lastCompletedAt,
    createdAt,
    updatedAt,
    attachments,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Reminder &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.title == this.title &&
          other.description == this.description &&
          other.kind == this.kind &&
          other.category == this.category &&
          other.dueDate == this.dueDate &&
          other.dueOdometer == this.dueOdometer &&
          other.time == this.time &&
          other.frequencyType == this.frequencyType &&
          other.frequencyValue == this.frequencyValue &&
          other.periodUnit == this.periodUnit &&
          other.periodValue == this.periodValue &&
          other.repeatCount == this.repeatCount &&
          other.completedCount == this.completedCount &&
          other.status == this.status &&
          other.notified == this.notified &&
          other.lastCompletedAt == this.lastCompletedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.attachments == this.attachments);
}

class RemindersCompanion extends UpdateCompanion<Reminder> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<String> title;
  final Value<String?> description;
  final Value<String?> kind;
  final Value<String?> category;
  final Value<String?> dueDate;
  final Value<int?> dueOdometer;
  final Value<String?> time;
  final Value<String?> frequencyType;
  final Value<int?> frequencyValue;
  final Value<String?> periodUnit;
  final Value<double?> periodValue;
  final Value<int?> repeatCount;
  final Value<int> completedCount;
  final Value<String> status;
  final Value<int> notified;
  final Value<String?> lastCompletedAt;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<String?> attachments;
  const RemindersCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.kind = const Value.absent(),
    this.category = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.dueOdometer = const Value.absent(),
    this.time = const Value.absent(),
    this.frequencyType = const Value.absent(),
    this.frequencyValue = const Value.absent(),
    this.periodUnit = const Value.absent(),
    this.periodValue = const Value.absent(),
    this.repeatCount = const Value.absent(),
    this.completedCount = const Value.absent(),
    this.status = const Value.absent(),
    this.notified = const Value.absent(),
    this.lastCompletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.attachments = const Value.absent(),
  });
  RemindersCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    required String title,
    this.description = const Value.absent(),
    this.kind = const Value.absent(),
    this.category = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.dueOdometer = const Value.absent(),
    this.time = const Value.absent(),
    this.frequencyType = const Value.absent(),
    this.frequencyValue = const Value.absent(),
    this.periodUnit = const Value.absent(),
    this.periodValue = const Value.absent(),
    this.repeatCount = const Value.absent(),
    this.completedCount = const Value.absent(),
    this.status = const Value.absent(),
    this.notified = const Value.absent(),
    this.lastCompletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.attachments = const Value.absent(),
  }) : vehicleId = Value(vehicleId),
       title = Value(title);
  static Insertable<Reminder> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? kind,
    Expression<String>? category,
    Expression<String>? dueDate,
    Expression<int>? dueOdometer,
    Expression<String>? time,
    Expression<String>? frequencyType,
    Expression<int>? frequencyValue,
    Expression<String>? periodUnit,
    Expression<double>? periodValue,
    Expression<int>? repeatCount,
    Expression<int>? completedCount,
    Expression<String>? status,
    Expression<int>? notified,
    Expression<String>? lastCompletedAt,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<String>? attachments,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (kind != null) 'kind': kind,
      if (category != null) 'category': category,
      if (dueDate != null) 'due_date': dueDate,
      if (dueOdometer != null) 'due_odometer': dueOdometer,
      if (time != null) 'time': time,
      if (frequencyType != null) 'frequency_type': frequencyType,
      if (frequencyValue != null) 'frequency_value': frequencyValue,
      if (periodUnit != null) 'period_unit': periodUnit,
      if (periodValue != null) 'period_value': periodValue,
      if (repeatCount != null) 'repeat_count': repeatCount,
      if (completedCount != null) 'completed_count': completedCount,
      if (status != null) 'status': status,
      if (notified != null) 'notified': notified,
      if (lastCompletedAt != null) 'last_completed_at': lastCompletedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (attachments != null) 'attachments': attachments,
    });
  }

  RemindersCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<String>? title,
    Value<String?>? description,
    Value<String?>? kind,
    Value<String?>? category,
    Value<String?>? dueDate,
    Value<int?>? dueOdometer,
    Value<String?>? time,
    Value<String?>? frequencyType,
    Value<int?>? frequencyValue,
    Value<String?>? periodUnit,
    Value<double?>? periodValue,
    Value<int?>? repeatCount,
    Value<int>? completedCount,
    Value<String>? status,
    Value<int>? notified,
    Value<String?>? lastCompletedAt,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<String?>? attachments,
  }) {
    return RemindersCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      title: title ?? this.title,
      description: description ?? this.description,
      kind: kind ?? this.kind,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
      dueOdometer: dueOdometer ?? this.dueOdometer,
      time: time ?? this.time,
      frequencyType: frequencyType ?? this.frequencyType,
      frequencyValue: frequencyValue ?? this.frequencyValue,
      periodUnit: periodUnit ?? this.periodUnit,
      periodValue: periodValue ?? this.periodValue,
      repeatCount: repeatCount ?? this.repeatCount,
      completedCount: completedCount ?? this.completedCount,
      status: status ?? this.status,
      notified: notified ?? this.notified,
      lastCompletedAt: lastCompletedAt ?? this.lastCompletedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      attachments: attachments ?? this.attachments,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<String>(dueDate.value);
    }
    if (dueOdometer.present) {
      map['due_odometer'] = Variable<int>(dueOdometer.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (frequencyType.present) {
      map['frequency_type'] = Variable<String>(frequencyType.value);
    }
    if (frequencyValue.present) {
      map['frequency_value'] = Variable<int>(frequencyValue.value);
    }
    if (periodUnit.present) {
      map['period_unit'] = Variable<String>(periodUnit.value);
    }
    if (periodValue.present) {
      map['period_value'] = Variable<double>(periodValue.value);
    }
    if (repeatCount.present) {
      map['repeat_count'] = Variable<int>(repeatCount.value);
    }
    if (completedCount.present) {
      map['completed_count'] = Variable<int>(completedCount.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (notified.present) {
      map['notified'] = Variable<int>(notified.value);
    }
    if (lastCompletedAt.present) {
      map['last_completed_at'] = Variable<String>(lastCompletedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (attachments.present) {
      map['attachments'] = Variable<String>(attachments.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemindersCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('kind: $kind, ')
          ..write('category: $category, ')
          ..write('dueDate: $dueDate, ')
          ..write('dueOdometer: $dueOdometer, ')
          ..write('time: $time, ')
          ..write('frequencyType: $frequencyType, ')
          ..write('frequencyValue: $frequencyValue, ')
          ..write('periodUnit: $periodUnit, ')
          ..write('periodValue: $periodValue, ')
          ..write('repeatCount: $repeatCount, ')
          ..write('completedCount: $completedCount, ')
          ..write('status: $status, ')
          ..write('notified: $notified, ')
          ..write('lastCompletedAt: $lastCompletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('attachments: $attachments')
          ..write(')'))
        .toString();
  }
}

class Routes extends Table with TableInfo<Routes, Route> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Routes(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _routeTypeMeta = const VerificationMeta(
    'routeType',
  );
  late final GeneratedColumn<String> routeType = GeneratedColumn<String>(
    'route_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'trip\'',
    defaultValue: const CustomExpression('\'trip\''),
  );
  static const VerificationMeta _originPlaceIdMeta = const VerificationMeta(
    'originPlaceId',
  );
  late final GeneratedColumn<int> originPlaceId = GeneratedColumn<int>(
    'origin_place_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  late final GeneratedColumn<String> startDate = GeneratedColumn<String>(
    'start_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _startTimeMeta = const VerificationMeta(
    'startTime',
  );
  late final GeneratedColumn<String> startTime = GeneratedColumn<String>(
    'start_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _startOdometerMeta = const VerificationMeta(
    'startOdometer',
  );
  late final GeneratedColumn<double> startOdometer = GeneratedColumn<double>(
    'start_odometer',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _destPlaceIdMeta = const VerificationMeta(
    'destPlaceId',
  );
  late final GeneratedColumn<int> destPlaceId = GeneratedColumn<int>(
    'dest_place_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _endDateMeta = const VerificationMeta(
    'endDate',
  );
  late final GeneratedColumn<String> endDate = GeneratedColumn<String>(
    'end_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _endTimeMeta = const VerificationMeta(
    'endTime',
  );
  late final GeneratedColumn<String> endTime = GeneratedColumn<String>(
    'end_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _endOdometerMeta = const VerificationMeta(
    'endOdometer',
  );
  late final GeneratedColumn<double> endOdometer = GeneratedColumn<double>(
    'end_odometer',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _distanceMeta = const VerificationMeta(
    'distance',
  );
  late final GeneratedColumn<double> distance = GeneratedColumn<double>(
    'distance',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  late final GeneratedColumn<double> total = GeneratedColumn<double>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _cargoTypeMeta = const VerificationMeta(
    'cargoType',
  );
  late final GeneratedColumn<String> cargoType = GeneratedColumn<String>(
    'cargo_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _contractorMeta = const VerificationMeta(
    'contractor',
  );
  late final GeneratedColumn<String> contractor = GeneratedColumn<String>(
    'contractor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _weightMeta = const VerificationMeta('weight');
  late final GeneratedColumn<double> weight = GeneratedColumn<double>(
    'weight',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _volumeMeta = const VerificationMeta('volume');
  late final GeneratedColumn<double> volume = GeneratedColumn<double>(
    'volume',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _freightValueMeta = const VerificationMeta(
    'freightValue',
  );
  late final GeneratedColumn<double> freightValue = GeneratedColumn<double>(
    'freight_value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _installmentsMeta = const VerificationMeta(
    'installments',
  );
  late final GeneratedColumn<int> installments = GeneratedColumn<int>(
    'installments',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _driverIdMeta = const VerificationMeta(
    'driverId',
  );
  late final GeneratedColumn<int> driverId = GeneratedColumn<int>(
    'driver_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _incomeMeta = const VerificationMeta('income');
  late final GeneratedColumn<double> income = GeneratedColumn<double>(
    'income',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _driverPayMeta = const VerificationMeta(
    'driverPay',
  );
  late final GeneratedColumn<double> driverPay = GeneratedColumn<double>(
    'driver_pay',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _attachmentsMeta = const VerificationMeta(
    'attachments',
  );
  late final GeneratedColumn<String> attachments = GeneratedColumn<String>(
    'attachments',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    routeType,
    originPlaceId,
    startDate,
    startTime,
    startOdometer,
    destPlaceId,
    endDate,
    endTime,
    endOdometer,
    distance,
    total,
    cargoType,
    contractor,
    unit,
    amount,
    weight,
    volume,
    freightValue,
    installments,
    driverId,
    income,
    driverPay,
    reason,
    notes,
    attachments,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Route> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('route_type')) {
      context.handle(
        _routeTypeMeta,
        routeType.isAcceptableOrUnknown(data['route_type']!, _routeTypeMeta),
      );
    }
    if (data.containsKey('origin_place_id')) {
      context.handle(
        _originPlaceIdMeta,
        originPlaceId.isAcceptableOrUnknown(
          data['origin_place_id']!,
          _originPlaceIdMeta,
        ),
      );
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    }
    if (data.containsKey('start_time')) {
      context.handle(
        _startTimeMeta,
        startTime.isAcceptableOrUnknown(data['start_time']!, _startTimeMeta),
      );
    }
    if (data.containsKey('start_odometer')) {
      context.handle(
        _startOdometerMeta,
        startOdometer.isAcceptableOrUnknown(
          data['start_odometer']!,
          _startOdometerMeta,
        ),
      );
    }
    if (data.containsKey('dest_place_id')) {
      context.handle(
        _destPlaceIdMeta,
        destPlaceId.isAcceptableOrUnknown(
          data['dest_place_id']!,
          _destPlaceIdMeta,
        ),
      );
    }
    if (data.containsKey('end_date')) {
      context.handle(
        _endDateMeta,
        endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta),
      );
    }
    if (data.containsKey('end_time')) {
      context.handle(
        _endTimeMeta,
        endTime.isAcceptableOrUnknown(data['end_time']!, _endTimeMeta),
      );
    }
    if (data.containsKey('end_odometer')) {
      context.handle(
        _endOdometerMeta,
        endOdometer.isAcceptableOrUnknown(
          data['end_odometer']!,
          _endOdometerMeta,
        ),
      );
    }
    if (data.containsKey('distance')) {
      context.handle(
        _distanceMeta,
        distance.isAcceptableOrUnknown(data['distance']!, _distanceMeta),
      );
    }
    if (data.containsKey('total')) {
      context.handle(
        _totalMeta,
        total.isAcceptableOrUnknown(data['total']!, _totalMeta),
      );
    }
    if (data.containsKey('cargo_type')) {
      context.handle(
        _cargoTypeMeta,
        cargoType.isAcceptableOrUnknown(data['cargo_type']!, _cargoTypeMeta),
      );
    }
    if (data.containsKey('contractor')) {
      context.handle(
        _contractorMeta,
        contractor.isAcceptableOrUnknown(data['contractor']!, _contractorMeta),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('weight')) {
      context.handle(
        _weightMeta,
        weight.isAcceptableOrUnknown(data['weight']!, _weightMeta),
      );
    }
    if (data.containsKey('volume')) {
      context.handle(
        _volumeMeta,
        volume.isAcceptableOrUnknown(data['volume']!, _volumeMeta),
      );
    }
    if (data.containsKey('freight_value')) {
      context.handle(
        _freightValueMeta,
        freightValue.isAcceptableOrUnknown(
          data['freight_value']!,
          _freightValueMeta,
        ),
      );
    }
    if (data.containsKey('installments')) {
      context.handle(
        _installmentsMeta,
        installments.isAcceptableOrUnknown(
          data['installments']!,
          _installmentsMeta,
        ),
      );
    }
    if (data.containsKey('driver_id')) {
      context.handle(
        _driverIdMeta,
        driverId.isAcceptableOrUnknown(data['driver_id']!, _driverIdMeta),
      );
    }
    if (data.containsKey('income')) {
      context.handle(
        _incomeMeta,
        income.isAcceptableOrUnknown(data['income']!, _incomeMeta),
      );
    }
    if (data.containsKey('driver_pay')) {
      context.handle(
        _driverPayMeta,
        driverPay.isAcceptableOrUnknown(data['driver_pay']!, _driverPayMeta),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('attachments')) {
      context.handle(
        _attachmentsMeta,
        attachments.isAcceptableOrUnknown(
          data['attachments']!,
          _attachmentsMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Route map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Route(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      routeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route_type'],
      )!,
      originPlaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}origin_place_id'],
      ),
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_date'],
      ),
      startTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_time'],
      ),
      startOdometer: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}start_odometer'],
      ),
      destPlaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dest_place_id'],
      ),
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_date'],
      ),
      endTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_time'],
      ),
      endOdometer: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}end_odometer'],
      ),
      distance: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}distance'],
      )!,
      total: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total'],
      )!,
      cargoType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cargo_type'],
      ),
      contractor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contractor'],
      ),
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
      weight: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}weight'],
      ),
      volume: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}volume'],
      ),
      freightValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}freight_value'],
      )!,
      installments: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installments'],
      ),
      driverId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}driver_id'],
      ),
      income: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}income'],
      )!,
      driverPay: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}driver_pay'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      attachments: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  Routes createAlias(String alias) {
    return Routes(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Route extends DataClass implements Insertable<Route> {
  final int id;
  final int vehicleId;
  final String routeType;
  final int? originPlaceId;
  final String? startDate;
  final String? startTime;
  final double? startOdometer;
  final int? destPlaceId;
  final String? endDate;
  final String? endTime;
  final double? endOdometer;
  final double distance;
  final double total;
  final String? cargoType;
  final String? contractor;
  final String? unit;
  final double amount;
  final double? weight;
  final double? volume;
  final double freightValue;
  final int? installments;
  final int? driverId;
  final double income;
  final double driverPay;
  final String? reason;
  final String? notes;
  final String? attachments;
  final String createdAt;
  const Route({
    required this.id,
    required this.vehicleId,
    required this.routeType,
    this.originPlaceId,
    this.startDate,
    this.startTime,
    this.startOdometer,
    this.destPlaceId,
    this.endDate,
    this.endTime,
    this.endOdometer,
    required this.distance,
    required this.total,
    this.cargoType,
    this.contractor,
    this.unit,
    required this.amount,
    this.weight,
    this.volume,
    required this.freightValue,
    this.installments,
    this.driverId,
    required this.income,
    required this.driverPay,
    this.reason,
    this.notes,
    this.attachments,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['route_type'] = Variable<String>(routeType);
    if (!nullToAbsent || originPlaceId != null) {
      map['origin_place_id'] = Variable<int>(originPlaceId);
    }
    if (!nullToAbsent || startDate != null) {
      map['start_date'] = Variable<String>(startDate);
    }
    if (!nullToAbsent || startTime != null) {
      map['start_time'] = Variable<String>(startTime);
    }
    if (!nullToAbsent || startOdometer != null) {
      map['start_odometer'] = Variable<double>(startOdometer);
    }
    if (!nullToAbsent || destPlaceId != null) {
      map['dest_place_id'] = Variable<int>(destPlaceId);
    }
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<String>(endDate);
    }
    if (!nullToAbsent || endTime != null) {
      map['end_time'] = Variable<String>(endTime);
    }
    if (!nullToAbsent || endOdometer != null) {
      map['end_odometer'] = Variable<double>(endOdometer);
    }
    map['distance'] = Variable<double>(distance);
    map['total'] = Variable<double>(total);
    if (!nullToAbsent || cargoType != null) {
      map['cargo_type'] = Variable<String>(cargoType);
    }
    if (!nullToAbsent || contractor != null) {
      map['contractor'] = Variable<String>(contractor);
    }
    if (!nullToAbsent || unit != null) {
      map['unit'] = Variable<String>(unit);
    }
    map['amount'] = Variable<double>(amount);
    if (!nullToAbsent || weight != null) {
      map['weight'] = Variable<double>(weight);
    }
    if (!nullToAbsent || volume != null) {
      map['volume'] = Variable<double>(volume);
    }
    map['freight_value'] = Variable<double>(freightValue);
    if (!nullToAbsent || installments != null) {
      map['installments'] = Variable<int>(installments);
    }
    if (!nullToAbsent || driverId != null) {
      map['driver_id'] = Variable<int>(driverId);
    }
    map['income'] = Variable<double>(income);
    map['driver_pay'] = Variable<double>(driverPay);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || attachments != null) {
      map['attachments'] = Variable<String>(attachments);
    }
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  RoutesCompanion toCompanion(bool nullToAbsent) {
    return RoutesCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      routeType: Value(routeType),
      originPlaceId: originPlaceId == null && nullToAbsent
          ? const Value.absent()
          : Value(originPlaceId),
      startDate: startDate == null && nullToAbsent
          ? const Value.absent()
          : Value(startDate),
      startTime: startTime == null && nullToAbsent
          ? const Value.absent()
          : Value(startTime),
      startOdometer: startOdometer == null && nullToAbsent
          ? const Value.absent()
          : Value(startOdometer),
      destPlaceId: destPlaceId == null && nullToAbsent
          ? const Value.absent()
          : Value(destPlaceId),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      endTime: endTime == null && nullToAbsent
          ? const Value.absent()
          : Value(endTime),
      endOdometer: endOdometer == null && nullToAbsent
          ? const Value.absent()
          : Value(endOdometer),
      distance: Value(distance),
      total: Value(total),
      cargoType: cargoType == null && nullToAbsent
          ? const Value.absent()
          : Value(cargoType),
      contractor: contractor == null && nullToAbsent
          ? const Value.absent()
          : Value(contractor),
      unit: unit == null && nullToAbsent ? const Value.absent() : Value(unit),
      amount: Value(amount),
      weight: weight == null && nullToAbsent
          ? const Value.absent()
          : Value(weight),
      volume: volume == null && nullToAbsent
          ? const Value.absent()
          : Value(volume),
      freightValue: Value(freightValue),
      installments: installments == null && nullToAbsent
          ? const Value.absent()
          : Value(installments),
      driverId: driverId == null && nullToAbsent
          ? const Value.absent()
          : Value(driverId),
      income: Value(income),
      driverPay: Value(driverPay),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      attachments: attachments == null && nullToAbsent
          ? const Value.absent()
          : Value(attachments),
      createdAt: Value(createdAt),
    );
  }

  factory Route.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Route(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      routeType: serializer.fromJson<String>(json['route_type']),
      originPlaceId: serializer.fromJson<int?>(json['origin_place_id']),
      startDate: serializer.fromJson<String?>(json['start_date']),
      startTime: serializer.fromJson<String?>(json['start_time']),
      startOdometer: serializer.fromJson<double?>(json['start_odometer']),
      destPlaceId: serializer.fromJson<int?>(json['dest_place_id']),
      endDate: serializer.fromJson<String?>(json['end_date']),
      endTime: serializer.fromJson<String?>(json['end_time']),
      endOdometer: serializer.fromJson<double?>(json['end_odometer']),
      distance: serializer.fromJson<double>(json['distance']),
      total: serializer.fromJson<double>(json['total']),
      cargoType: serializer.fromJson<String?>(json['cargo_type']),
      contractor: serializer.fromJson<String?>(json['contractor']),
      unit: serializer.fromJson<String?>(json['unit']),
      amount: serializer.fromJson<double>(json['amount']),
      weight: serializer.fromJson<double?>(json['weight']),
      volume: serializer.fromJson<double?>(json['volume']),
      freightValue: serializer.fromJson<double>(json['freight_value']),
      installments: serializer.fromJson<int?>(json['installments']),
      driverId: serializer.fromJson<int?>(json['driver_id']),
      income: serializer.fromJson<double>(json['income']),
      driverPay: serializer.fromJson<double>(json['driver_pay']),
      reason: serializer.fromJson<String?>(json['reason']),
      notes: serializer.fromJson<String?>(json['notes']),
      attachments: serializer.fromJson<String?>(json['attachments']),
      createdAt: serializer.fromJson<String>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'route_type': serializer.toJson<String>(routeType),
      'origin_place_id': serializer.toJson<int?>(originPlaceId),
      'start_date': serializer.toJson<String?>(startDate),
      'start_time': serializer.toJson<String?>(startTime),
      'start_odometer': serializer.toJson<double?>(startOdometer),
      'dest_place_id': serializer.toJson<int?>(destPlaceId),
      'end_date': serializer.toJson<String?>(endDate),
      'end_time': serializer.toJson<String?>(endTime),
      'end_odometer': serializer.toJson<double?>(endOdometer),
      'distance': serializer.toJson<double>(distance),
      'total': serializer.toJson<double>(total),
      'cargo_type': serializer.toJson<String?>(cargoType),
      'contractor': serializer.toJson<String?>(contractor),
      'unit': serializer.toJson<String?>(unit),
      'amount': serializer.toJson<double>(amount),
      'weight': serializer.toJson<double?>(weight),
      'volume': serializer.toJson<double?>(volume),
      'freight_value': serializer.toJson<double>(freightValue),
      'installments': serializer.toJson<int?>(installments),
      'driver_id': serializer.toJson<int?>(driverId),
      'income': serializer.toJson<double>(income),
      'driver_pay': serializer.toJson<double>(driverPay),
      'reason': serializer.toJson<String?>(reason),
      'notes': serializer.toJson<String?>(notes),
      'attachments': serializer.toJson<String?>(attachments),
      'created_at': serializer.toJson<String>(createdAt),
    };
  }

  Route copyWith({
    int? id,
    int? vehicleId,
    String? routeType,
    Value<int?> originPlaceId = const Value.absent(),
    Value<String?> startDate = const Value.absent(),
    Value<String?> startTime = const Value.absent(),
    Value<double?> startOdometer = const Value.absent(),
    Value<int?> destPlaceId = const Value.absent(),
    Value<String?> endDate = const Value.absent(),
    Value<String?> endTime = const Value.absent(),
    Value<double?> endOdometer = const Value.absent(),
    double? distance,
    double? total,
    Value<String?> cargoType = const Value.absent(),
    Value<String?> contractor = const Value.absent(),
    Value<String?> unit = const Value.absent(),
    double? amount,
    Value<double?> weight = const Value.absent(),
    Value<double?> volume = const Value.absent(),
    double? freightValue,
    Value<int?> installments = const Value.absent(),
    Value<int?> driverId = const Value.absent(),
    double? income,
    double? driverPay,
    Value<String?> reason = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> attachments = const Value.absent(),
    String? createdAt,
  }) => Route(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    routeType: routeType ?? this.routeType,
    originPlaceId: originPlaceId.present
        ? originPlaceId.value
        : this.originPlaceId,
    startDate: startDate.present ? startDate.value : this.startDate,
    startTime: startTime.present ? startTime.value : this.startTime,
    startOdometer: startOdometer.present
        ? startOdometer.value
        : this.startOdometer,
    destPlaceId: destPlaceId.present ? destPlaceId.value : this.destPlaceId,
    endDate: endDate.present ? endDate.value : this.endDate,
    endTime: endTime.present ? endTime.value : this.endTime,
    endOdometer: endOdometer.present ? endOdometer.value : this.endOdometer,
    distance: distance ?? this.distance,
    total: total ?? this.total,
    cargoType: cargoType.present ? cargoType.value : this.cargoType,
    contractor: contractor.present ? contractor.value : this.contractor,
    unit: unit.present ? unit.value : this.unit,
    amount: amount ?? this.amount,
    weight: weight.present ? weight.value : this.weight,
    volume: volume.present ? volume.value : this.volume,
    freightValue: freightValue ?? this.freightValue,
    installments: installments.present ? installments.value : this.installments,
    driverId: driverId.present ? driverId.value : this.driverId,
    income: income ?? this.income,
    driverPay: driverPay ?? this.driverPay,
    reason: reason.present ? reason.value : this.reason,
    notes: notes.present ? notes.value : this.notes,
    attachments: attachments.present ? attachments.value : this.attachments,
    createdAt: createdAt ?? this.createdAt,
  );
  Route copyWithCompanion(RoutesCompanion data) {
    return Route(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      routeType: data.routeType.present ? data.routeType.value : this.routeType,
      originPlaceId: data.originPlaceId.present
          ? data.originPlaceId.value
          : this.originPlaceId,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      startTime: data.startTime.present ? data.startTime.value : this.startTime,
      startOdometer: data.startOdometer.present
          ? data.startOdometer.value
          : this.startOdometer,
      destPlaceId: data.destPlaceId.present
          ? data.destPlaceId.value
          : this.destPlaceId,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      endTime: data.endTime.present ? data.endTime.value : this.endTime,
      endOdometer: data.endOdometer.present
          ? data.endOdometer.value
          : this.endOdometer,
      distance: data.distance.present ? data.distance.value : this.distance,
      total: data.total.present ? data.total.value : this.total,
      cargoType: data.cargoType.present ? data.cargoType.value : this.cargoType,
      contractor: data.contractor.present
          ? data.contractor.value
          : this.contractor,
      unit: data.unit.present ? data.unit.value : this.unit,
      amount: data.amount.present ? data.amount.value : this.amount,
      weight: data.weight.present ? data.weight.value : this.weight,
      volume: data.volume.present ? data.volume.value : this.volume,
      freightValue: data.freightValue.present
          ? data.freightValue.value
          : this.freightValue,
      installments: data.installments.present
          ? data.installments.value
          : this.installments,
      driverId: data.driverId.present ? data.driverId.value : this.driverId,
      income: data.income.present ? data.income.value : this.income,
      driverPay: data.driverPay.present ? data.driverPay.value : this.driverPay,
      reason: data.reason.present ? data.reason.value : this.reason,
      notes: data.notes.present ? data.notes.value : this.notes,
      attachments: data.attachments.present
          ? data.attachments.value
          : this.attachments,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Route(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('routeType: $routeType, ')
          ..write('originPlaceId: $originPlaceId, ')
          ..write('startDate: $startDate, ')
          ..write('startTime: $startTime, ')
          ..write('startOdometer: $startOdometer, ')
          ..write('destPlaceId: $destPlaceId, ')
          ..write('endDate: $endDate, ')
          ..write('endTime: $endTime, ')
          ..write('endOdometer: $endOdometer, ')
          ..write('distance: $distance, ')
          ..write('total: $total, ')
          ..write('cargoType: $cargoType, ')
          ..write('contractor: $contractor, ')
          ..write('unit: $unit, ')
          ..write('amount: $amount, ')
          ..write('weight: $weight, ')
          ..write('volume: $volume, ')
          ..write('freightValue: $freightValue, ')
          ..write('installments: $installments, ')
          ..write('driverId: $driverId, ')
          ..write('income: $income, ')
          ..write('driverPay: $driverPay, ')
          ..write('reason: $reason, ')
          ..write('notes: $notes, ')
          ..write('attachments: $attachments, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    vehicleId,
    routeType,
    originPlaceId,
    startDate,
    startTime,
    startOdometer,
    destPlaceId,
    endDate,
    endTime,
    endOdometer,
    distance,
    total,
    cargoType,
    contractor,
    unit,
    amount,
    weight,
    volume,
    freightValue,
    installments,
    driverId,
    income,
    driverPay,
    reason,
    notes,
    attachments,
    createdAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Route &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.routeType == this.routeType &&
          other.originPlaceId == this.originPlaceId &&
          other.startDate == this.startDate &&
          other.startTime == this.startTime &&
          other.startOdometer == this.startOdometer &&
          other.destPlaceId == this.destPlaceId &&
          other.endDate == this.endDate &&
          other.endTime == this.endTime &&
          other.endOdometer == this.endOdometer &&
          other.distance == this.distance &&
          other.total == this.total &&
          other.cargoType == this.cargoType &&
          other.contractor == this.contractor &&
          other.unit == this.unit &&
          other.amount == this.amount &&
          other.weight == this.weight &&
          other.volume == this.volume &&
          other.freightValue == this.freightValue &&
          other.installments == this.installments &&
          other.driverId == this.driverId &&
          other.income == this.income &&
          other.driverPay == this.driverPay &&
          other.reason == this.reason &&
          other.notes == this.notes &&
          other.attachments == this.attachments &&
          other.createdAt == this.createdAt);
}

class RoutesCompanion extends UpdateCompanion<Route> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<String> routeType;
  final Value<int?> originPlaceId;
  final Value<String?> startDate;
  final Value<String?> startTime;
  final Value<double?> startOdometer;
  final Value<int?> destPlaceId;
  final Value<String?> endDate;
  final Value<String?> endTime;
  final Value<double?> endOdometer;
  final Value<double> distance;
  final Value<double> total;
  final Value<String?> cargoType;
  final Value<String?> contractor;
  final Value<String?> unit;
  final Value<double> amount;
  final Value<double?> weight;
  final Value<double?> volume;
  final Value<double> freightValue;
  final Value<int?> installments;
  final Value<int?> driverId;
  final Value<double> income;
  final Value<double> driverPay;
  final Value<String?> reason;
  final Value<String?> notes;
  final Value<String?> attachments;
  final Value<String> createdAt;
  const RoutesCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.routeType = const Value.absent(),
    this.originPlaceId = const Value.absent(),
    this.startDate = const Value.absent(),
    this.startTime = const Value.absent(),
    this.startOdometer = const Value.absent(),
    this.destPlaceId = const Value.absent(),
    this.endDate = const Value.absent(),
    this.endTime = const Value.absent(),
    this.endOdometer = const Value.absent(),
    this.distance = const Value.absent(),
    this.total = const Value.absent(),
    this.cargoType = const Value.absent(),
    this.contractor = const Value.absent(),
    this.unit = const Value.absent(),
    this.amount = const Value.absent(),
    this.weight = const Value.absent(),
    this.volume = const Value.absent(),
    this.freightValue = const Value.absent(),
    this.installments = const Value.absent(),
    this.driverId = const Value.absent(),
    this.income = const Value.absent(),
    this.driverPay = const Value.absent(),
    this.reason = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachments = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  RoutesCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    this.routeType = const Value.absent(),
    this.originPlaceId = const Value.absent(),
    this.startDate = const Value.absent(),
    this.startTime = const Value.absent(),
    this.startOdometer = const Value.absent(),
    this.destPlaceId = const Value.absent(),
    this.endDate = const Value.absent(),
    this.endTime = const Value.absent(),
    this.endOdometer = const Value.absent(),
    this.distance = const Value.absent(),
    this.total = const Value.absent(),
    this.cargoType = const Value.absent(),
    this.contractor = const Value.absent(),
    this.unit = const Value.absent(),
    this.amount = const Value.absent(),
    this.weight = const Value.absent(),
    this.volume = const Value.absent(),
    this.freightValue = const Value.absent(),
    this.installments = const Value.absent(),
    this.driverId = const Value.absent(),
    this.income = const Value.absent(),
    this.driverPay = const Value.absent(),
    this.reason = const Value.absent(),
    this.notes = const Value.absent(),
    this.attachments = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : vehicleId = Value(vehicleId);
  static Insertable<Route> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? routeType,
    Expression<int>? originPlaceId,
    Expression<String>? startDate,
    Expression<String>? startTime,
    Expression<double>? startOdometer,
    Expression<int>? destPlaceId,
    Expression<String>? endDate,
    Expression<String>? endTime,
    Expression<double>? endOdometer,
    Expression<double>? distance,
    Expression<double>? total,
    Expression<String>? cargoType,
    Expression<String>? contractor,
    Expression<String>? unit,
    Expression<double>? amount,
    Expression<double>? weight,
    Expression<double>? volume,
    Expression<double>? freightValue,
    Expression<int>? installments,
    Expression<int>? driverId,
    Expression<double>? income,
    Expression<double>? driverPay,
    Expression<String>? reason,
    Expression<String>? notes,
    Expression<String>? attachments,
    Expression<String>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (routeType != null) 'route_type': routeType,
      if (originPlaceId != null) 'origin_place_id': originPlaceId,
      if (startDate != null) 'start_date': startDate,
      if (startTime != null) 'start_time': startTime,
      if (startOdometer != null) 'start_odometer': startOdometer,
      if (destPlaceId != null) 'dest_place_id': destPlaceId,
      if (endDate != null) 'end_date': endDate,
      if (endTime != null) 'end_time': endTime,
      if (endOdometer != null) 'end_odometer': endOdometer,
      if (distance != null) 'distance': distance,
      if (total != null) 'total': total,
      if (cargoType != null) 'cargo_type': cargoType,
      if (contractor != null) 'contractor': contractor,
      if (unit != null) 'unit': unit,
      if (amount != null) 'amount': amount,
      if (weight != null) 'weight': weight,
      if (volume != null) 'volume': volume,
      if (freightValue != null) 'freight_value': freightValue,
      if (installments != null) 'installments': installments,
      if (driverId != null) 'driver_id': driverId,
      if (income != null) 'income': income,
      if (driverPay != null) 'driver_pay': driverPay,
      if (reason != null) 'reason': reason,
      if (notes != null) 'notes': notes,
      if (attachments != null) 'attachments': attachments,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  RoutesCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<String>? routeType,
    Value<int?>? originPlaceId,
    Value<String?>? startDate,
    Value<String?>? startTime,
    Value<double?>? startOdometer,
    Value<int?>? destPlaceId,
    Value<String?>? endDate,
    Value<String?>? endTime,
    Value<double?>? endOdometer,
    Value<double>? distance,
    Value<double>? total,
    Value<String?>? cargoType,
    Value<String?>? contractor,
    Value<String?>? unit,
    Value<double>? amount,
    Value<double?>? weight,
    Value<double?>? volume,
    Value<double>? freightValue,
    Value<int?>? installments,
    Value<int?>? driverId,
    Value<double>? income,
    Value<double>? driverPay,
    Value<String?>? reason,
    Value<String?>? notes,
    Value<String?>? attachments,
    Value<String>? createdAt,
  }) {
    return RoutesCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      routeType: routeType ?? this.routeType,
      originPlaceId: originPlaceId ?? this.originPlaceId,
      startDate: startDate ?? this.startDate,
      startTime: startTime ?? this.startTime,
      startOdometer: startOdometer ?? this.startOdometer,
      destPlaceId: destPlaceId ?? this.destPlaceId,
      endDate: endDate ?? this.endDate,
      endTime: endTime ?? this.endTime,
      endOdometer: endOdometer ?? this.endOdometer,
      distance: distance ?? this.distance,
      total: total ?? this.total,
      cargoType: cargoType ?? this.cargoType,
      contractor: contractor ?? this.contractor,
      unit: unit ?? this.unit,
      amount: amount ?? this.amount,
      weight: weight ?? this.weight,
      volume: volume ?? this.volume,
      freightValue: freightValue ?? this.freightValue,
      installments: installments ?? this.installments,
      driverId: driverId ?? this.driverId,
      income: income ?? this.income,
      driverPay: driverPay ?? this.driverPay,
      reason: reason ?? this.reason,
      notes: notes ?? this.notes,
      attachments: attachments ?? this.attachments,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (routeType.present) {
      map['route_type'] = Variable<String>(routeType.value);
    }
    if (originPlaceId.present) {
      map['origin_place_id'] = Variable<int>(originPlaceId.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(startDate.value);
    }
    if (startTime.present) {
      map['start_time'] = Variable<String>(startTime.value);
    }
    if (startOdometer.present) {
      map['start_odometer'] = Variable<double>(startOdometer.value);
    }
    if (destPlaceId.present) {
      map['dest_place_id'] = Variable<int>(destPlaceId.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<String>(endDate.value);
    }
    if (endTime.present) {
      map['end_time'] = Variable<String>(endTime.value);
    }
    if (endOdometer.present) {
      map['end_odometer'] = Variable<double>(endOdometer.value);
    }
    if (distance.present) {
      map['distance'] = Variable<double>(distance.value);
    }
    if (total.present) {
      map['total'] = Variable<double>(total.value);
    }
    if (cargoType.present) {
      map['cargo_type'] = Variable<String>(cargoType.value);
    }
    if (contractor.present) {
      map['contractor'] = Variable<String>(contractor.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (weight.present) {
      map['weight'] = Variable<double>(weight.value);
    }
    if (volume.present) {
      map['volume'] = Variable<double>(volume.value);
    }
    if (freightValue.present) {
      map['freight_value'] = Variable<double>(freightValue.value);
    }
    if (installments.present) {
      map['installments'] = Variable<int>(installments.value);
    }
    if (driverId.present) {
      map['driver_id'] = Variable<int>(driverId.value);
    }
    if (income.present) {
      map['income'] = Variable<double>(income.value);
    }
    if (driverPay.present) {
      map['driver_pay'] = Variable<double>(driverPay.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (attachments.present) {
      map['attachments'] = Variable<String>(attachments.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutesCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('routeType: $routeType, ')
          ..write('originPlaceId: $originPlaceId, ')
          ..write('startDate: $startDate, ')
          ..write('startTime: $startTime, ')
          ..write('startOdometer: $startOdometer, ')
          ..write('destPlaceId: $destPlaceId, ')
          ..write('endDate: $endDate, ')
          ..write('endTime: $endTime, ')
          ..write('endOdometer: $endOdometer, ')
          ..write('distance: $distance, ')
          ..write('total: $total, ')
          ..write('cargoType: $cargoType, ')
          ..write('contractor: $contractor, ')
          ..write('unit: $unit, ')
          ..write('amount: $amount, ')
          ..write('weight: $weight, ')
          ..write('volume: $volume, ')
          ..write('freightValue: $freightValue, ')
          ..write('installments: $installments, ')
          ..write('driverId: $driverId, ')
          ..write('income: $income, ')
          ..write('driverPay: $driverPay, ')
          ..write('reason: $reason, ')
          ..write('notes: $notes, ')
          ..write('attachments: $attachments, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class SafetyCheckPlans extends Table
    with TableInfo<SafetyCheckPlans, SafetyCheckPlan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SafetyCheckPlans(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _logIntervalMeta = const VerificationMeta(
    'logInterval',
  );
  late final GeneratedColumn<int> logInterval = GeneratedColumn<int>(
    'log_interval',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _dayIntervalMeta = const VerificationMeta(
    'dayInterval',
  );
  late final GeneratedColumn<int> dayInterval = GeneratedColumn<int>(
    'day_interval',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _lastCheckedAtMeta = const VerificationMeta(
    'lastCheckedAt',
  );
  late final GeneratedColumn<String> lastCheckedAt = GeneratedColumn<String>(
    'last_checked_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _logCursorMeta = const VerificationMeta(
    'logCursor',
  );
  late final GeneratedColumn<String> logCursor = GeneratedColumn<String>(
    'log_cursor',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _reminderIdMeta = const VerificationMeta(
    'reminderId',
  );
  late final GeneratedColumn<int> reminderId = GeneratedColumn<int>(
    'reminder_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'REFERENCES reminders(id) ON DELETE SET NULL',
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  late final GeneratedColumn<int> enabled = GeneratedColumn<int>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    kind,
    logInterval,
    dayInterval,
    lastCheckedAt,
    logCursor,
    reminderId,
    enabled,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'safety_check_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<SafetyCheckPlan> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('log_interval')) {
      context.handle(
        _logIntervalMeta,
        logInterval.isAcceptableOrUnknown(
          data['log_interval']!,
          _logIntervalMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_logIntervalMeta);
    }
    if (data.containsKey('day_interval')) {
      context.handle(
        _dayIntervalMeta,
        dayInterval.isAcceptableOrUnknown(
          data['day_interval']!,
          _dayIntervalMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dayIntervalMeta);
    }
    if (data.containsKey('last_checked_at')) {
      context.handle(
        _lastCheckedAtMeta,
        lastCheckedAt.isAcceptableOrUnknown(
          data['last_checked_at']!,
          _lastCheckedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastCheckedAtMeta);
    }
    if (data.containsKey('log_cursor')) {
      context.handle(
        _logCursorMeta,
        logCursor.isAcceptableOrUnknown(data['log_cursor']!, _logCursorMeta),
      );
    } else if (isInserting) {
      context.missing(_logCursorMeta);
    }
    if (data.containsKey('reminder_id')) {
      context.handle(
        _reminderIdMeta,
        reminderId.isAcceptableOrUnknown(data['reminder_id']!, _reminderIdMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {vehicleId, kind},
  ];
  @override
  SafetyCheckPlan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SafetyCheckPlan(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      logInterval: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}log_interval'],
      )!,
      dayInterval: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_interval'],
      )!,
      lastCheckedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_checked_at'],
      )!,
      logCursor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}log_cursor'],
      )!,
      reminderId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder_id'],
      ),
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}enabled'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  SafetyCheckPlans createAlias(String alias) {
    return SafetyCheckPlans(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE (vehicle_id, kind)'];
  @override
  bool get dontWriteConstraints => true;
}

class SafetyCheckPlan extends DataClass implements Insertable<SafetyCheckPlan> {
  final int id;
  final int vehicleId;
  final String kind;
  final int logInterval;
  final int dayInterval;
  final String lastCheckedAt;
  final String logCursor;
  final int? reminderId;
  final int enabled;
  final String createdAt;
  final String updatedAt;
  const SafetyCheckPlan({
    required this.id,
    required this.vehicleId,
    required this.kind,
    required this.logInterval,
    required this.dayInterval,
    required this.lastCheckedAt,
    required this.logCursor,
    this.reminderId,
    required this.enabled,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['kind'] = Variable<String>(kind);
    map['log_interval'] = Variable<int>(logInterval);
    map['day_interval'] = Variable<int>(dayInterval);
    map['last_checked_at'] = Variable<String>(lastCheckedAt);
    map['log_cursor'] = Variable<String>(logCursor);
    if (!nullToAbsent || reminderId != null) {
      map['reminder_id'] = Variable<int>(reminderId);
    }
    map['enabled'] = Variable<int>(enabled);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  SafetyCheckPlansCompanion toCompanion(bool nullToAbsent) {
    return SafetyCheckPlansCompanion(
      id: Value(id),
      vehicleId: Value(vehicleId),
      kind: Value(kind),
      logInterval: Value(logInterval),
      dayInterval: Value(dayInterval),
      lastCheckedAt: Value(lastCheckedAt),
      logCursor: Value(logCursor),
      reminderId: reminderId == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderId),
      enabled: Value(enabled),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SafetyCheckPlan.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SafetyCheckPlan(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      kind: serializer.fromJson<String>(json['kind']),
      logInterval: serializer.fromJson<int>(json['log_interval']),
      dayInterval: serializer.fromJson<int>(json['day_interval']),
      lastCheckedAt: serializer.fromJson<String>(json['last_checked_at']),
      logCursor: serializer.fromJson<String>(json['log_cursor']),
      reminderId: serializer.fromJson<int?>(json['reminder_id']),
      enabled: serializer.fromJson<int>(json['enabled']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'kind': serializer.toJson<String>(kind),
      'log_interval': serializer.toJson<int>(logInterval),
      'day_interval': serializer.toJson<int>(dayInterval),
      'last_checked_at': serializer.toJson<String>(lastCheckedAt),
      'log_cursor': serializer.toJson<String>(logCursor),
      'reminder_id': serializer.toJson<int?>(reminderId),
      'enabled': serializer.toJson<int>(enabled),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
    };
  }

  SafetyCheckPlan copyWith({
    int? id,
    int? vehicleId,
    String? kind,
    int? logInterval,
    int? dayInterval,
    String? lastCheckedAt,
    String? logCursor,
    Value<int?> reminderId = const Value.absent(),
    int? enabled,
    String? createdAt,
    String? updatedAt,
  }) => SafetyCheckPlan(
    id: id ?? this.id,
    vehicleId: vehicleId ?? this.vehicleId,
    kind: kind ?? this.kind,
    logInterval: logInterval ?? this.logInterval,
    dayInterval: dayInterval ?? this.dayInterval,
    lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    logCursor: logCursor ?? this.logCursor,
    reminderId: reminderId.present ? reminderId.value : this.reminderId,
    enabled: enabled ?? this.enabled,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SafetyCheckPlan copyWithCompanion(SafetyCheckPlansCompanion data) {
    return SafetyCheckPlan(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      kind: data.kind.present ? data.kind.value : this.kind,
      logInterval: data.logInterval.present
          ? data.logInterval.value
          : this.logInterval,
      dayInterval: data.dayInterval.present
          ? data.dayInterval.value
          : this.dayInterval,
      lastCheckedAt: data.lastCheckedAt.present
          ? data.lastCheckedAt.value
          : this.lastCheckedAt,
      logCursor: data.logCursor.present ? data.logCursor.value : this.logCursor,
      reminderId: data.reminderId.present
          ? data.reminderId.value
          : this.reminderId,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SafetyCheckPlan(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('kind: $kind, ')
          ..write('logInterval: $logInterval, ')
          ..write('dayInterval: $dayInterval, ')
          ..write('lastCheckedAt: $lastCheckedAt, ')
          ..write('logCursor: $logCursor, ')
          ..write('reminderId: $reminderId, ')
          ..write('enabled: $enabled, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehicleId,
    kind,
    logInterval,
    dayInterval,
    lastCheckedAt,
    logCursor,
    reminderId,
    enabled,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SafetyCheckPlan &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.kind == this.kind &&
          other.logInterval == this.logInterval &&
          other.dayInterval == this.dayInterval &&
          other.lastCheckedAt == this.lastCheckedAt &&
          other.logCursor == this.logCursor &&
          other.reminderId == this.reminderId &&
          other.enabled == this.enabled &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SafetyCheckPlansCompanion extends UpdateCompanion<SafetyCheckPlan> {
  final Value<int> id;
  final Value<int> vehicleId;
  final Value<String> kind;
  final Value<int> logInterval;
  final Value<int> dayInterval;
  final Value<String> lastCheckedAt;
  final Value<String> logCursor;
  final Value<int?> reminderId;
  final Value<int> enabled;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  const SafetyCheckPlansCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.kind = const Value.absent(),
    this.logInterval = const Value.absent(),
    this.dayInterval = const Value.absent(),
    this.lastCheckedAt = const Value.absent(),
    this.logCursor = const Value.absent(),
    this.reminderId = const Value.absent(),
    this.enabled = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  SafetyCheckPlansCompanion.insert({
    this.id = const Value.absent(),
    required int vehicleId,
    required String kind,
    required int logInterval,
    required int dayInterval,
    required String lastCheckedAt,
    required String logCursor,
    this.reminderId = const Value.absent(),
    this.enabled = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : vehicleId = Value(vehicleId),
       kind = Value(kind),
       logInterval = Value(logInterval),
       dayInterval = Value(dayInterval),
       lastCheckedAt = Value(lastCheckedAt),
       logCursor = Value(logCursor);
  static Insertable<SafetyCheckPlan> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? kind,
    Expression<int>? logInterval,
    Expression<int>? dayInterval,
    Expression<String>? lastCheckedAt,
    Expression<String>? logCursor,
    Expression<int>? reminderId,
    Expression<int>? enabled,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (kind != null) 'kind': kind,
      if (logInterval != null) 'log_interval': logInterval,
      if (dayInterval != null) 'day_interval': dayInterval,
      if (lastCheckedAt != null) 'last_checked_at': lastCheckedAt,
      if (logCursor != null) 'log_cursor': logCursor,
      if (reminderId != null) 'reminder_id': reminderId,
      if (enabled != null) 'enabled': enabled,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  SafetyCheckPlansCompanion copyWith({
    Value<int>? id,
    Value<int>? vehicleId,
    Value<String>? kind,
    Value<int>? logInterval,
    Value<int>? dayInterval,
    Value<String>? lastCheckedAt,
    Value<String>? logCursor,
    Value<int?>? reminderId,
    Value<int>? enabled,
    Value<String>? createdAt,
    Value<String>? updatedAt,
  }) {
    return SafetyCheckPlansCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      kind: kind ?? this.kind,
      logInterval: logInterval ?? this.logInterval,
      dayInterval: dayInterval ?? this.dayInterval,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      logCursor: logCursor ?? this.logCursor,
      reminderId: reminderId ?? this.reminderId,
      enabled: enabled ?? this.enabled,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (logInterval.present) {
      map['log_interval'] = Variable<int>(logInterval.value);
    }
    if (dayInterval.present) {
      map['day_interval'] = Variable<int>(dayInterval.value);
    }
    if (lastCheckedAt.present) {
      map['last_checked_at'] = Variable<String>(lastCheckedAt.value);
    }
    if (logCursor.present) {
      map['log_cursor'] = Variable<String>(logCursor.value);
    }
    if (reminderId.present) {
      map['reminder_id'] = Variable<int>(reminderId.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<int>(enabled.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SafetyCheckPlansCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('kind: $kind, ')
          ..write('logInterval: $logInterval, ')
          ..write('dayInterval: $dayInterval, ')
          ..write('lastCheckedAt: $lastCheckedAt, ')
          ..write('logCursor: $logCursor, ')
          ..write('reminderId: $reminderId, ')
          ..write('enabled: $enabled, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class ScanJobs extends Table with TableInfo<ScanJobs, ScanJob> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ScanJobs(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'REFERENCES vehicles(id) ON DELETE SET NULL',
  );
  static const VerificationMeta _jobTypeMeta = const VerificationMeta(
    'jobType',
  );
  late final GeneratedColumn<String> jobType = GeneratedColumn<String>(
    'job_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'pending\'',
    defaultValue: const CustomExpression('\'pending\''),
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _resultMeta = const VerificationMeta('result');
  late final GeneratedColumn<String> result = GeneratedColumn<String>(
    'result',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  late final GeneratedColumn<String> startedAt = GeneratedColumn<String>(
    'started_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  late final GeneratedColumn<String> finishedAt = GeneratedColumn<String>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    vehicleId,
    jobType,
    status,
    payload,
    result,
    startedAt,
    finishedAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scan_jobs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScanJob> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    }
    if (data.containsKey('job_type')) {
      context.handle(
        _jobTypeMeta,
        jobType.isAcceptableOrUnknown(data['job_type']!, _jobTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_jobTypeMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    }
    if (data.containsKey('result')) {
      context.handle(
        _resultMeta,
        result.isAcceptableOrUnknown(data['result']!, _resultMeta),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScanJob map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScanJob(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      ),
      jobType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}job_type'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      ),
      result: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result'],
      ),
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}started_at'],
      ),
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}finished_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  ScanJobs createAlias(String alias) {
    return ScanJobs(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ScanJob extends DataClass implements Insertable<ScanJob> {
  final int id;
  final int? vehicleId;
  final String jobType;
  final String status;
  final String? payload;
  final String? result;
  final String? startedAt;
  final String? finishedAt;
  final String createdAt;
  final String updatedAt;
  const ScanJob({
    required this.id,
    this.vehicleId,
    required this.jobType,
    required this.status,
    this.payload,
    this.result,
    this.startedAt,
    this.finishedAt,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || vehicleId != null) {
      map['vehicle_id'] = Variable<int>(vehicleId);
    }
    map['job_type'] = Variable<String>(jobType);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || payload != null) {
      map['payload'] = Variable<String>(payload);
    }
    if (!nullToAbsent || result != null) {
      map['result'] = Variable<String>(result);
    }
    if (!nullToAbsent || startedAt != null) {
      map['started_at'] = Variable<String>(startedAt);
    }
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<String>(finishedAt);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  ScanJobsCompanion toCompanion(bool nullToAbsent) {
    return ScanJobsCompanion(
      id: Value(id),
      vehicleId: vehicleId == null && nullToAbsent
          ? const Value.absent()
          : Value(vehicleId),
      jobType: Value(jobType),
      status: Value(status),
      payload: payload == null && nullToAbsent
          ? const Value.absent()
          : Value(payload),
      result: result == null && nullToAbsent
          ? const Value.absent()
          : Value(result),
      startedAt: startedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ScanJob.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScanJob(
      id: serializer.fromJson<int>(json['id']),
      vehicleId: serializer.fromJson<int?>(json['vehicle_id']),
      jobType: serializer.fromJson<String>(json['job_type']),
      status: serializer.fromJson<String>(json['status']),
      payload: serializer.fromJson<String?>(json['payload']),
      result: serializer.fromJson<String?>(json['result']),
      startedAt: serializer.fromJson<String?>(json['started_at']),
      finishedAt: serializer.fromJson<String?>(json['finished_at']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'vehicle_id': serializer.toJson<int?>(vehicleId),
      'job_type': serializer.toJson<String>(jobType),
      'status': serializer.toJson<String>(status),
      'payload': serializer.toJson<String?>(payload),
      'result': serializer.toJson<String?>(result),
      'started_at': serializer.toJson<String?>(startedAt),
      'finished_at': serializer.toJson<String?>(finishedAt),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
    };
  }

  ScanJob copyWith({
    int? id,
    Value<int?> vehicleId = const Value.absent(),
    String? jobType,
    String? status,
    Value<String?> payload = const Value.absent(),
    Value<String?> result = const Value.absent(),
    Value<String?> startedAt = const Value.absent(),
    Value<String?> finishedAt = const Value.absent(),
    String? createdAt,
    String? updatedAt,
  }) => ScanJob(
    id: id ?? this.id,
    vehicleId: vehicleId.present ? vehicleId.value : this.vehicleId,
    jobType: jobType ?? this.jobType,
    status: status ?? this.status,
    payload: payload.present ? payload.value : this.payload,
    result: result.present ? result.value : this.result,
    startedAt: startedAt.present ? startedAt.value : this.startedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ScanJob copyWithCompanion(ScanJobsCompanion data) {
    return ScanJob(
      id: data.id.present ? data.id.value : this.id,
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      jobType: data.jobType.present ? data.jobType.value : this.jobType,
      status: data.status.present ? data.status.value : this.status,
      payload: data.payload.present ? data.payload.value : this.payload,
      result: data.result.present ? data.result.value : this.result,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScanJob(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('jobType: $jobType, ')
          ..write('status: $status, ')
          ..write('payload: $payload, ')
          ..write('result: $result, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    vehicleId,
    jobType,
    status,
    payload,
    result,
    startedAt,
    finishedAt,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScanJob &&
          other.id == this.id &&
          other.vehicleId == this.vehicleId &&
          other.jobType == this.jobType &&
          other.status == this.status &&
          other.payload == this.payload &&
          other.result == this.result &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ScanJobsCompanion extends UpdateCompanion<ScanJob> {
  final Value<int> id;
  final Value<int?> vehicleId;
  final Value<String> jobType;
  final Value<String> status;
  final Value<String?> payload;
  final Value<String?> result;
  final Value<String?> startedAt;
  final Value<String?> finishedAt;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  const ScanJobsCompanion({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    this.jobType = const Value.absent(),
    this.status = const Value.absent(),
    this.payload = const Value.absent(),
    this.result = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ScanJobsCompanion.insert({
    this.id = const Value.absent(),
    this.vehicleId = const Value.absent(),
    required String jobType,
    this.status = const Value.absent(),
    this.payload = const Value.absent(),
    this.result = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : jobType = Value(jobType);
  static Insertable<ScanJob> custom({
    Expression<int>? id,
    Expression<int>? vehicleId,
    Expression<String>? jobType,
    Expression<String>? status,
    Expression<String>? payload,
    Expression<String>? result,
    Expression<String>? startedAt,
    Expression<String>? finishedAt,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (jobType != null) 'job_type': jobType,
      if (status != null) 'status': status,
      if (payload != null) 'payload': payload,
      if (result != null) 'result': result,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ScanJobsCompanion copyWith({
    Value<int>? id,
    Value<int?>? vehicleId,
    Value<String>? jobType,
    Value<String>? status,
    Value<String?>? payload,
    Value<String?>? result,
    Value<String?>? startedAt,
    Value<String?>? finishedAt,
    Value<String>? createdAt,
    Value<String>? updatedAt,
  }) {
    return ScanJobsCompanion(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      jobType: jobType ?? this.jobType,
      status: status ?? this.status,
      payload: payload ?? this.payload,
      result: result ?? this.result,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (jobType.present) {
      map['job_type'] = Variable<String>(jobType.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (result.present) {
      map['result'] = Variable<String>(result.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<String>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<String>(finishedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScanJobsCompanion(')
          ..write('id: $id, ')
          ..write('vehicleId: $vehicleId, ')
          ..write('jobType: $jobType, ')
          ..write('status: $status, ')
          ..write('payload: $payload, ')
          ..write('result: $result, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class Users extends Table with TableInfo<Users, User> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Users(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT NOT NULL',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'owner\'',
    defaultValue: const CustomExpression('\'owner\''),
  );
  static const VerificationMeta _pinMeta = const VerificationMeta('pin');
  late final GeneratedColumn<String> pin = GeneratedColumn<String>(
    'pin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT (datetime(\'now\'))',
    defaultValue: const CustomExpression('datetime(\'now\')'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    role,
    pin,
    isActive,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'users';
  @override
  VerificationContext validateIntegrity(
    Insertable<User> instance, {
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
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    }
    if (data.containsKey('pin')) {
      context.handle(
        _pinMeta,
        pin.isAcceptableOrUnknown(data['pin']!, _pinMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  User map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return User(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      pin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pin'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_active'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  Users createAlias(String alias) {
    return Users(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class User extends DataClass implements Insertable<User> {
  final int id;
  final String name;
  final String role;
  final String? pin;
  final int isActive;
  final String createdAt;
  const User({
    required this.id,
    required this.name,
    required this.role,
    this.pin,
    required this.isActive,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['role'] = Variable<String>(role);
    if (!nullToAbsent || pin != null) {
      map['pin'] = Variable<String>(pin);
    }
    map['is_active'] = Variable<int>(isActive);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  UsersCompanion toCompanion(bool nullToAbsent) {
    return UsersCompanion(
      id: Value(id),
      name: Value(name),
      role: Value(role),
      pin: pin == null && nullToAbsent ? const Value.absent() : Value(pin),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
    );
  }

  factory User.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return User(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      role: serializer.fromJson<String>(json['role']),
      pin: serializer.fromJson<String?>(json['pin']),
      isActive: serializer.fromJson<int>(json['is_active']),
      createdAt: serializer.fromJson<String>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'role': serializer.toJson<String>(role),
      'pin': serializer.toJson<String?>(pin),
      'is_active': serializer.toJson<int>(isActive),
      'created_at': serializer.toJson<String>(createdAt),
    };
  }

  User copyWith({
    int? id,
    String? name,
    String? role,
    Value<String?> pin = const Value.absent(),
    int? isActive,
    String? createdAt,
  }) => User(
    id: id ?? this.id,
    name: name ?? this.name,
    role: role ?? this.role,
    pin: pin.present ? pin.value : this.pin,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
  );
  User copyWithCompanion(UsersCompanion data) {
    return User(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      role: data.role.present ? data.role.value : this.role,
      pin: data.pin.present ? data.pin.value : this.pin,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('User(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('role: $role, ')
          ..write('pin: $pin, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, role, pin, isActive, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is User &&
          other.id == this.id &&
          other.name == this.name &&
          other.role == this.role &&
          other.pin == this.pin &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt);
}

class UsersCompanion extends UpdateCompanion<User> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> role;
  final Value<String?> pin;
  final Value<int> isActive;
  final Value<String> createdAt;
  const UsersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.role = const Value.absent(),
    this.pin = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  UsersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.role = const Value.absent(),
    this.pin = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<User> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? role,
    Expression<String>? pin,
    Expression<int>? isActive,
    Expression<String>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (role != null) 'role': role,
      if (pin != null) 'pin': pin,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  UsersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? role,
    Value<String?>? pin,
    Value<int>? isActive,
    Value<String>? createdAt,
  }) {
    return UsersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      pin: pin ?? this.pin,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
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
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (pin.present) {
      map['pin'] = Variable<String>(pin.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('role: $role, ')
          ..write('pin: $pin, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class VehicleDrivers extends Table
    with TableInfo<VehicleDrivers, VehicleDriver> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  VehicleDrivers(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _vehicleIdMeta = const VerificationMeta(
    'vehicleId',
  );
  late final GeneratedColumn<int> vehicleId = GeneratedColumn<int>(
    'vehicle_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _driverIdMeta = const VerificationMeta(
    'driverId',
  );
  late final GeneratedColumn<int> driverId = GeneratedColumn<int>(
    'driver_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES drivers(id) ON DELETE CASCADE',
  );
  @override
  List<GeneratedColumn> get $columns => [vehicleId, driverId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vehicle_drivers';
  @override
  VerificationContext validateIntegrity(
    Insertable<VehicleDriver> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('vehicle_id')) {
      context.handle(
        _vehicleIdMeta,
        vehicleId.isAcceptableOrUnknown(data['vehicle_id']!, _vehicleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vehicleIdMeta);
    }
    if (data.containsKey('driver_id')) {
      context.handle(
        _driverIdMeta,
        driverId.isAcceptableOrUnknown(data['driver_id']!, _driverIdMeta),
      );
    } else if (isInserting) {
      context.missing(_driverIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {vehicleId, driverId};
  @override
  VehicleDriver map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VehicleDriver(
      vehicleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vehicle_id'],
      )!,
      driverId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}driver_id'],
      )!,
    );
  }

  @override
  VehicleDrivers createAlias(String alias) {
    return VehicleDrivers(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (vehicle_id, driver_id)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class VehicleDriver extends DataClass implements Insertable<VehicleDriver> {
  final int vehicleId;
  final int driverId;
  const VehicleDriver({required this.vehicleId, required this.driverId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['vehicle_id'] = Variable<int>(vehicleId);
    map['driver_id'] = Variable<int>(driverId);
    return map;
  }

  VehicleDriversCompanion toCompanion(bool nullToAbsent) {
    return VehicleDriversCompanion(
      vehicleId: Value(vehicleId),
      driverId: Value(driverId),
    );
  }

  factory VehicleDriver.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VehicleDriver(
      vehicleId: serializer.fromJson<int>(json['vehicle_id']),
      driverId: serializer.fromJson<int>(json['driver_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'vehicle_id': serializer.toJson<int>(vehicleId),
      'driver_id': serializer.toJson<int>(driverId),
    };
  }

  VehicleDriver copyWith({int? vehicleId, int? driverId}) => VehicleDriver(
    vehicleId: vehicleId ?? this.vehicleId,
    driverId: driverId ?? this.driverId,
  );
  VehicleDriver copyWithCompanion(VehicleDriversCompanion data) {
    return VehicleDriver(
      vehicleId: data.vehicleId.present ? data.vehicleId.value : this.vehicleId,
      driverId: data.driverId.present ? data.driverId.value : this.driverId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VehicleDriver(')
          ..write('vehicleId: $vehicleId, ')
          ..write('driverId: $driverId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(vehicleId, driverId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VehicleDriver &&
          other.vehicleId == this.vehicleId &&
          other.driverId == this.driverId);
}

class VehicleDriversCompanion extends UpdateCompanion<VehicleDriver> {
  final Value<int> vehicleId;
  final Value<int> driverId;
  final Value<int> rowid;
  const VehicleDriversCompanion({
    this.vehicleId = const Value.absent(),
    this.driverId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VehicleDriversCompanion.insert({
    required int vehicleId,
    required int driverId,
    this.rowid = const Value.absent(),
  }) : vehicleId = Value(vehicleId),
       driverId = Value(driverId);
  static Insertable<VehicleDriver> custom({
    Expression<int>? vehicleId,
    Expression<int>? driverId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (vehicleId != null) 'vehicle_id': vehicleId,
      if (driverId != null) 'driver_id': driverId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VehicleDriversCompanion copyWith({
    Value<int>? vehicleId,
    Value<int>? driverId,
    Value<int>? rowid,
  }) {
    return VehicleDriversCompanion(
      vehicleId: vehicleId ?? this.vehicleId,
      driverId: driverId ?? this.driverId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (vehicleId.present) {
      map['vehicle_id'] = Variable<int>(vehicleId.value);
    }
    if (driverId.present) {
      map['driver_id'] = Variable<int>(driverId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VehicleDriversCompanion(')
          ..write('vehicleId: $vehicleId, ')
          ..write('driverId: $driverId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ReminderLogLinks extends Table
    with TableInfo<ReminderLogLinks, ReminderLogLink> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ReminderLogLinks(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _reminderIdMeta = const VerificationMeta(
    'reminderId',
  );
  late final GeneratedColumn<int> reminderId = GeneratedColumn<int>(
    'reminder_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES reminders(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _completedCountMeta = const VerificationMeta(
    'completedCount',
  );
  late final GeneratedColumn<int> completedCount = GeneratedColumn<int>(
    'completed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _expenseIdMeta = const VerificationMeta(
    'expenseId',
  );
  late final GeneratedColumn<int> expenseId = GeneratedColumn<int>(
    'expense_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'REFERENCES expenses(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _maintenanceIdMeta = const VerificationMeta(
    'maintenanceId',
  );
  late final GeneratedColumn<int> maintenanceId = GeneratedColumn<int>(
    'maintenance_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'REFERENCES maintenance_records(id) ON DELETE CASCADE',
  );
  @override
  List<GeneratedColumn> get $columns => [
    reminderId,
    completedCount,
    expenseId,
    maintenanceId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_log_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderLogLink> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('reminder_id')) {
      context.handle(
        _reminderIdMeta,
        reminderId.isAcceptableOrUnknown(data['reminder_id']!, _reminderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reminderIdMeta);
    }
    if (data.containsKey('completed_count')) {
      context.handle(
        _completedCountMeta,
        completedCount.isAcceptableOrUnknown(
          data['completed_count']!,
          _completedCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_completedCountMeta);
    }
    if (data.containsKey('expense_id')) {
      context.handle(
        _expenseIdMeta,
        expenseId.isAcceptableOrUnknown(data['expense_id']!, _expenseIdMeta),
      );
    }
    if (data.containsKey('maintenance_id')) {
      context.handle(
        _maintenanceIdMeta,
        maintenanceId.isAcceptableOrUnknown(
          data['maintenance_id']!,
          _maintenanceIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {reminderId, completedCount};
  @override
  ReminderLogLink map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderLogLink(
      reminderId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder_id'],
      )!,
      completedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_count'],
      )!,
      expenseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expense_id'],
      ),
      maintenanceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}maintenance_id'],
      ),
    );
  }

  @override
  ReminderLogLinks createAlias(String alias) {
    return ReminderLogLinks(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK ((expense_id IS NULL) != (maintenance_id IS NULL))',
    'PRIMARY KEY (reminder_id, completed_count)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class ReminderLogLink extends DataClass implements Insertable<ReminderLogLink> {
  final int reminderId;
  final int completedCount;
  final int? expenseId;
  final int? maintenanceId;
  const ReminderLogLink({
    required this.reminderId,
    required this.completedCount,
    this.expenseId,
    this.maintenanceId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['reminder_id'] = Variable<int>(reminderId);
    map['completed_count'] = Variable<int>(completedCount);
    if (!nullToAbsent || expenseId != null) {
      map['expense_id'] = Variable<int>(expenseId);
    }
    if (!nullToAbsent || maintenanceId != null) {
      map['maintenance_id'] = Variable<int>(maintenanceId);
    }
    return map;
  }

  ReminderLogLinksCompanion toCompanion(bool nullToAbsent) {
    return ReminderLogLinksCompanion(
      reminderId: Value(reminderId),
      completedCount: Value(completedCount),
      expenseId: expenseId == null && nullToAbsent
          ? const Value.absent()
          : Value(expenseId),
      maintenanceId: maintenanceId == null && nullToAbsent
          ? const Value.absent()
          : Value(maintenanceId),
    );
  }

  factory ReminderLogLink.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderLogLink(
      reminderId: serializer.fromJson<int>(json['reminder_id']),
      completedCount: serializer.fromJson<int>(json['completed_count']),
      expenseId: serializer.fromJson<int?>(json['expense_id']),
      maintenanceId: serializer.fromJson<int?>(json['maintenance_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'reminder_id': serializer.toJson<int>(reminderId),
      'completed_count': serializer.toJson<int>(completedCount),
      'expense_id': serializer.toJson<int?>(expenseId),
      'maintenance_id': serializer.toJson<int?>(maintenanceId),
    };
  }

  ReminderLogLink copyWith({
    int? reminderId,
    int? completedCount,
    Value<int?> expenseId = const Value.absent(),
    Value<int?> maintenanceId = const Value.absent(),
  }) => ReminderLogLink(
    reminderId: reminderId ?? this.reminderId,
    completedCount: completedCount ?? this.completedCount,
    expenseId: expenseId.present ? expenseId.value : this.expenseId,
    maintenanceId: maintenanceId.present
        ? maintenanceId.value
        : this.maintenanceId,
  );
  ReminderLogLink copyWithCompanion(ReminderLogLinksCompanion data) {
    return ReminderLogLink(
      reminderId: data.reminderId.present
          ? data.reminderId.value
          : this.reminderId,
      completedCount: data.completedCount.present
          ? data.completedCount.value
          : this.completedCount,
      expenseId: data.expenseId.present ? data.expenseId.value : this.expenseId,
      maintenanceId: data.maintenanceId.present
          ? data.maintenanceId.value
          : this.maintenanceId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderLogLink(')
          ..write('reminderId: $reminderId, ')
          ..write('completedCount: $completedCount, ')
          ..write('expenseId: $expenseId, ')
          ..write('maintenanceId: $maintenanceId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(reminderId, completedCount, expenseId, maintenanceId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderLogLink &&
          other.reminderId == this.reminderId &&
          other.completedCount == this.completedCount &&
          other.expenseId == this.expenseId &&
          other.maintenanceId == this.maintenanceId);
}

class ReminderLogLinksCompanion extends UpdateCompanion<ReminderLogLink> {
  final Value<int> reminderId;
  final Value<int> completedCount;
  final Value<int?> expenseId;
  final Value<int?> maintenanceId;
  final Value<int> rowid;
  const ReminderLogLinksCompanion({
    this.reminderId = const Value.absent(),
    this.completedCount = const Value.absent(),
    this.expenseId = const Value.absent(),
    this.maintenanceId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderLogLinksCompanion.insert({
    required int reminderId,
    required int completedCount,
    this.expenseId = const Value.absent(),
    this.maintenanceId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : reminderId = Value(reminderId),
       completedCount = Value(completedCount);
  static Insertable<ReminderLogLink> custom({
    Expression<int>? reminderId,
    Expression<int>? completedCount,
    Expression<int>? expenseId,
    Expression<int>? maintenanceId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (reminderId != null) 'reminder_id': reminderId,
      if (completedCount != null) 'completed_count': completedCount,
      if (expenseId != null) 'expense_id': expenseId,
      if (maintenanceId != null) 'maintenance_id': maintenanceId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderLogLinksCompanion copyWith({
    Value<int>? reminderId,
    Value<int>? completedCount,
    Value<int?>? expenseId,
    Value<int?>? maintenanceId,
    Value<int>? rowid,
  }) {
    return ReminderLogLinksCompanion(
      reminderId: reminderId ?? this.reminderId,
      completedCount: completedCount ?? this.completedCount,
      expenseId: expenseId ?? this.expenseId,
      maintenanceId: maintenanceId ?? this.maintenanceId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (reminderId.present) {
      map['reminder_id'] = Variable<int>(reminderId.value);
    }
    if (completedCount.present) {
      map['completed_count'] = Variable<int>(completedCount.value);
    }
    if (expenseId.present) {
      map['expense_id'] = Variable<int>(expenseId.value);
    }
    if (maintenanceId.present) {
      map['maintenance_id'] = Variable<int>(maintenanceId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderLogLinksCompanion(')
          ..write('reminderId: $reminderId, ')
          ..write('completedCount: $completedCount, ')
          ..write('expenseId: $expenseId, ')
          ..write('maintenanceId: $maintenanceId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  late final AppSettings appSettings = AppSettings(this);
  late final Vehicles vehicles = Vehicles(this);
  late final ChecklistTemplates checklistTemplates = ChecklistTemplates(this);
  late final ChecklistRuns checklistRuns = ChecklistRuns(this);
  late final ChecklistRunItems checklistRunItems = ChecklistRunItems(this);
  late final ChecklistTemplateItems checklistTemplateItems =
      ChecklistTemplateItems(this);
  late final DataLists dataLists = DataLists(this);
  late final Drivers drivers = Drivers(this);
  late final Expenses expenses = Expenses(this);
  late final ExpenseItems expenseItems = ExpenseItems(this);
  late final FuelLogs fuelLogs = FuelLogs(this);
  late final Incomes incomes = Incomes(this);
  late final InsurancePolicies insurancePolicies = InsurancePolicies(this);
  late final LogValidationAcknowledgements logValidationAcknowledgements =
      LogValidationAcknowledgements(this);
  late final MaintenanceRecords maintenanceRecords = MaintenanceRecords(this);
  late final MaintenanceItems maintenanceItems = MaintenanceItems(this);
  late final MaintenanceSchedules maintenanceSchedules = MaintenanceSchedules(
    this,
  );
  late final Readings readings = Readings(this);
  late final ReminderTemplates reminderTemplates = ReminderTemplates(this);
  late final Reminders reminders = Reminders(this);
  late final Routes routes = Routes(this);
  late final SafetyCheckPlans safetyCheckPlans = SafetyCheckPlans(this);
  late final ScanJobs scanJobs = ScanJobs(this);
  late final Users users = Users(this);
  late final VehicleDrivers vehicleDrivers = VehicleDrivers(this);
  late final Index idxChecklistRunsVehicleId = Index(
    'idx_checklist_runs_vehicle_id',
    'CREATE INDEX idx_checklist_runs_vehicle_id ON checklist_runs (vehicle_id)',
  );
  late final Index idxDataListsCategory = Index(
    'idx_data_lists_category',
    'CREATE INDEX idx_data_lists_category ON data_lists (category)',
  );
  late final Index idxExpenseItemsExpenseId = Index(
    'idx_expense_items_expense_id',
    'CREATE INDEX idx_expense_items_expense_id ON expense_items (expense_id)',
  );
  late final Index idxExpensesVehicleId = Index(
    'idx_expenses_vehicle_id',
    'CREATE INDEX idx_expenses_vehicle_id ON expenses (vehicle_id)',
  );
  late final Index idxFuelLogsVehicleId = Index(
    'idx_fuel_logs_vehicle_id',
    'CREATE INDEX idx_fuel_logs_vehicle_id ON fuel_logs (vehicle_id)',
  );
  late final Index idxIncomesVehicleId = Index(
    'idx_incomes_vehicle_id',
    'CREATE INDEX idx_incomes_vehicle_id ON incomes (vehicle_id)',
  );
  late final Index idxInsurancePoliciesEndDate = Index(
    'idx_insurance_policies_end_date',
    'CREATE INDEX idx_insurance_policies_end_date ON insurance_policies (end_date)',
  );
  late final Index idxInsurancePoliciesVehicleId = Index(
    'idx_insurance_policies_vehicle_id',
    'CREATE INDEX idx_insurance_policies_vehicle_id ON insurance_policies (vehicle_id)',
  );
  late final Index idxMaintenanceItemsMaintenanceId = Index(
    'idx_maintenance_items_maintenance_id',
    'CREATE INDEX idx_maintenance_items_maintenance_id ON maintenance_items (maintenance_id)',
  );
  late final Index idxMaintenanceRecordsVehicleId = Index(
    'idx_maintenance_records_vehicle_id',
    'CREATE INDEX idx_maintenance_records_vehicle_id ON maintenance_records (vehicle_id)',
  );
  late final Index idxMaintenanceSchedulesVehicleId = Index(
    'idx_maintenance_schedules_vehicle_id',
    'CREATE INDEX idx_maintenance_schedules_vehicle_id ON maintenance_schedules (vehicle_id)',
  );
  late final Index idxReadingsVehicleId = Index(
    'idx_readings_vehicle_id',
    'CREATE INDEX idx_readings_vehicle_id ON readings (vehicle_id)',
  );
  late final Index idxRemindersVehicleId = Index(
    'idx_reminders_vehicle_id',
    'CREATE INDEX idx_reminders_vehicle_id ON reminders (vehicle_id)',
  );
  late final Index idxRoutesVehicleId = Index(
    'idx_routes_vehicle_id',
    'CREATE INDEX idx_routes_vehicle_id ON routes (vehicle_id)',
  );
  late final Index idxScanJobsVehicleId = Index(
    'idx_scan_jobs_vehicle_id',
    'CREATE INDEX idx_scan_jobs_vehicle_id ON scan_jobs (vehicle_id)',
  );
  late final ReminderLogLinks reminderLogLinks = ReminderLogLinks(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    appSettings,
    vehicles,
    checklistTemplates,
    checklistRuns,
    checklistRunItems,
    checklistTemplateItems,
    dataLists,
    drivers,
    expenses,
    expenseItems,
    fuelLogs,
    incomes,
    insurancePolicies,
    logValidationAcknowledgements,
    maintenanceRecords,
    maintenanceItems,
    maintenanceSchedules,
    readings,
    reminderTemplates,
    reminders,
    routes,
    safetyCheckPlans,
    scanJobs,
    users,
    vehicleDrivers,
    idxChecklistRunsVehicleId,
    idxDataListsCategory,
    idxExpenseItemsExpenseId,
    idxExpensesVehicleId,
    idxFuelLogsVehicleId,
    idxIncomesVehicleId,
    idxInsurancePoliciesEndDate,
    idxInsurancePoliciesVehicleId,
    idxMaintenanceItemsMaintenanceId,
    idxMaintenanceRecordsVehicleId,
    idxMaintenanceSchedulesVehicleId,
    idxReadingsVehicleId,
    idxRemindersVehicleId,
    idxRoutesVehicleId,
    idxScanJobsVehicleId,
    reminderLogLinks,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('checklist_runs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'checklist_templates',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('checklist_runs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'checklist_runs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('checklist_run_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'checklist_templates',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('checklist_template_items', kind: UpdateKind.delete),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('expenses', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'expenses',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('expense_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('fuel_logs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('incomes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('insurance_policies', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('log_validation_acknowledgements', kind: UpdateKind.delete),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('maintenance_records', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'maintenance_records',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('maintenance_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('maintenance_schedules', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('readings', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reminders', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('routes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('safety_check_plans', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reminders',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('safety_check_plans', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('scan_jobs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'vehicles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('vehicle_drivers', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'drivers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('vehicle_drivers', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reminders',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reminder_log_links', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'expenses',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reminder_log_links', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'maintenance_records',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reminder_log_links', kind: UpdateKind.delete)],
    ),
  ]);
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}
