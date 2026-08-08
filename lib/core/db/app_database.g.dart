// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $GroceryCategoriesTable extends GroceryCategories
    with TableInfo<$GroceryCategoriesTable, GroceryCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroceryCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: DateTime.now,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'grocery_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroceryCategory> instance, {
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
  GroceryCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroceryCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $GroceryCategoriesTable createAlias(String alias) {
    return $GroceryCategoriesTable(attachedDatabase, alias);
  }
}

class GroceryCategory extends DataClass implements Insertable<GroceryCategory> {
  final String id;
  final String name;
  final DateTime createdAt;
  const GroceryCategory({
    required this.id,
    required this.name,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  GroceryCategoriesCompanion toCompanion(bool nullToAbsent) {
    return GroceryCategoriesCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
    );
  }

  factory GroceryCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroceryCategory(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  GroceryCategory copyWith({String? id, String? name, DateTime? createdAt}) =>
      GroceryCategory(
        id: id ?? this.id,
        name: name ?? this.name,
        createdAt: createdAt ?? this.createdAt,
      );
  GroceryCategory copyWithCompanion(GroceryCategoriesCompanion data) {
    return GroceryCategory(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroceryCategory(')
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
      (other is GroceryCategory &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt);
}

class GroceryCategoriesCompanion extends UpdateCompanion<GroceryCategory> {
  final Value<String> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const GroceryCategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroceryCategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : name = Value(name);
  static Insertable<GroceryCategory> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroceryCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return GroceryCategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroceryCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GroceryProductsTable extends GroceryProducts
    with TableInfo<$GroceryProductsTable, GroceryProduct> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroceryProductsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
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
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageUrlMeta = const VerificationMeta(
    'imageUrl',
  );
  @override
  late final GeneratedColumn<String> imageUrl = GeneratedColumn<String>(
    'image_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _offSyncedMeta = const VerificationMeta(
    'offSynced',
  );
  @override
  late final GeneratedColumn<bool> offSynced = GeneratedColumn<bool>(
    'off_synced',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("off_synced" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES grocery_categories (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: DateTime.now,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    barcode,
    name,
    brand,
    unit,
    imageUrl,
    offSynced,
    categoryId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'grocery_products';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroceryProduct> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('brand')) {
      context.handle(
        _brandMeta,
        brand.isAcceptableOrUnknown(data['brand']!, _brandMeta),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    if (data.containsKey('image_url')) {
      context.handle(
        _imageUrlMeta,
        imageUrl.isAcceptableOrUnknown(data['image_url']!, _imageUrlMeta),
      );
    }
    if (data.containsKey('off_synced')) {
      context.handle(
        _offSyncedMeta,
        offSynced.isAcceptableOrUnknown(data['off_synced']!, _offSyncedMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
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
  GroceryProduct map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroceryProduct(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      brand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand'],
      ),
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      ),
      imageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_url'],
      ),
      offSynced: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}off_synced'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $GroceryProductsTable createAlias(String alias) {
    return $GroceryProductsTable(attachedDatabase, alias);
  }
}

class GroceryProduct extends DataClass implements Insertable<GroceryProduct> {
  final String id;
  final String? barcode;
  final String name;
  final String? brand;
  final String? unit;
  final String? imageUrl;
  final bool offSynced;
  final String? categoryId;
  final DateTime createdAt;
  const GroceryProduct({
    required this.id,
    this.barcode,
    required this.name,
    this.brand,
    this.unit,
    this.imageUrl,
    required this.offSynced,
    this.categoryId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || brand != null) {
      map['brand'] = Variable<String>(brand);
    }
    if (!nullToAbsent || unit != null) {
      map['unit'] = Variable<String>(unit);
    }
    if (!nullToAbsent || imageUrl != null) {
      map['image_url'] = Variable<String>(imageUrl);
    }
    map['off_synced'] = Variable<bool>(offSynced);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  GroceryProductsCompanion toCompanion(bool nullToAbsent) {
    return GroceryProductsCompanion(
      id: Value(id),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      name: Value(name),
      brand: brand == null && nullToAbsent
          ? const Value.absent()
          : Value(brand),
      unit: unit == null && nullToAbsent ? const Value.absent() : Value(unit),
      imageUrl: imageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(imageUrl),
      offSynced: Value(offSynced),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      createdAt: Value(createdAt),
    );
  }

  factory GroceryProduct.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroceryProduct(
      id: serializer.fromJson<String>(json['id']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      name: serializer.fromJson<String>(json['name']),
      brand: serializer.fromJson<String?>(json['brand']),
      unit: serializer.fromJson<String?>(json['unit']),
      imageUrl: serializer.fromJson<String?>(json['imageUrl']),
      offSynced: serializer.fromJson<bool>(json['offSynced']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'barcode': serializer.toJson<String?>(barcode),
      'name': serializer.toJson<String>(name),
      'brand': serializer.toJson<String?>(brand),
      'unit': serializer.toJson<String?>(unit),
      'imageUrl': serializer.toJson<String?>(imageUrl),
      'offSynced': serializer.toJson<bool>(offSynced),
      'categoryId': serializer.toJson<String?>(categoryId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  GroceryProduct copyWith({
    String? id,
    Value<String?> barcode = const Value.absent(),
    String? name,
    Value<String?> brand = const Value.absent(),
    Value<String?> unit = const Value.absent(),
    Value<String?> imageUrl = const Value.absent(),
    bool? offSynced,
    Value<String?> categoryId = const Value.absent(),
    DateTime? createdAt,
  }) => GroceryProduct(
    id: id ?? this.id,
    barcode: barcode.present ? barcode.value : this.barcode,
    name: name ?? this.name,
    brand: brand.present ? brand.value : this.brand,
    unit: unit.present ? unit.value : this.unit,
    imageUrl: imageUrl.present ? imageUrl.value : this.imageUrl,
    offSynced: offSynced ?? this.offSynced,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    createdAt: createdAt ?? this.createdAt,
  );
  GroceryProduct copyWithCompanion(GroceryProductsCompanion data) {
    return GroceryProduct(
      id: data.id.present ? data.id.value : this.id,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      name: data.name.present ? data.name.value : this.name,
      brand: data.brand.present ? data.brand.value : this.brand,
      unit: data.unit.present ? data.unit.value : this.unit,
      imageUrl: data.imageUrl.present ? data.imageUrl.value : this.imageUrl,
      offSynced: data.offSynced.present ? data.offSynced.value : this.offSynced,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroceryProduct(')
          ..write('id: $id, ')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('unit: $unit, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('offSynced: $offSynced, ')
          ..write('categoryId: $categoryId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    barcode,
    name,
    brand,
    unit,
    imageUrl,
    offSynced,
    categoryId,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroceryProduct &&
          other.id == this.id &&
          other.barcode == this.barcode &&
          other.name == this.name &&
          other.brand == this.brand &&
          other.unit == this.unit &&
          other.imageUrl == this.imageUrl &&
          other.offSynced == this.offSynced &&
          other.categoryId == this.categoryId &&
          other.createdAt == this.createdAt);
}

class GroceryProductsCompanion extends UpdateCompanion<GroceryProduct> {
  final Value<String> id;
  final Value<String?> barcode;
  final Value<String> name;
  final Value<String?> brand;
  final Value<String?> unit;
  final Value<String?> imageUrl;
  final Value<bool> offSynced;
  final Value<String?> categoryId;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const GroceryProductsCompanion({
    this.id = const Value.absent(),
    this.barcode = const Value.absent(),
    this.name = const Value.absent(),
    this.brand = const Value.absent(),
    this.unit = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.offSynced = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroceryProductsCompanion.insert({
    this.id = const Value.absent(),
    this.barcode = const Value.absent(),
    required String name,
    this.brand = const Value.absent(),
    this.unit = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.offSynced = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : name = Value(name);
  static Insertable<GroceryProduct> custom({
    Expression<String>? id,
    Expression<String>? barcode,
    Expression<String>? name,
    Expression<String>? brand,
    Expression<String>? unit,
    Expression<String>? imageUrl,
    Expression<bool>? offSynced,
    Expression<String>? categoryId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (barcode != null) 'barcode': barcode,
      if (name != null) 'name': name,
      if (brand != null) 'brand': brand,
      if (unit != null) 'unit': unit,
      if (imageUrl != null) 'image_url': imageUrl,
      if (offSynced != null) 'off_synced': offSynced,
      if (categoryId != null) 'category_id': categoryId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroceryProductsCompanion copyWith({
    Value<String>? id,
    Value<String?>? barcode,
    Value<String>? name,
    Value<String?>? brand,
    Value<String?>? unit,
    Value<String?>? imageUrl,
    Value<bool>? offSynced,
    Value<String?>? categoryId,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return GroceryProductsCompanion(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      unit: unit ?? this.unit,
      imageUrl: imageUrl ?? this.imageUrl,
      offSynced: offSynced ?? this.offSynced,
      categoryId: categoryId ?? this.categoryId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (imageUrl.present) {
      map['image_url'] = Variable<String>(imageUrl.value);
    }
    if (offSynced.present) {
      map['off_synced'] = Variable<bool>(offSynced.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroceryProductsCompanion(')
          ..write('id: $id, ')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('unit: $unit, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('offSynced: $offSynced, ')
          ..write('categoryId: $categoryId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GroceryListsTable extends GroceryLists
    with TableInfo<$GroceryListsTable, GroceryList> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroceryListsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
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
  static const VerificationMeta _storeMeta = const VerificationMeta('store');
  @override
  late final GeneratedColumn<String> store = GeneratedColumn<String>(
    'store',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('planned'),
  );
  static const VerificationMeta _listDateMeta = const VerificationMeta(
    'listDate',
  );
  @override
  late final GeneratedColumn<DateTime> listDate = GeneratedColumn<DateTime>(
    'list_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shoppedAtMeta = const VerificationMeta(
    'shoppedAt',
  );
  @override
  late final GeneratedColumn<DateTime> shoppedAt = GeneratedColumn<DateTime>(
    'shopped_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: DateTime.now,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    store,
    status,
    listDate,
    shoppedAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'grocery_lists';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroceryList> instance, {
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
    if (data.containsKey('store')) {
      context.handle(
        _storeMeta,
        store.isAcceptableOrUnknown(data['store']!, _storeMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('list_date')) {
      context.handle(
        _listDateMeta,
        listDate.isAcceptableOrUnknown(data['list_date']!, _listDateMeta),
      );
    } else if (isInserting) {
      context.missing(_listDateMeta);
    }
    if (data.containsKey('shopped_at')) {
      context.handle(
        _shoppedAtMeta,
        shoppedAt.isAcceptableOrUnknown(data['shopped_at']!, _shoppedAtMeta),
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
  GroceryList map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroceryList(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      store: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}store'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      listDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}list_date'],
      )!,
      shoppedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}shopped_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $GroceryListsTable createAlias(String alias) {
    return $GroceryListsTable(attachedDatabase, alias);
  }
}

class GroceryList extends DataClass implements Insertable<GroceryList> {
  final String id;
  final String name;
  final String? store;

  /// 'planned' | 'active' | 'done'. Migration 0005 made 'planned' the default
  /// and retired 0002's unused 'shopping'.
  final String status;

  /// The user-chosen planned date **and time** (widened from `date` by
  /// migration 0006).
  final DateTime listDate;
  final DateTime? shoppedAt;
  final DateTime createdAt;
  const GroceryList({
    required this.id,
    required this.name,
    this.store,
    required this.status,
    required this.listDate,
    this.shoppedAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || store != null) {
      map['store'] = Variable<String>(store);
    }
    map['status'] = Variable<String>(status);
    map['list_date'] = Variable<DateTime>(listDate);
    if (!nullToAbsent || shoppedAt != null) {
      map['shopped_at'] = Variable<DateTime>(shoppedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  GroceryListsCompanion toCompanion(bool nullToAbsent) {
    return GroceryListsCompanion(
      id: Value(id),
      name: Value(name),
      store: store == null && nullToAbsent
          ? const Value.absent()
          : Value(store),
      status: Value(status),
      listDate: Value(listDate),
      shoppedAt: shoppedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(shoppedAt),
      createdAt: Value(createdAt),
    );
  }

  factory GroceryList.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroceryList(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      store: serializer.fromJson<String?>(json['store']),
      status: serializer.fromJson<String>(json['status']),
      listDate: serializer.fromJson<DateTime>(json['listDate']),
      shoppedAt: serializer.fromJson<DateTime?>(json['shoppedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'store': serializer.toJson<String?>(store),
      'status': serializer.toJson<String>(status),
      'listDate': serializer.toJson<DateTime>(listDate),
      'shoppedAt': serializer.toJson<DateTime?>(shoppedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  GroceryList copyWith({
    String? id,
    String? name,
    Value<String?> store = const Value.absent(),
    String? status,
    DateTime? listDate,
    Value<DateTime?> shoppedAt = const Value.absent(),
    DateTime? createdAt,
  }) => GroceryList(
    id: id ?? this.id,
    name: name ?? this.name,
    store: store.present ? store.value : this.store,
    status: status ?? this.status,
    listDate: listDate ?? this.listDate,
    shoppedAt: shoppedAt.present ? shoppedAt.value : this.shoppedAt,
    createdAt: createdAt ?? this.createdAt,
  );
  GroceryList copyWithCompanion(GroceryListsCompanion data) {
    return GroceryList(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      store: data.store.present ? data.store.value : this.store,
      status: data.status.present ? data.status.value : this.status,
      listDate: data.listDate.present ? data.listDate.value : this.listDate,
      shoppedAt: data.shoppedAt.present ? data.shoppedAt.value : this.shoppedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroceryList(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('store: $store, ')
          ..write('status: $status, ')
          ..write('listDate: $listDate, ')
          ..write('shoppedAt: $shoppedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, store, status, listDate, shoppedAt, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroceryList &&
          other.id == this.id &&
          other.name == this.name &&
          other.store == this.store &&
          other.status == this.status &&
          other.listDate == this.listDate &&
          other.shoppedAt == this.shoppedAt &&
          other.createdAt == this.createdAt);
}

class GroceryListsCompanion extends UpdateCompanion<GroceryList> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> store;
  final Value<String> status;
  final Value<DateTime> listDate;
  final Value<DateTime?> shoppedAt;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const GroceryListsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.store = const Value.absent(),
    this.status = const Value.absent(),
    this.listDate = const Value.absent(),
    this.shoppedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroceryListsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.store = const Value.absent(),
    this.status = const Value.absent(),
    required DateTime listDate,
    this.shoppedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       listDate = Value(listDate);
  static Insertable<GroceryList> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? store,
    Expression<String>? status,
    Expression<DateTime>? listDate,
    Expression<DateTime>? shoppedAt,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (store != null) 'store': store,
      if (status != null) 'status': status,
      if (listDate != null) 'list_date': listDate,
      if (shoppedAt != null) 'shopped_at': shoppedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroceryListsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? store,
    Value<String>? status,
    Value<DateTime>? listDate,
    Value<DateTime?>? shoppedAt,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return GroceryListsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      store: store ?? this.store,
      status: status ?? this.status,
      listDate: listDate ?? this.listDate,
      shoppedAt: shoppedAt ?? this.shoppedAt,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (store.present) {
      map['store'] = Variable<String>(store.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (listDate.present) {
      map['list_date'] = Variable<DateTime>(listDate.value);
    }
    if (shoppedAt.present) {
      map['shopped_at'] = Variable<DateTime>(shoppedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroceryListsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('store: $store, ')
          ..write('status: $status, ')
          ..write('listDate: $listDate, ')
          ..write('shoppedAt: $shoppedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GroceryListItemsTable extends GroceryListItems
    with TableInfo<$GroceryListItemsTable, GroceryListItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroceryListItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _listIdMeta = const VerificationMeta('listId');
  @override
  late final GeneratedColumn<String> listId = GeneratedColumn<String>(
    'list_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES grocery_lists (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES grocery_products (id)',
    ),
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<double> quantity = GeneratedColumn<double>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _priceMeta = const VerificationMeta('price');
  @override
  late final GeneratedColumn<double> price = GeneratedColumn<double>(
    'price',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checkedMeta = const VerificationMeta(
    'checked',
  );
  @override
  late final GeneratedColumn<bool> checked = GeneratedColumn<bool>(
    'checked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("checked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: DateTime.now,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    listId,
    productId,
    quantity,
    price,
    checked,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'grocery_list_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroceryListItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('list_id')) {
      context.handle(
        _listIdMeta,
        listId.isAcceptableOrUnknown(data['list_id']!, _listIdMeta),
      );
    } else if (isInserting) {
      context.missing(_listIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    }
    if (data.containsKey('price')) {
      context.handle(
        _priceMeta,
        price.isAcceptableOrUnknown(data['price']!, _priceMeta),
      );
    }
    if (data.containsKey('checked')) {
      context.handle(
        _checkedMeta,
        checked.isAcceptableOrUnknown(data['checked']!, _checkedMeta),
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
  GroceryListItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroceryListItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      listId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}list_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quantity'],
      )!,
      price: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}price'],
      ),
      checked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}checked'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $GroceryListItemsTable createAlias(String alias) {
    return $GroceryListItemsTable(attachedDatabase, alias);
  }
}

class GroceryListItem extends DataClass implements Insertable<GroceryListItem> {
  final String id;
  final String listId;
  final String productId;
  final double quantity;
  final double? price;
  final bool checked;
  final DateTime createdAt;
  const GroceryListItem({
    required this.id,
    required this.listId,
    required this.productId,
    required this.quantity,
    this.price,
    required this.checked,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['list_id'] = Variable<String>(listId);
    map['product_id'] = Variable<String>(productId);
    map['quantity'] = Variable<double>(quantity);
    if (!nullToAbsent || price != null) {
      map['price'] = Variable<double>(price);
    }
    map['checked'] = Variable<bool>(checked);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  GroceryListItemsCompanion toCompanion(bool nullToAbsent) {
    return GroceryListItemsCompanion(
      id: Value(id),
      listId: Value(listId),
      productId: Value(productId),
      quantity: Value(quantity),
      price: price == null && nullToAbsent
          ? const Value.absent()
          : Value(price),
      checked: Value(checked),
      createdAt: Value(createdAt),
    );
  }

  factory GroceryListItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroceryListItem(
      id: serializer.fromJson<String>(json['id']),
      listId: serializer.fromJson<String>(json['listId']),
      productId: serializer.fromJson<String>(json['productId']),
      quantity: serializer.fromJson<double>(json['quantity']),
      price: serializer.fromJson<double?>(json['price']),
      checked: serializer.fromJson<bool>(json['checked']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'listId': serializer.toJson<String>(listId),
      'productId': serializer.toJson<String>(productId),
      'quantity': serializer.toJson<double>(quantity),
      'price': serializer.toJson<double?>(price),
      'checked': serializer.toJson<bool>(checked),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  GroceryListItem copyWith({
    String? id,
    String? listId,
    String? productId,
    double? quantity,
    Value<double?> price = const Value.absent(),
    bool? checked,
    DateTime? createdAt,
  }) => GroceryListItem(
    id: id ?? this.id,
    listId: listId ?? this.listId,
    productId: productId ?? this.productId,
    quantity: quantity ?? this.quantity,
    price: price.present ? price.value : this.price,
    checked: checked ?? this.checked,
    createdAt: createdAt ?? this.createdAt,
  );
  GroceryListItem copyWithCompanion(GroceryListItemsCompanion data) {
    return GroceryListItem(
      id: data.id.present ? data.id.value : this.id,
      listId: data.listId.present ? data.listId.value : this.listId,
      productId: data.productId.present ? data.productId.value : this.productId,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      price: data.price.present ? data.price.value : this.price,
      checked: data.checked.present ? data.checked.value : this.checked,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroceryListItem(')
          ..write('id: $id, ')
          ..write('listId: $listId, ')
          ..write('productId: $productId, ')
          ..write('quantity: $quantity, ')
          ..write('price: $price, ')
          ..write('checked: $checked, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, listId, productId, quantity, price, checked, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroceryListItem &&
          other.id == this.id &&
          other.listId == this.listId &&
          other.productId == this.productId &&
          other.quantity == this.quantity &&
          other.price == this.price &&
          other.checked == this.checked &&
          other.createdAt == this.createdAt);
}

class GroceryListItemsCompanion extends UpdateCompanion<GroceryListItem> {
  final Value<String> id;
  final Value<String> listId;
  final Value<String> productId;
  final Value<double> quantity;
  final Value<double?> price;
  final Value<bool> checked;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const GroceryListItemsCompanion({
    this.id = const Value.absent(),
    this.listId = const Value.absent(),
    this.productId = const Value.absent(),
    this.quantity = const Value.absent(),
    this.price = const Value.absent(),
    this.checked = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroceryListItemsCompanion.insert({
    this.id = const Value.absent(),
    required String listId,
    required String productId,
    this.quantity = const Value.absent(),
    this.price = const Value.absent(),
    this.checked = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : listId = Value(listId),
       productId = Value(productId);
  static Insertable<GroceryListItem> custom({
    Expression<String>? id,
    Expression<String>? listId,
    Expression<String>? productId,
    Expression<double>? quantity,
    Expression<double>? price,
    Expression<bool>? checked,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (listId != null) 'list_id': listId,
      if (productId != null) 'product_id': productId,
      if (quantity != null) 'quantity': quantity,
      if (price != null) 'price': price,
      if (checked != null) 'checked': checked,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroceryListItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? listId,
    Value<String>? productId,
    Value<double>? quantity,
    Value<double?>? price,
    Value<bool>? checked,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return GroceryListItemsCompanion(
      id: id ?? this.id,
      listId: listId ?? this.listId,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
      checked: checked ?? this.checked,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (listId.present) {
      map['list_id'] = Variable<String>(listId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<double>(quantity.value);
    }
    if (price.present) {
      map['price'] = Variable<double>(price.value);
    }
    if (checked.present) {
      map['checked'] = Variable<bool>(checked.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroceryListItemsCompanion(')
          ..write('id: $id, ')
          ..write('listId: $listId, ')
          ..write('productId: $productId, ')
          ..write('quantity: $quantity, ')
          ..write('price: $price, ')
          ..write('checked: $checked, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GroceryPriceEntriesTable extends GroceryPriceEntries
    with TableInfo<$GroceryPriceEntriesTable, GroceryPriceEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroceryPriceEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES grocery_products (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _priceMeta = const VerificationMeta('price');
  @override
  late final GeneratedColumn<double> price = GeneratedColumn<double>(
    'price',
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
    defaultValue: const Constant('purchase'),
  );
  static const VerificationMeta _listItemIdMeta = const VerificationMeta(
    'listItemId',
  );
  @override
  late final GeneratedColumn<String> listItemId = GeneratedColumn<String>(
    'list_item_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES grocery_list_items (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _observedAtMeta = const VerificationMeta(
    'observedAt',
  );
  @override
  late final GeneratedColumn<DateTime> observedAt = GeneratedColumn<DateTime>(
    'observed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: DateTime.now,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    price,
    source,
    listItemId,
    observedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'grocery_price_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroceryPriceEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('price')) {
      context.handle(
        _priceMeta,
        price.isAcceptableOrUnknown(data['price']!, _priceMeta),
      );
    } else if (isInserting) {
      context.missing(_priceMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('list_item_id')) {
      context.handle(
        _listItemIdMeta,
        listItemId.isAcceptableOrUnknown(
          data['list_item_id']!,
          _listItemIdMeta,
        ),
      );
    }
    if (data.containsKey('observed_at')) {
      context.handle(
        _observedAtMeta,
        observedAt.isAcceptableOrUnknown(data['observed_at']!, _observedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GroceryPriceEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroceryPriceEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      price: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}price'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      listItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}list_item_id'],
      ),
      observedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}observed_at'],
      )!,
    );
  }

  @override
  $GroceryPriceEntriesTable createAlias(String alias) {
    return $GroceryPriceEntriesTable(attachedDatabase, alias);
  }
}

class GroceryPriceEntry extends DataClass
    implements Insertable<GroceryPriceEntry> {
  final String id;
  final String productId;
  final double price;

  /// 'purchase' | 'shelf_check'. Left unconstrained, like the Postgres column,
  /// so an unrecognised value degrades rather than throwing —
  /// `GroceryPriceEntry.isPurchase` treats anything non-purchase as non-spend.
  final String source;

  /// `on delete set null`: deleting a list item must not erase the price
  /// history it produced, only the path back to its store.
  final String? listItemId;
  final DateTime observedAt;
  const GroceryPriceEntry({
    required this.id,
    required this.productId,
    required this.price,
    required this.source,
    this.listItemId,
    required this.observedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    map['price'] = Variable<double>(price);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || listItemId != null) {
      map['list_item_id'] = Variable<String>(listItemId);
    }
    map['observed_at'] = Variable<DateTime>(observedAt);
    return map;
  }

  GroceryPriceEntriesCompanion toCompanion(bool nullToAbsent) {
    return GroceryPriceEntriesCompanion(
      id: Value(id),
      productId: Value(productId),
      price: Value(price),
      source: Value(source),
      listItemId: listItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(listItemId),
      observedAt: Value(observedAt),
    );
  }

  factory GroceryPriceEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroceryPriceEntry(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      price: serializer.fromJson<double>(json['price']),
      source: serializer.fromJson<String>(json['source']),
      listItemId: serializer.fromJson<String?>(json['listItemId']),
      observedAt: serializer.fromJson<DateTime>(json['observedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'price': serializer.toJson<double>(price),
      'source': serializer.toJson<String>(source),
      'listItemId': serializer.toJson<String?>(listItemId),
      'observedAt': serializer.toJson<DateTime>(observedAt),
    };
  }

  GroceryPriceEntry copyWith({
    String? id,
    String? productId,
    double? price,
    String? source,
    Value<String?> listItemId = const Value.absent(),
    DateTime? observedAt,
  }) => GroceryPriceEntry(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    price: price ?? this.price,
    source: source ?? this.source,
    listItemId: listItemId.present ? listItemId.value : this.listItemId,
    observedAt: observedAt ?? this.observedAt,
  );
  GroceryPriceEntry copyWithCompanion(GroceryPriceEntriesCompanion data) {
    return GroceryPriceEntry(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      price: data.price.present ? data.price.value : this.price,
      source: data.source.present ? data.source.value : this.source,
      listItemId: data.listItemId.present
          ? data.listItemId.value
          : this.listItemId,
      observedAt: data.observedAt.present
          ? data.observedAt.value
          : this.observedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroceryPriceEntry(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('price: $price, ')
          ..write('source: $source, ')
          ..write('listItemId: $listItemId, ')
          ..write('observedAt: $observedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, productId, price, source, listItemId, observedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroceryPriceEntry &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.price == this.price &&
          other.source == this.source &&
          other.listItemId == this.listItemId &&
          other.observedAt == this.observedAt);
}

class GroceryPriceEntriesCompanion extends UpdateCompanion<GroceryPriceEntry> {
  final Value<String> id;
  final Value<String> productId;
  final Value<double> price;
  final Value<String> source;
  final Value<String?> listItemId;
  final Value<DateTime> observedAt;
  final Value<int> rowid;
  const GroceryPriceEntriesCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.price = const Value.absent(),
    this.source = const Value.absent(),
    this.listItemId = const Value.absent(),
    this.observedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroceryPriceEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String productId,
    required double price,
    this.source = const Value.absent(),
    this.listItemId = const Value.absent(),
    this.observedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : productId = Value(productId),
       price = Value(price);
  static Insertable<GroceryPriceEntry> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<double>? price,
    Expression<String>? source,
    Expression<String>? listItemId,
    Expression<DateTime>? observedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (price != null) 'price': price,
      if (source != null) 'source': source,
      if (listItemId != null) 'list_item_id': listItemId,
      if (observedAt != null) 'observed_at': observedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroceryPriceEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<double>? price,
    Value<String>? source,
    Value<String?>? listItemId,
    Value<DateTime>? observedAt,
    Value<int>? rowid,
  }) {
    return GroceryPriceEntriesCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      price: price ?? this.price,
      source: source ?? this.source,
      listItemId: listItemId ?? this.listItemId,
      observedAt: observedAt ?? this.observedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (price.present) {
      map['price'] = Variable<double>(price.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (listItemId.present) {
      map['list_item_id'] = Variable<String>(listItemId.value);
    }
    if (observedAt.present) {
      map['observed_at'] = Variable<DateTime>(observedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroceryPriceEntriesCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('price: $price, ')
          ..write('source: $source, ')
          ..write('listItemId: $listItemId, ')
          ..write('observedAt: $observedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GroceryListRemindersTable extends GroceryListReminders
    with TableInfo<$GroceryListRemindersTable, GroceryListReminder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroceryListRemindersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _listIdMeta = const VerificationMeta('listId');
  @override
  late final GeneratedColumn<String> listId = GeneratedColumn<String>(
    'list_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES grocery_lists (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _triggerAtMeta = const VerificationMeta(
    'triggerAt',
  );
  @override
  late final GeneratedColumn<DateTime> triggerAt = GeneratedColumn<DateTime>(
    'trigger_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _repeatMeta = const VerificationMeta('repeat');
  @override
  late final GeneratedColumn<String> repeat = GeneratedColumn<String>(
    'repeat',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notificationIdMeta = const VerificationMeta(
    'notificationId',
  );
  @override
  late final GeneratedColumn<int> notificationId = GeneratedColumn<int>(
    'notification_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: DateTime.now,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    listId,
    triggerAt,
    repeat,
    notificationId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'grocery_list_reminders';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroceryListReminder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('list_id')) {
      context.handle(
        _listIdMeta,
        listId.isAcceptableOrUnknown(data['list_id']!, _listIdMeta),
      );
    } else if (isInserting) {
      context.missing(_listIdMeta);
    }
    if (data.containsKey('trigger_at')) {
      context.handle(
        _triggerAtMeta,
        triggerAt.isAcceptableOrUnknown(data['trigger_at']!, _triggerAtMeta),
      );
    } else if (isInserting) {
      context.missing(_triggerAtMeta);
    }
    if (data.containsKey('repeat')) {
      context.handle(
        _repeatMeta,
        repeat.isAcceptableOrUnknown(data['repeat']!, _repeatMeta),
      );
    }
    if (data.containsKey('notification_id')) {
      context.handle(
        _notificationIdMeta,
        notificationId.isAcceptableOrUnknown(
          data['notification_id']!,
          _notificationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_notificationIdMeta);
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
  GroceryListReminder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroceryListReminder(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      listId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}list_id'],
      )!,
      triggerAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}trigger_at'],
      )!,
      repeat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}repeat'],
      ),
      notificationId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notification_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $GroceryListRemindersTable createAlias(String alias) {
    return $GroceryListRemindersTable(attachedDatabase, alias);
  }
}

class GroceryListReminder extends DataClass
    implements Insertable<GroceryListReminder> {
  final String id;
  final String listId;
  final DateTime triggerAt;

  /// null | 'daily' | 'weekly' | 'monthly' | 'yearly'. Unconstrained for the
  /// same reason as [GroceryPriceEntries.source]; `ReminderRepeat.fromDb`
  /// degrades an unknown value to "does not repeat".
  final String? repeat;

  /// The id handed to flutter_local_notifications.
  final int notificationId;
  final DateTime createdAt;
  const GroceryListReminder({
    required this.id,
    required this.listId,
    required this.triggerAt,
    this.repeat,
    required this.notificationId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['list_id'] = Variable<String>(listId);
    map['trigger_at'] = Variable<DateTime>(triggerAt);
    if (!nullToAbsent || repeat != null) {
      map['repeat'] = Variable<String>(repeat);
    }
    map['notification_id'] = Variable<int>(notificationId);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  GroceryListRemindersCompanion toCompanion(bool nullToAbsent) {
    return GroceryListRemindersCompanion(
      id: Value(id),
      listId: Value(listId),
      triggerAt: Value(triggerAt),
      repeat: repeat == null && nullToAbsent
          ? const Value.absent()
          : Value(repeat),
      notificationId: Value(notificationId),
      createdAt: Value(createdAt),
    );
  }

  factory GroceryListReminder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroceryListReminder(
      id: serializer.fromJson<String>(json['id']),
      listId: serializer.fromJson<String>(json['listId']),
      triggerAt: serializer.fromJson<DateTime>(json['triggerAt']),
      repeat: serializer.fromJson<String?>(json['repeat']),
      notificationId: serializer.fromJson<int>(json['notificationId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'listId': serializer.toJson<String>(listId),
      'triggerAt': serializer.toJson<DateTime>(triggerAt),
      'repeat': serializer.toJson<String?>(repeat),
      'notificationId': serializer.toJson<int>(notificationId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  GroceryListReminder copyWith({
    String? id,
    String? listId,
    DateTime? triggerAt,
    Value<String?> repeat = const Value.absent(),
    int? notificationId,
    DateTime? createdAt,
  }) => GroceryListReminder(
    id: id ?? this.id,
    listId: listId ?? this.listId,
    triggerAt: triggerAt ?? this.triggerAt,
    repeat: repeat.present ? repeat.value : this.repeat,
    notificationId: notificationId ?? this.notificationId,
    createdAt: createdAt ?? this.createdAt,
  );
  GroceryListReminder copyWithCompanion(GroceryListRemindersCompanion data) {
    return GroceryListReminder(
      id: data.id.present ? data.id.value : this.id,
      listId: data.listId.present ? data.listId.value : this.listId,
      triggerAt: data.triggerAt.present ? data.triggerAt.value : this.triggerAt,
      repeat: data.repeat.present ? data.repeat.value : this.repeat,
      notificationId: data.notificationId.present
          ? data.notificationId.value
          : this.notificationId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroceryListReminder(')
          ..write('id: $id, ')
          ..write('listId: $listId, ')
          ..write('triggerAt: $triggerAt, ')
          ..write('repeat: $repeat, ')
          ..write('notificationId: $notificationId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, listId, triggerAt, repeat, notificationId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroceryListReminder &&
          other.id == this.id &&
          other.listId == this.listId &&
          other.triggerAt == this.triggerAt &&
          other.repeat == this.repeat &&
          other.notificationId == this.notificationId &&
          other.createdAt == this.createdAt);
}

class GroceryListRemindersCompanion
    extends UpdateCompanion<GroceryListReminder> {
  final Value<String> id;
  final Value<String> listId;
  final Value<DateTime> triggerAt;
  final Value<String?> repeat;
  final Value<int> notificationId;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const GroceryListRemindersCompanion({
    this.id = const Value.absent(),
    this.listId = const Value.absent(),
    this.triggerAt = const Value.absent(),
    this.repeat = const Value.absent(),
    this.notificationId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroceryListRemindersCompanion.insert({
    this.id = const Value.absent(),
    required String listId,
    required DateTime triggerAt,
    this.repeat = const Value.absent(),
    required int notificationId,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : listId = Value(listId),
       triggerAt = Value(triggerAt),
       notificationId = Value(notificationId);
  static Insertable<GroceryListReminder> custom({
    Expression<String>? id,
    Expression<String>? listId,
    Expression<DateTime>? triggerAt,
    Expression<String>? repeat,
    Expression<int>? notificationId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (listId != null) 'list_id': listId,
      if (triggerAt != null) 'trigger_at': triggerAt,
      if (repeat != null) 'repeat': repeat,
      if (notificationId != null) 'notification_id': notificationId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroceryListRemindersCompanion copyWith({
    Value<String>? id,
    Value<String>? listId,
    Value<DateTime>? triggerAt,
    Value<String?>? repeat,
    Value<int>? notificationId,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return GroceryListRemindersCompanion(
      id: id ?? this.id,
      listId: listId ?? this.listId,
      triggerAt: triggerAt ?? this.triggerAt,
      repeat: repeat ?? this.repeat,
      notificationId: notificationId ?? this.notificationId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (listId.present) {
      map['list_id'] = Variable<String>(listId.value);
    }
    if (triggerAt.present) {
      map['trigger_at'] = Variable<DateTime>(triggerAt.value);
    }
    if (repeat.present) {
      map['repeat'] = Variable<String>(repeat.value);
    }
    if (notificationId.present) {
      map['notification_id'] = Variable<int>(notificationId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroceryListRemindersCompanion(')
          ..write('id: $id, ')
          ..write('listId: $listId, ')
          ..write('triggerAt: $triggerAt, ')
          ..write('repeat: $repeat, ')
          ..write('notificationId: $notificationId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WifiScansTable extends WifiScans
    with TableInfo<$WifiScansTable, WifiScan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WifiScansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _ssidMeta = const VerificationMeta('ssid');
  @override
  late final GeneratedColumn<String> ssid = GeneratedColumn<String>(
    'ssid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bssidMeta = const VerificationMeta('bssid');
  @override
  late final GeneratedColumn<String> bssid = GeneratedColumn<String>(
    'bssid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _securityTypeMeta = const VerificationMeta(
    'securityType',
  );
  @override
  late final GeneratedColumn<String> securityType = GeneratedColumn<String>(
    'security_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vendorMeta = const VerificationMeta('vendor');
  @override
  late final GeneratedColumn<String> vendor = GeneratedColumn<String>(
    'vendor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gatewayIpMeta = const VerificationMeta(
    'gatewayIp',
  );
  @override
  late final GeneratedColumn<String> gatewayIp = GeneratedColumn<String>(
    'gateway_ip',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _verdictMeta = const VerificationMeta(
    'verdict',
  );
  @override
  late final GeneratedColumn<String> verdict = GeneratedColumn<String>(
    'verdict',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: DateTime.now,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ssid,
    bssid,
    securityType,
    vendor,
    gatewayIp,
    verdict,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wifi_scans';
  @override
  VerificationContext validateIntegrity(
    Insertable<WifiScan> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('ssid')) {
      context.handle(
        _ssidMeta,
        ssid.isAcceptableOrUnknown(data['ssid']!, _ssidMeta),
      );
    }
    if (data.containsKey('bssid')) {
      context.handle(
        _bssidMeta,
        bssid.isAcceptableOrUnknown(data['bssid']!, _bssidMeta),
      );
    }
    if (data.containsKey('security_type')) {
      context.handle(
        _securityTypeMeta,
        securityType.isAcceptableOrUnknown(
          data['security_type']!,
          _securityTypeMeta,
        ),
      );
    }
    if (data.containsKey('vendor')) {
      context.handle(
        _vendorMeta,
        vendor.isAcceptableOrUnknown(data['vendor']!, _vendorMeta),
      );
    }
    if (data.containsKey('gateway_ip')) {
      context.handle(
        _gatewayIpMeta,
        gatewayIp.isAcceptableOrUnknown(data['gateway_ip']!, _gatewayIpMeta),
      );
    }
    if (data.containsKey('verdict')) {
      context.handle(
        _verdictMeta,
        verdict.isAcceptableOrUnknown(data['verdict']!, _verdictMeta),
      );
    } else if (isInserting) {
      context.missing(_verdictMeta);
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
  WifiScan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WifiScan(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ssid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ssid'],
      ),
      bssid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bssid'],
      ),
      securityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}security_type'],
      ),
      vendor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vendor'],
      ),
      gatewayIp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gateway_ip'],
      ),
      verdict: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verdict'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $WifiScansTable createAlias(String alias) {
    return $WifiScansTable(attachedDatabase, alias);
  }
}

class WifiScan extends DataClass implements Insertable<WifiScan> {
  final String id;
  final String? ssid;
  final String? bssid;
  final String? securityType;
  final String? vendor;
  final String? gatewayIp;

  /// 'safe' | 'caution' | 'unsafe'.
  final String verdict;
  final DateTime createdAt;
  const WifiScan({
    required this.id,
    this.ssid,
    this.bssid,
    this.securityType,
    this.vendor,
    this.gatewayIp,
    required this.verdict,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || ssid != null) {
      map['ssid'] = Variable<String>(ssid);
    }
    if (!nullToAbsent || bssid != null) {
      map['bssid'] = Variable<String>(bssid);
    }
    if (!nullToAbsent || securityType != null) {
      map['security_type'] = Variable<String>(securityType);
    }
    if (!nullToAbsent || vendor != null) {
      map['vendor'] = Variable<String>(vendor);
    }
    if (!nullToAbsent || gatewayIp != null) {
      map['gateway_ip'] = Variable<String>(gatewayIp);
    }
    map['verdict'] = Variable<String>(verdict);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  WifiScansCompanion toCompanion(bool nullToAbsent) {
    return WifiScansCompanion(
      id: Value(id),
      ssid: ssid == null && nullToAbsent ? const Value.absent() : Value(ssid),
      bssid: bssid == null && nullToAbsent
          ? const Value.absent()
          : Value(bssid),
      securityType: securityType == null && nullToAbsent
          ? const Value.absent()
          : Value(securityType),
      vendor: vendor == null && nullToAbsent
          ? const Value.absent()
          : Value(vendor),
      gatewayIp: gatewayIp == null && nullToAbsent
          ? const Value.absent()
          : Value(gatewayIp),
      verdict: Value(verdict),
      createdAt: Value(createdAt),
    );
  }

  factory WifiScan.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WifiScan(
      id: serializer.fromJson<String>(json['id']),
      ssid: serializer.fromJson<String?>(json['ssid']),
      bssid: serializer.fromJson<String?>(json['bssid']),
      securityType: serializer.fromJson<String?>(json['securityType']),
      vendor: serializer.fromJson<String?>(json['vendor']),
      gatewayIp: serializer.fromJson<String?>(json['gatewayIp']),
      verdict: serializer.fromJson<String>(json['verdict']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ssid': serializer.toJson<String?>(ssid),
      'bssid': serializer.toJson<String?>(bssid),
      'securityType': serializer.toJson<String?>(securityType),
      'vendor': serializer.toJson<String?>(vendor),
      'gatewayIp': serializer.toJson<String?>(gatewayIp),
      'verdict': serializer.toJson<String>(verdict),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  WifiScan copyWith({
    String? id,
    Value<String?> ssid = const Value.absent(),
    Value<String?> bssid = const Value.absent(),
    Value<String?> securityType = const Value.absent(),
    Value<String?> vendor = const Value.absent(),
    Value<String?> gatewayIp = const Value.absent(),
    String? verdict,
    DateTime? createdAt,
  }) => WifiScan(
    id: id ?? this.id,
    ssid: ssid.present ? ssid.value : this.ssid,
    bssid: bssid.present ? bssid.value : this.bssid,
    securityType: securityType.present ? securityType.value : this.securityType,
    vendor: vendor.present ? vendor.value : this.vendor,
    gatewayIp: gatewayIp.present ? gatewayIp.value : this.gatewayIp,
    verdict: verdict ?? this.verdict,
    createdAt: createdAt ?? this.createdAt,
  );
  WifiScan copyWithCompanion(WifiScansCompanion data) {
    return WifiScan(
      id: data.id.present ? data.id.value : this.id,
      ssid: data.ssid.present ? data.ssid.value : this.ssid,
      bssid: data.bssid.present ? data.bssid.value : this.bssid,
      securityType: data.securityType.present
          ? data.securityType.value
          : this.securityType,
      vendor: data.vendor.present ? data.vendor.value : this.vendor,
      gatewayIp: data.gatewayIp.present ? data.gatewayIp.value : this.gatewayIp,
      verdict: data.verdict.present ? data.verdict.value : this.verdict,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WifiScan(')
          ..write('id: $id, ')
          ..write('ssid: $ssid, ')
          ..write('bssid: $bssid, ')
          ..write('securityType: $securityType, ')
          ..write('vendor: $vendor, ')
          ..write('gatewayIp: $gatewayIp, ')
          ..write('verdict: $verdict, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ssid,
    bssid,
    securityType,
    vendor,
    gatewayIp,
    verdict,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WifiScan &&
          other.id == this.id &&
          other.ssid == this.ssid &&
          other.bssid == this.bssid &&
          other.securityType == this.securityType &&
          other.vendor == this.vendor &&
          other.gatewayIp == this.gatewayIp &&
          other.verdict == this.verdict &&
          other.createdAt == this.createdAt);
}

class WifiScansCompanion extends UpdateCompanion<WifiScan> {
  final Value<String> id;
  final Value<String?> ssid;
  final Value<String?> bssid;
  final Value<String?> securityType;
  final Value<String?> vendor;
  final Value<String?> gatewayIp;
  final Value<String> verdict;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const WifiScansCompanion({
    this.id = const Value.absent(),
    this.ssid = const Value.absent(),
    this.bssid = const Value.absent(),
    this.securityType = const Value.absent(),
    this.vendor = const Value.absent(),
    this.gatewayIp = const Value.absent(),
    this.verdict = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WifiScansCompanion.insert({
    this.id = const Value.absent(),
    this.ssid = const Value.absent(),
    this.bssid = const Value.absent(),
    this.securityType = const Value.absent(),
    this.vendor = const Value.absent(),
    this.gatewayIp = const Value.absent(),
    required String verdict,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : verdict = Value(verdict);
  static Insertable<WifiScan> custom({
    Expression<String>? id,
    Expression<String>? ssid,
    Expression<String>? bssid,
    Expression<String>? securityType,
    Expression<String>? vendor,
    Expression<String>? gatewayIp,
    Expression<String>? verdict,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ssid != null) 'ssid': ssid,
      if (bssid != null) 'bssid': bssid,
      if (securityType != null) 'security_type': securityType,
      if (vendor != null) 'vendor': vendor,
      if (gatewayIp != null) 'gateway_ip': gatewayIp,
      if (verdict != null) 'verdict': verdict,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WifiScansCompanion copyWith({
    Value<String>? id,
    Value<String?>? ssid,
    Value<String?>? bssid,
    Value<String?>? securityType,
    Value<String?>? vendor,
    Value<String?>? gatewayIp,
    Value<String>? verdict,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return WifiScansCompanion(
      id: id ?? this.id,
      ssid: ssid ?? this.ssid,
      bssid: bssid ?? this.bssid,
      securityType: securityType ?? this.securityType,
      vendor: vendor ?? this.vendor,
      gatewayIp: gatewayIp ?? this.gatewayIp,
      verdict: verdict ?? this.verdict,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ssid.present) {
      map['ssid'] = Variable<String>(ssid.value);
    }
    if (bssid.present) {
      map['bssid'] = Variable<String>(bssid.value);
    }
    if (securityType.present) {
      map['security_type'] = Variable<String>(securityType.value);
    }
    if (vendor.present) {
      map['vendor'] = Variable<String>(vendor.value);
    }
    if (gatewayIp.present) {
      map['gateway_ip'] = Variable<String>(gatewayIp.value);
    }
    if (verdict.present) {
      map['verdict'] = Variable<String>(verdict.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WifiScansCompanion(')
          ..write('id: $id, ')
          ..write('ssid: $ssid, ')
          ..write('bssid: $bssid, ')
          ..write('securityType: $securityType, ')
          ..write('vendor: $vendor, ')
          ..write('gatewayIp: $gatewayIp, ')
          ..write('verdict: $verdict, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WifiFindingsTable extends WifiFindings
    with TableInfo<$WifiFindingsTable, WifiFinding> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WifiFindingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: newId,
  );
  static const VerificationMeta _scanIdMeta = const VerificationMeta('scanId');
  @override
  late final GeneratedColumn<String> scanId = GeneratedColumn<String>(
    'scan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES wifi_scans (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _probeMeta = const VerificationMeta('probe');
  @override
  late final GeneratedColumn<String> probe = GeneratedColumn<String>(
    'probe',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _severityMeta = const VerificationMeta(
    'severity',
  );
  @override
  late final GeneratedColumn<String> severity = GeneratedColumn<String>(
    'severity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailMeta = const VerificationMeta('detail');
  @override
  late final GeneratedColumn<String> detail = GeneratedColumn<String>(
    'detail',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _adviceMeta = const VerificationMeta('advice');
  @override
  late final GeneratedColumn<String> advice = GeneratedColumn<String>(
    'advice',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _matchedIdsMeta = const VerificationMeta(
    'matchedIds',
  );
  @override
  late final GeneratedColumn<String> matchedIds = GeneratedColumn<String>(
    'matched_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: DateTime.now,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    scanId,
    probe,
    severity,
    status,
    title,
    detail,
    advice,
    matchedIds,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wifi_findings';
  @override
  VerificationContext validateIntegrity(
    Insertable<WifiFinding> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('scan_id')) {
      context.handle(
        _scanIdMeta,
        scanId.isAcceptableOrUnknown(data['scan_id']!, _scanIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scanIdMeta);
    }
    if (data.containsKey('probe')) {
      context.handle(
        _probeMeta,
        probe.isAcceptableOrUnknown(data['probe']!, _probeMeta),
      );
    } else if (isInserting) {
      context.missing(_probeMeta);
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    } else if (isInserting) {
      context.missing(_severityMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('detail')) {
      context.handle(
        _detailMeta,
        detail.isAcceptableOrUnknown(data['detail']!, _detailMeta),
      );
    }
    if (data.containsKey('advice')) {
      context.handle(
        _adviceMeta,
        advice.isAcceptableOrUnknown(data['advice']!, _adviceMeta),
      );
    }
    if (data.containsKey('matched_ids')) {
      context.handle(
        _matchedIdsMeta,
        matchedIds.isAcceptableOrUnknown(data['matched_ids']!, _matchedIdsMeta),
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
  WifiFinding map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WifiFinding(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      scanId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scan_id'],
      )!,
      probe: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}probe'],
      )!,
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}severity'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      detail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail'],
      ),
      advice: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}advice'],
      ),
      matchedIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}matched_ids'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $WifiFindingsTable createAlias(String alias) {
    return $WifiFindingsTable(attachedDatabase, alias);
  }
}

class WifiFinding extends DataClass implements Insertable<WifiFinding> {
  final String id;
  final String scanId;
  final String probe;
  final String severity;

  /// 'pass' | 'fail' | 'unknown' — `unknown` means the probe errored or timed
  /// out, kept distinct from `pass` so a degraded check never reads as a clean
  /// bill of health.
  final String status;
  final String title;
  final String? detail;
  final String? advice;

  /// Postgres held this as `text[]`; SQLite has no array type, so the matched
  /// dataset ids are stored as a JSON array string and converted at the query
  /// boundary (`row_mapping.dart`).
  final String matchedIds;
  final DateTime createdAt;
  const WifiFinding({
    required this.id,
    required this.scanId,
    required this.probe,
    required this.severity,
    required this.status,
    required this.title,
    this.detail,
    this.advice,
    required this.matchedIds,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['scan_id'] = Variable<String>(scanId);
    map['probe'] = Variable<String>(probe);
    map['severity'] = Variable<String>(severity);
    map['status'] = Variable<String>(status);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || detail != null) {
      map['detail'] = Variable<String>(detail);
    }
    if (!nullToAbsent || advice != null) {
      map['advice'] = Variable<String>(advice);
    }
    map['matched_ids'] = Variable<String>(matchedIds);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  WifiFindingsCompanion toCompanion(bool nullToAbsent) {
    return WifiFindingsCompanion(
      id: Value(id),
      scanId: Value(scanId),
      probe: Value(probe),
      severity: Value(severity),
      status: Value(status),
      title: Value(title),
      detail: detail == null && nullToAbsent
          ? const Value.absent()
          : Value(detail),
      advice: advice == null && nullToAbsent
          ? const Value.absent()
          : Value(advice),
      matchedIds: Value(matchedIds),
      createdAt: Value(createdAt),
    );
  }

  factory WifiFinding.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WifiFinding(
      id: serializer.fromJson<String>(json['id']),
      scanId: serializer.fromJson<String>(json['scanId']),
      probe: serializer.fromJson<String>(json['probe']),
      severity: serializer.fromJson<String>(json['severity']),
      status: serializer.fromJson<String>(json['status']),
      title: serializer.fromJson<String>(json['title']),
      detail: serializer.fromJson<String?>(json['detail']),
      advice: serializer.fromJson<String?>(json['advice']),
      matchedIds: serializer.fromJson<String>(json['matchedIds']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'scanId': serializer.toJson<String>(scanId),
      'probe': serializer.toJson<String>(probe),
      'severity': serializer.toJson<String>(severity),
      'status': serializer.toJson<String>(status),
      'title': serializer.toJson<String>(title),
      'detail': serializer.toJson<String?>(detail),
      'advice': serializer.toJson<String?>(advice),
      'matchedIds': serializer.toJson<String>(matchedIds),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  WifiFinding copyWith({
    String? id,
    String? scanId,
    String? probe,
    String? severity,
    String? status,
    String? title,
    Value<String?> detail = const Value.absent(),
    Value<String?> advice = const Value.absent(),
    String? matchedIds,
    DateTime? createdAt,
  }) => WifiFinding(
    id: id ?? this.id,
    scanId: scanId ?? this.scanId,
    probe: probe ?? this.probe,
    severity: severity ?? this.severity,
    status: status ?? this.status,
    title: title ?? this.title,
    detail: detail.present ? detail.value : this.detail,
    advice: advice.present ? advice.value : this.advice,
    matchedIds: matchedIds ?? this.matchedIds,
    createdAt: createdAt ?? this.createdAt,
  );
  WifiFinding copyWithCompanion(WifiFindingsCompanion data) {
    return WifiFinding(
      id: data.id.present ? data.id.value : this.id,
      scanId: data.scanId.present ? data.scanId.value : this.scanId,
      probe: data.probe.present ? data.probe.value : this.probe,
      severity: data.severity.present ? data.severity.value : this.severity,
      status: data.status.present ? data.status.value : this.status,
      title: data.title.present ? data.title.value : this.title,
      detail: data.detail.present ? data.detail.value : this.detail,
      advice: data.advice.present ? data.advice.value : this.advice,
      matchedIds: data.matchedIds.present
          ? data.matchedIds.value
          : this.matchedIds,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WifiFinding(')
          ..write('id: $id, ')
          ..write('scanId: $scanId, ')
          ..write('probe: $probe, ')
          ..write('severity: $severity, ')
          ..write('status: $status, ')
          ..write('title: $title, ')
          ..write('detail: $detail, ')
          ..write('advice: $advice, ')
          ..write('matchedIds: $matchedIds, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    scanId,
    probe,
    severity,
    status,
    title,
    detail,
    advice,
    matchedIds,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WifiFinding &&
          other.id == this.id &&
          other.scanId == this.scanId &&
          other.probe == this.probe &&
          other.severity == this.severity &&
          other.status == this.status &&
          other.title == this.title &&
          other.detail == this.detail &&
          other.advice == this.advice &&
          other.matchedIds == this.matchedIds &&
          other.createdAt == this.createdAt);
}

class WifiFindingsCompanion extends UpdateCompanion<WifiFinding> {
  final Value<String> id;
  final Value<String> scanId;
  final Value<String> probe;
  final Value<String> severity;
  final Value<String> status;
  final Value<String> title;
  final Value<String?> detail;
  final Value<String?> advice;
  final Value<String> matchedIds;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const WifiFindingsCompanion({
    this.id = const Value.absent(),
    this.scanId = const Value.absent(),
    this.probe = const Value.absent(),
    this.severity = const Value.absent(),
    this.status = const Value.absent(),
    this.title = const Value.absent(),
    this.detail = const Value.absent(),
    this.advice = const Value.absent(),
    this.matchedIds = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WifiFindingsCompanion.insert({
    this.id = const Value.absent(),
    required String scanId,
    required String probe,
    required String severity,
    required String status,
    required String title,
    this.detail = const Value.absent(),
    this.advice = const Value.absent(),
    this.matchedIds = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : scanId = Value(scanId),
       probe = Value(probe),
       severity = Value(severity),
       status = Value(status),
       title = Value(title);
  static Insertable<WifiFinding> custom({
    Expression<String>? id,
    Expression<String>? scanId,
    Expression<String>? probe,
    Expression<String>? severity,
    Expression<String>? status,
    Expression<String>? title,
    Expression<String>? detail,
    Expression<String>? advice,
    Expression<String>? matchedIds,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scanId != null) 'scan_id': scanId,
      if (probe != null) 'probe': probe,
      if (severity != null) 'severity': severity,
      if (status != null) 'status': status,
      if (title != null) 'title': title,
      if (detail != null) 'detail': detail,
      if (advice != null) 'advice': advice,
      if (matchedIds != null) 'matched_ids': matchedIds,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WifiFindingsCompanion copyWith({
    Value<String>? id,
    Value<String>? scanId,
    Value<String>? probe,
    Value<String>? severity,
    Value<String>? status,
    Value<String>? title,
    Value<String?>? detail,
    Value<String?>? advice,
    Value<String>? matchedIds,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return WifiFindingsCompanion(
      id: id ?? this.id,
      scanId: scanId ?? this.scanId,
      probe: probe ?? this.probe,
      severity: severity ?? this.severity,
      status: status ?? this.status,
      title: title ?? this.title,
      detail: detail ?? this.detail,
      advice: advice ?? this.advice,
      matchedIds: matchedIds ?? this.matchedIds,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (scanId.present) {
      map['scan_id'] = Variable<String>(scanId.value);
    }
    if (probe.present) {
      map['probe'] = Variable<String>(probe.value);
    }
    if (severity.present) {
      map['severity'] = Variable<String>(severity.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    if (advice.present) {
      map['advice'] = Variable<String>(advice.value);
    }
    if (matchedIds.present) {
      map['matched_ids'] = Variable<String>(matchedIds.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WifiFindingsCompanion(')
          ..write('id: $id, ')
          ..write('scanId: $scanId, ')
          ..write('probe: $probe, ')
          ..write('severity: $severity, ')
          ..write('status: $status, ')
          ..write('title: $title, ')
          ..write('detail: $detail, ')
          ..write('advice: $advice, ')
          ..write('matchedIds: $matchedIds, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProfilesTable extends Profiles with TableInfo<$ProfilesTable, Profile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _settingsMeta = const VerificationMeta(
    'settings',
  );
  @override
  late final GeneratedColumn<String> settings = GeneratedColumn<String>(
    'settings',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    clientDefault: DateTime.now,
  );
  @override
  List<GeneratedColumn> get $columns => [id, displayName, settings, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<Profile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('settings')) {
      context.handle(
        _settingsMeta,
        settings.isAcceptableOrUnknown(data['settings']!, _settingsMeta),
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
  Profile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Profile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      ),
      settings: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}settings'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ProfilesTable createAlias(String alias) {
    return $ProfilesTable(attachedDatabase, alias);
  }
}

class Profile extends DataClass implements Insertable<Profile> {
  final String id;
  final String? displayName;

  /// Free-form app preferences, JSON-encoded (Postgres `jsonb`).
  final String settings;
  final DateTime createdAt;
  const Profile({
    required this.id,
    this.displayName,
    required this.settings,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || displayName != null) {
      map['display_name'] = Variable<String>(displayName);
    }
    map['settings'] = Variable<String>(settings);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ProfilesCompanion toCompanion(bool nullToAbsent) {
    return ProfilesCompanion(
      id: Value(id),
      displayName: displayName == null && nullToAbsent
          ? const Value.absent()
          : Value(displayName),
      settings: Value(settings),
      createdAt: Value(createdAt),
    );
  }

  factory Profile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Profile(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String?>(json['displayName']),
      settings: serializer.fromJson<String>(json['settings']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'displayName': serializer.toJson<String?>(displayName),
      'settings': serializer.toJson<String>(settings),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Profile copyWith({
    String? id,
    Value<String?> displayName = const Value.absent(),
    String? settings,
    DateTime? createdAt,
  }) => Profile(
    id: id ?? this.id,
    displayName: displayName.present ? displayName.value : this.displayName,
    settings: settings ?? this.settings,
    createdAt: createdAt ?? this.createdAt,
  );
  Profile copyWithCompanion(ProfilesCompanion data) {
    return Profile(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      settings: data.settings.present ? data.settings.value : this.settings,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Profile(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('settings: $settings, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, displayName, settings, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Profile &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.settings == this.settings &&
          other.createdAt == this.createdAt);
}

class ProfilesCompanion extends UpdateCompanion<Profile> {
  final Value<String> id;
  final Value<String?> displayName;
  final Value<String> settings;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const ProfilesCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.settings = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfilesCompanion.insert({
    required String id,
    this.displayName = const Value.absent(),
    this.settings = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<Profile> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? settings,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (settings != null) 'settings': settings,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfilesCompanion copyWith({
    Value<String>? id,
    Value<String?>? displayName,
    Value<String>? settings,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return ProfilesCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      settings: settings ?? this.settings,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (settings.present) {
      map['settings'] = Variable<String>(settings.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfilesCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('settings: $settings, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SubappSettingsTable extends SubappSettings
    with TableInfo<$SubappSettingsTable, SubappSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubappSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _subappIdMeta = const VerificationMeta(
    'subappId',
  );
  @override
  late final GeneratedColumn<String> subappId = GeneratedColumn<String>(
    'subapp_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _settingsMeta = const VerificationMeta(
    'settings',
  );
  @override
  late final GeneratedColumn<String> settings = GeneratedColumn<String>(
    'settings',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    subappId,
    enabled,
    sortOrder,
    settings,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subapp_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SubappSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('subapp_id')) {
      context.handle(
        _subappIdMeta,
        subappId.isAcceptableOrUnknown(data['subapp_id']!, _subappIdMeta),
      );
    } else if (isInserting) {
      context.missing(_subappIdMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('settings')) {
      context.handle(
        _settingsMeta,
        settings.isAcceptableOrUnknown(data['settings']!, _settingsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {subappId};
  @override
  SubappSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubappSetting(
      subappId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subapp_id'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      settings: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}settings'],
      )!,
    );
  }

  @override
  $SubappSettingsTable createAlias(String alias) {
    return $SubappSettingsTable(attachedDatabase, alias);
  }
}

class SubappSetting extends DataClass implements Insertable<SubappSetting> {
  final String subappId;
  final bool enabled;
  final int sortOrder;

  /// JSON-encoded settings blob (Postgres `jsonb`).
  final String settings;
  const SubappSetting({
    required this.subappId,
    required this.enabled,
    required this.sortOrder,
    required this.settings,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['subapp_id'] = Variable<String>(subappId);
    map['enabled'] = Variable<bool>(enabled);
    map['sort_order'] = Variable<int>(sortOrder);
    map['settings'] = Variable<String>(settings);
    return map;
  }

  SubappSettingsCompanion toCompanion(bool nullToAbsent) {
    return SubappSettingsCompanion(
      subappId: Value(subappId),
      enabled: Value(enabled),
      sortOrder: Value(sortOrder),
      settings: Value(settings),
    );
  }

  factory SubappSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubappSetting(
      subappId: serializer.fromJson<String>(json['subappId']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      settings: serializer.fromJson<String>(json['settings']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'subappId': serializer.toJson<String>(subappId),
      'enabled': serializer.toJson<bool>(enabled),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'settings': serializer.toJson<String>(settings),
    };
  }

  SubappSetting copyWith({
    String? subappId,
    bool? enabled,
    int? sortOrder,
    String? settings,
  }) => SubappSetting(
    subappId: subappId ?? this.subappId,
    enabled: enabled ?? this.enabled,
    sortOrder: sortOrder ?? this.sortOrder,
    settings: settings ?? this.settings,
  );
  SubappSetting copyWithCompanion(SubappSettingsCompanion data) {
    return SubappSetting(
      subappId: data.subappId.present ? data.subappId.value : this.subappId,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      settings: data.settings.present ? data.settings.value : this.settings,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubappSetting(')
          ..write('subappId: $subappId, ')
          ..write('enabled: $enabled, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('settings: $settings')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(subappId, enabled, sortOrder, settings);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubappSetting &&
          other.subappId == this.subappId &&
          other.enabled == this.enabled &&
          other.sortOrder == this.sortOrder &&
          other.settings == this.settings);
}

class SubappSettingsCompanion extends UpdateCompanion<SubappSetting> {
  final Value<String> subappId;
  final Value<bool> enabled;
  final Value<int> sortOrder;
  final Value<String> settings;
  final Value<int> rowid;
  const SubappSettingsCompanion({
    this.subappId = const Value.absent(),
    this.enabled = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.settings = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SubappSettingsCompanion.insert({
    required String subappId,
    this.enabled = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.settings = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : subappId = Value(subappId);
  static Insertable<SubappSetting> custom({
    Expression<String>? subappId,
    Expression<bool>? enabled,
    Expression<int>? sortOrder,
    Expression<String>? settings,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (subappId != null) 'subapp_id': subappId,
      if (enabled != null) 'enabled': enabled,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (settings != null) 'settings': settings,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SubappSettingsCompanion copyWith({
    Value<String>? subappId,
    Value<bool>? enabled,
    Value<int>? sortOrder,
    Value<String>? settings,
    Value<int>? rowid,
  }) {
    return SubappSettingsCompanion(
      subappId: subappId ?? this.subappId,
      enabled: enabled ?? this.enabled,
      sortOrder: sortOrder ?? this.sortOrder,
      settings: settings ?? this.settings,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (subappId.present) {
      map['subapp_id'] = Variable<String>(subappId.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (settings.present) {
      map['settings'] = Variable<String>(settings.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubappSettingsCompanion(')
          ..write('subappId: $subappId, ')
          ..write('enabled: $enabled, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('settings: $settings, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $GroceryCategoriesTable groceryCategories =
      $GroceryCategoriesTable(this);
  late final $GroceryProductsTable groceryProducts = $GroceryProductsTable(
    this,
  );
  late final $GroceryListsTable groceryLists = $GroceryListsTable(this);
  late final $GroceryListItemsTable groceryListItems = $GroceryListItemsTable(
    this,
  );
  late final $GroceryPriceEntriesTable groceryPriceEntries =
      $GroceryPriceEntriesTable(this);
  late final $GroceryListRemindersTable groceryListReminders =
      $GroceryListRemindersTable(this);
  late final $WifiScansTable wifiScans = $WifiScansTable(this);
  late final $WifiFindingsTable wifiFindings = $WifiFindingsTable(this);
  late final $ProfilesTable profiles = $ProfilesTable(this);
  late final $SubappSettingsTable subappSettings = $SubappSettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    groceryCategories,
    groceryProducts,
    groceryLists,
    groceryListItems,
    groceryPriceEntries,
    groceryListReminders,
    wifiScans,
    wifiFindings,
    profiles,
    subappSettings,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'grocery_categories',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('grocery_products', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'grocery_lists',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('grocery_list_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'grocery_products',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('grocery_price_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'grocery_list_items',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('grocery_price_entries', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'grocery_lists',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('grocery_list_reminders', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'wifi_scans',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('wifi_findings', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$GroceryCategoriesTableCreateCompanionBuilder =
    GroceryCategoriesCompanion Function({
      Value<String> id,
      required String name,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$GroceryCategoriesTableUpdateCompanionBuilder =
    GroceryCategoriesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$GroceryCategoriesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $GroceryCategoriesTable,
          GroceryCategory
        > {
  $$GroceryCategoriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$GroceryProductsTable, List<GroceryProduct>>
  _groceryProductsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.groceryProducts,
    aliasName: 'grocery_categories__id__grocery_products__category_id',
  );

  $$GroceryProductsTableProcessedTableManager get groceryProductsRefs {
    final manager = $$GroceryProductsTableTableManager(
      $_db,
      $_db.groceryProducts,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _groceryProductsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GroceryCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $GroceryCategoriesTable> {
  $$GroceryCategoriesTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> groceryProductsRefs(
    Expression<bool> Function($$GroceryProductsTableFilterComposer f) f,
  ) {
    final $$GroceryProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groceryProducts,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryProductsTableFilterComposer(
            $db: $db,
            $table: $db.groceryProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GroceryCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $GroceryCategoriesTable> {
  $$GroceryCategoriesTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GroceryCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroceryCategoriesTable> {
  $$GroceryCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> groceryProductsRefs<T extends Object>(
    Expression<T> Function($$GroceryProductsTableAnnotationComposer a) f,
  ) {
    final $$GroceryProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groceryProducts,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.groceryProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GroceryCategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GroceryCategoriesTable,
          GroceryCategory,
          $$GroceryCategoriesTableFilterComposer,
          $$GroceryCategoriesTableOrderingComposer,
          $$GroceryCategoriesTableAnnotationComposer,
          $$GroceryCategoriesTableCreateCompanionBuilder,
          $$GroceryCategoriesTableUpdateCompanionBuilder,
          (GroceryCategory, $$GroceryCategoriesTableReferences),
          GroceryCategory,
          PrefetchHooks Function({bool groceryProductsRefs})
        > {
  $$GroceryCategoriesTableTableManager(
    _$AppDatabase db,
    $GroceryCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroceryCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroceryCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroceryCategoriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryCategoriesCompanion(
                id: id,
                name: name,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String name,
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryCategoriesCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$GroceryCategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({groceryProductsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (groceryProductsRefs) db.groceryProducts,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (groceryProductsRefs)
                    await $_getPrefetchedData<
                      GroceryCategory,
                      $GroceryCategoriesTable,
                      GroceryProduct
                    >(
                      currentTable: table,
                      referencedTable: $$GroceryCategoriesTableReferences
                          ._groceryProductsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$GroceryCategoriesTableReferences(
                            db,
                            table,
                            p0,
                          ).groceryProductsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.categoryId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$GroceryCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GroceryCategoriesTable,
      GroceryCategory,
      $$GroceryCategoriesTableFilterComposer,
      $$GroceryCategoriesTableOrderingComposer,
      $$GroceryCategoriesTableAnnotationComposer,
      $$GroceryCategoriesTableCreateCompanionBuilder,
      $$GroceryCategoriesTableUpdateCompanionBuilder,
      (GroceryCategory, $$GroceryCategoriesTableReferences),
      GroceryCategory,
      PrefetchHooks Function({bool groceryProductsRefs})
    >;
typedef $$GroceryProductsTableCreateCompanionBuilder =
    GroceryProductsCompanion Function({
      Value<String> id,
      Value<String?> barcode,
      required String name,
      Value<String?> brand,
      Value<String?> unit,
      Value<String?> imageUrl,
      Value<bool> offSynced,
      Value<String?> categoryId,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$GroceryProductsTableUpdateCompanionBuilder =
    GroceryProductsCompanion Function({
      Value<String> id,
      Value<String?> barcode,
      Value<String> name,
      Value<String?> brand,
      Value<String?> unit,
      Value<String?> imageUrl,
      Value<bool> offSynced,
      Value<String?> categoryId,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$GroceryProductsTableReferences
    extends
        BaseReferences<_$AppDatabase, $GroceryProductsTable, GroceryProduct> {
  $$GroceryProductsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $GroceryCategoriesTable _categoryIdTable(_$AppDatabase db) => db
      .groceryCategories
      .createAlias('grocery_products__category_id__grocery_categories__id');

  $$GroceryCategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<String>('category_id');
    if ($_column == null) return null;
    final manager = $$GroceryCategoriesTableTableManager(
      $_db,
      $_db.groceryCategories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$GroceryListItemsTable, List<GroceryListItem>>
  _groceryListItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.groceryListItems,
    aliasName: 'grocery_products__id__grocery_list_items__product_id',
  );

  $$GroceryListItemsTableProcessedTableManager get groceryListItemsRefs {
    final manager = $$GroceryListItemsTableTableManager(
      $_db,
      $_db.groceryListItems,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _groceryListItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GroceryPriceEntriesTable, List<GroceryPriceEntry>>
  _groceryPriceEntriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.groceryPriceEntries,
        aliasName: 'grocery_products__id__grocery_price_entries__product_id',
      );

  $$GroceryPriceEntriesTableProcessedTableManager get groceryPriceEntriesRefs {
    final manager = $$GroceryPriceEntriesTableTableManager(
      $_db,
      $_db.groceryPriceEntries,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _groceryPriceEntriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GroceryProductsTableFilterComposer
    extends Composer<_$AppDatabase, $GroceryProductsTable> {
  $$GroceryProductsTableFilterComposer({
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

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get offSynced => $composableBuilder(
    column: $table.offSynced,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$GroceryCategoriesTableFilterComposer get categoryId {
    final $$GroceryCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.groceryCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.groceryCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> groceryListItemsRefs(
    Expression<bool> Function($$GroceryListItemsTableFilterComposer f) f,
  ) {
    final $$GroceryListItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groceryListItems,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListItemsTableFilterComposer(
            $db: $db,
            $table: $db.groceryListItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> groceryPriceEntriesRefs(
    Expression<bool> Function($$GroceryPriceEntriesTableFilterComposer f) f,
  ) {
    final $$GroceryPriceEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groceryPriceEntries,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryPriceEntriesTableFilterComposer(
            $db: $db,
            $table: $db.groceryPriceEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GroceryProductsTableOrderingComposer
    extends Composer<_$AppDatabase, $GroceryProductsTable> {
  $$GroceryProductsTableOrderingComposer({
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

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get offSynced => $composableBuilder(
    column: $table.offSynced,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$GroceryCategoriesTableOrderingComposer get categoryId {
    final $$GroceryCategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.groceryCategories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryCategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.groceryCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroceryProductsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroceryProductsTable> {
  $$GroceryProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => column);

  GeneratedColumn<bool> get offSynced =>
      $composableBuilder(column: $table.offSynced, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$GroceryCategoriesTableAnnotationComposer get categoryId {
    final $$GroceryCategoriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.categoryId,
          referencedTable: $db.groceryCategories,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$GroceryCategoriesTableAnnotationComposer(
                $db: $db,
                $table: $db.groceryCategories,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  Expression<T> groceryListItemsRefs<T extends Object>(
    Expression<T> Function($$GroceryListItemsTableAnnotationComposer a) f,
  ) {
    final $$GroceryListItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groceryListItems,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.groceryListItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> groceryPriceEntriesRefs<T extends Object>(
    Expression<T> Function($$GroceryPriceEntriesTableAnnotationComposer a) f,
  ) {
    final $$GroceryPriceEntriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.groceryPriceEntries,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$GroceryPriceEntriesTableAnnotationComposer(
                $db: $db,
                $table: $db.groceryPriceEntries,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$GroceryProductsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GroceryProductsTable,
          GroceryProduct,
          $$GroceryProductsTableFilterComposer,
          $$GroceryProductsTableOrderingComposer,
          $$GroceryProductsTableAnnotationComposer,
          $$GroceryProductsTableCreateCompanionBuilder,
          $$GroceryProductsTableUpdateCompanionBuilder,
          (GroceryProduct, $$GroceryProductsTableReferences),
          GroceryProduct,
          PrefetchHooks Function({
            bool categoryId,
            bool groceryListItemsRefs,
            bool groceryPriceEntriesRefs,
          })
        > {
  $$GroceryProductsTableTableManager(
    _$AppDatabase db,
    $GroceryProductsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroceryProductsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroceryProductsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroceryProductsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> brand = const Value.absent(),
                Value<String?> unit = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<bool> offSynced = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryProductsCompanion(
                id: id,
                barcode: barcode,
                name: name,
                brand: brand,
                unit: unit,
                imageUrl: imageUrl,
                offSynced: offSynced,
                categoryId: categoryId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                required String name,
                Value<String?> brand = const Value.absent(),
                Value<String?> unit = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<bool> offSynced = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryProductsCompanion.insert(
                id: id,
                barcode: barcode,
                name: name,
                brand: brand,
                unit: unit,
                imageUrl: imageUrl,
                offSynced: offSynced,
                categoryId: categoryId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$GroceryProductsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                categoryId = false,
                groceryListItemsRefs = false,
                groceryPriceEntriesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (groceryListItemsRefs) db.groceryListItems,
                    if (groceryPriceEntriesRefs) db.groceryPriceEntries,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (categoryId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.categoryId,
                                    referencedTable:
                                        $$GroceryProductsTableReferences
                                            ._categoryIdTable(db),
                                    referencedColumn:
                                        $$GroceryProductsTableReferences
                                            ._categoryIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (groceryListItemsRefs)
                        await $_getPrefetchedData<
                          GroceryProduct,
                          $GroceryProductsTable,
                          GroceryListItem
                        >(
                          currentTable: table,
                          referencedTable: $$GroceryProductsTableReferences
                              ._groceryListItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroceryProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).groceryListItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.productId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (groceryPriceEntriesRefs)
                        await $_getPrefetchedData<
                          GroceryProduct,
                          $GroceryProductsTable,
                          GroceryPriceEntry
                        >(
                          currentTable: table,
                          referencedTable: $$GroceryProductsTableReferences
                              ._groceryPriceEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroceryProductsTableReferences(
                                db,
                                table,
                                p0,
                              ).groceryPriceEntriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.productId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$GroceryProductsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GroceryProductsTable,
      GroceryProduct,
      $$GroceryProductsTableFilterComposer,
      $$GroceryProductsTableOrderingComposer,
      $$GroceryProductsTableAnnotationComposer,
      $$GroceryProductsTableCreateCompanionBuilder,
      $$GroceryProductsTableUpdateCompanionBuilder,
      (GroceryProduct, $$GroceryProductsTableReferences),
      GroceryProduct,
      PrefetchHooks Function({
        bool categoryId,
        bool groceryListItemsRefs,
        bool groceryPriceEntriesRefs,
      })
    >;
typedef $$GroceryListsTableCreateCompanionBuilder =
    GroceryListsCompanion Function({
      Value<String> id,
      required String name,
      Value<String?> store,
      Value<String> status,
      required DateTime listDate,
      Value<DateTime?> shoppedAt,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$GroceryListsTableUpdateCompanionBuilder =
    GroceryListsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> store,
      Value<String> status,
      Value<DateTime> listDate,
      Value<DateTime?> shoppedAt,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$GroceryListsTableReferences
    extends BaseReferences<_$AppDatabase, $GroceryListsTable, GroceryList> {
  $$GroceryListsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$GroceryListItemsTable, List<GroceryListItem>>
  _groceryListItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.groceryListItems,
    aliasName: 'grocery_lists__id__grocery_list_items__list_id',
  );

  $$GroceryListItemsTableProcessedTableManager get groceryListItemsRefs {
    final manager = $$GroceryListItemsTableTableManager(
      $_db,
      $_db.groceryListItems,
    ).filter((f) => f.listId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _groceryListItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $GroceryListRemindersTable,
    List<GroceryListReminder>
  >
  _groceryListRemindersRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.groceryListReminders,
        aliasName: 'grocery_lists__id__grocery_list_reminders__list_id',
      );

  $$GroceryListRemindersTableProcessedTableManager
  get groceryListRemindersRefs {
    final manager = $$GroceryListRemindersTableTableManager(
      $_db,
      $_db.groceryListReminders,
    ).filter((f) => f.listId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _groceryListRemindersRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GroceryListsTableFilterComposer
    extends Composer<_$AppDatabase, $GroceryListsTable> {
  $$GroceryListsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get store => $composableBuilder(
    column: $table.store,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get listDate => $composableBuilder(
    column: $table.listDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get shoppedAt => $composableBuilder(
    column: $table.shoppedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> groceryListItemsRefs(
    Expression<bool> Function($$GroceryListItemsTableFilterComposer f) f,
  ) {
    final $$GroceryListItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groceryListItems,
      getReferencedColumn: (t) => t.listId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListItemsTableFilterComposer(
            $db: $db,
            $table: $db.groceryListItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> groceryListRemindersRefs(
    Expression<bool> Function($$GroceryListRemindersTableFilterComposer f) f,
  ) {
    final $$GroceryListRemindersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groceryListReminders,
      getReferencedColumn: (t) => t.listId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListRemindersTableFilterComposer(
            $db: $db,
            $table: $db.groceryListReminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GroceryListsTableOrderingComposer
    extends Composer<_$AppDatabase, $GroceryListsTable> {
  $$GroceryListsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get store => $composableBuilder(
    column: $table.store,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get listDate => $composableBuilder(
    column: $table.listDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get shoppedAt => $composableBuilder(
    column: $table.shoppedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GroceryListsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroceryListsTable> {
  $$GroceryListsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get store =>
      $composableBuilder(column: $table.store, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get listDate =>
      $composableBuilder(column: $table.listDate, builder: (column) => column);

  GeneratedColumn<DateTime> get shoppedAt =>
      $composableBuilder(column: $table.shoppedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> groceryListItemsRefs<T extends Object>(
    Expression<T> Function($$GroceryListItemsTableAnnotationComposer a) f,
  ) {
    final $$GroceryListItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groceryListItems,
      getReferencedColumn: (t) => t.listId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.groceryListItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> groceryListRemindersRefs<T extends Object>(
    Expression<T> Function($$GroceryListRemindersTableAnnotationComposer a) f,
  ) {
    final $$GroceryListRemindersTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.groceryListReminders,
          getReferencedColumn: (t) => t.listId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$GroceryListRemindersTableAnnotationComposer(
                $db: $db,
                $table: $db.groceryListReminders,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$GroceryListsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GroceryListsTable,
          GroceryList,
          $$GroceryListsTableFilterComposer,
          $$GroceryListsTableOrderingComposer,
          $$GroceryListsTableAnnotationComposer,
          $$GroceryListsTableCreateCompanionBuilder,
          $$GroceryListsTableUpdateCompanionBuilder,
          (GroceryList, $$GroceryListsTableReferences),
          GroceryList,
          PrefetchHooks Function({
            bool groceryListItemsRefs,
            bool groceryListRemindersRefs,
          })
        > {
  $$GroceryListsTableTableManager(_$AppDatabase db, $GroceryListsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroceryListsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroceryListsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroceryListsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> store = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> listDate = const Value.absent(),
                Value<DateTime?> shoppedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryListsCompanion(
                id: id,
                name: name,
                store: store,
                status: status,
                listDate: listDate,
                shoppedAt: shoppedAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String name,
                Value<String?> store = const Value.absent(),
                Value<String> status = const Value.absent(),
                required DateTime listDate,
                Value<DateTime?> shoppedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryListsCompanion.insert(
                id: id,
                name: name,
                store: store,
                status: status,
                listDate: listDate,
                shoppedAt: shoppedAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$GroceryListsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                groceryListItemsRefs = false,
                groceryListRemindersRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (groceryListItemsRefs) db.groceryListItems,
                    if (groceryListRemindersRefs) db.groceryListReminders,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (groceryListItemsRefs)
                        await $_getPrefetchedData<
                          GroceryList,
                          $GroceryListsTable,
                          GroceryListItem
                        >(
                          currentTable: table,
                          referencedTable: $$GroceryListsTableReferences
                              ._groceryListItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroceryListsTableReferences(
                                db,
                                table,
                                p0,
                              ).groceryListItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.listId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (groceryListRemindersRefs)
                        await $_getPrefetchedData<
                          GroceryList,
                          $GroceryListsTable,
                          GroceryListReminder
                        >(
                          currentTable: table,
                          referencedTable: $$GroceryListsTableReferences
                              ._groceryListRemindersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroceryListsTableReferences(
                                db,
                                table,
                                p0,
                              ).groceryListRemindersRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.listId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$GroceryListsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GroceryListsTable,
      GroceryList,
      $$GroceryListsTableFilterComposer,
      $$GroceryListsTableOrderingComposer,
      $$GroceryListsTableAnnotationComposer,
      $$GroceryListsTableCreateCompanionBuilder,
      $$GroceryListsTableUpdateCompanionBuilder,
      (GroceryList, $$GroceryListsTableReferences),
      GroceryList,
      PrefetchHooks Function({
        bool groceryListItemsRefs,
        bool groceryListRemindersRefs,
      })
    >;
typedef $$GroceryListItemsTableCreateCompanionBuilder =
    GroceryListItemsCompanion Function({
      Value<String> id,
      required String listId,
      required String productId,
      Value<double> quantity,
      Value<double?> price,
      Value<bool> checked,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$GroceryListItemsTableUpdateCompanionBuilder =
    GroceryListItemsCompanion Function({
      Value<String> id,
      Value<String> listId,
      Value<String> productId,
      Value<double> quantity,
      Value<double?> price,
      Value<bool> checked,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$GroceryListItemsTableReferences
    extends
        BaseReferences<_$AppDatabase, $GroceryListItemsTable, GroceryListItem> {
  $$GroceryListItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $GroceryListsTable _listIdTable(_$AppDatabase db) => db.groceryLists
      .createAlias('grocery_list_items__list_id__grocery_lists__id');

  $$GroceryListsTableProcessedTableManager get listId {
    final $_column = $_itemColumn<String>('list_id')!;

    final manager = $$GroceryListsTableTableManager(
      $_db,
      $_db.groceryLists,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_listIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $GroceryProductsTable _productIdTable(_$AppDatabase db) => db
      .groceryProducts
      .createAlias('grocery_list_items__product_id__grocery_products__id');

  $$GroceryProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$GroceryProductsTableTableManager(
      $_db,
      $_db.groceryProducts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$GroceryPriceEntriesTable, List<GroceryPriceEntry>>
  _groceryPriceEntriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.groceryPriceEntries,
        aliasName:
            'grocery_list_items__id__grocery_price_entries__list_item_id',
      );

  $$GroceryPriceEntriesTableProcessedTableManager get groceryPriceEntriesRefs {
    final manager = $$GroceryPriceEntriesTableTableManager(
      $_db,
      $_db.groceryPriceEntries,
    ).filter((f) => f.listItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _groceryPriceEntriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GroceryListItemsTableFilterComposer
    extends Composer<_$AppDatabase, $GroceryListItemsTable> {
  $$GroceryListItemsTableFilterComposer({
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

  ColumnFilters<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get checked => $composableBuilder(
    column: $table.checked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$GroceryListsTableFilterComposer get listId {
    final $$GroceryListsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.groceryLists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListsTableFilterComposer(
            $db: $db,
            $table: $db.groceryLists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GroceryProductsTableFilterComposer get productId {
    final $$GroceryProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.groceryProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryProductsTableFilterComposer(
            $db: $db,
            $table: $db.groceryProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> groceryPriceEntriesRefs(
    Expression<bool> Function($$GroceryPriceEntriesTableFilterComposer f) f,
  ) {
    final $$GroceryPriceEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groceryPriceEntries,
      getReferencedColumn: (t) => t.listItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryPriceEntriesTableFilterComposer(
            $db: $db,
            $table: $db.groceryPriceEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GroceryListItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $GroceryListItemsTable> {
  $$GroceryListItemsTableOrderingComposer({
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

  ColumnOrderings<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get checked => $composableBuilder(
    column: $table.checked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$GroceryListsTableOrderingComposer get listId {
    final $$GroceryListsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.groceryLists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListsTableOrderingComposer(
            $db: $db,
            $table: $db.groceryLists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GroceryProductsTableOrderingComposer get productId {
    final $$GroceryProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.groceryProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryProductsTableOrderingComposer(
            $db: $db,
            $table: $db.groceryProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroceryListItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroceryListItemsTable> {
  $$GroceryListItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<double> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  GeneratedColumn<bool> get checked =>
      $composableBuilder(column: $table.checked, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$GroceryListsTableAnnotationComposer get listId {
    final $$GroceryListsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.groceryLists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListsTableAnnotationComposer(
            $db: $db,
            $table: $db.groceryLists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GroceryProductsTableAnnotationComposer get productId {
    final $$GroceryProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.groceryProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.groceryProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> groceryPriceEntriesRefs<T extends Object>(
    Expression<T> Function($$GroceryPriceEntriesTableAnnotationComposer a) f,
  ) {
    final $$GroceryPriceEntriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.groceryPriceEntries,
          getReferencedColumn: (t) => t.listItemId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$GroceryPriceEntriesTableAnnotationComposer(
                $db: $db,
                $table: $db.groceryPriceEntries,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$GroceryListItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GroceryListItemsTable,
          GroceryListItem,
          $$GroceryListItemsTableFilterComposer,
          $$GroceryListItemsTableOrderingComposer,
          $$GroceryListItemsTableAnnotationComposer,
          $$GroceryListItemsTableCreateCompanionBuilder,
          $$GroceryListItemsTableUpdateCompanionBuilder,
          (GroceryListItem, $$GroceryListItemsTableReferences),
          GroceryListItem,
          PrefetchHooks Function({
            bool listId,
            bool productId,
            bool groceryPriceEntriesRefs,
          })
        > {
  $$GroceryListItemsTableTableManager(
    _$AppDatabase db,
    $GroceryListItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroceryListItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroceryListItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroceryListItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> listId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<double> quantity = const Value.absent(),
                Value<double?> price = const Value.absent(),
                Value<bool> checked = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryListItemsCompanion(
                id: id,
                listId: listId,
                productId: productId,
                quantity: quantity,
                price: price,
                checked: checked,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String listId,
                required String productId,
                Value<double> quantity = const Value.absent(),
                Value<double?> price = const Value.absent(),
                Value<bool> checked = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryListItemsCompanion.insert(
                id: id,
                listId: listId,
                productId: productId,
                quantity: quantity,
                price: price,
                checked: checked,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$GroceryListItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                listId = false,
                productId = false,
                groceryPriceEntriesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (groceryPriceEntriesRefs) db.groceryPriceEntries,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (listId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.listId,
                                    referencedTable:
                                        $$GroceryListItemsTableReferences
                                            ._listIdTable(db),
                                    referencedColumn:
                                        $$GroceryListItemsTableReferences
                                            ._listIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (productId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.productId,
                                    referencedTable:
                                        $$GroceryListItemsTableReferences
                                            ._productIdTable(db),
                                    referencedColumn:
                                        $$GroceryListItemsTableReferences
                                            ._productIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (groceryPriceEntriesRefs)
                        await $_getPrefetchedData<
                          GroceryListItem,
                          $GroceryListItemsTable,
                          GroceryPriceEntry
                        >(
                          currentTable: table,
                          referencedTable: $$GroceryListItemsTableReferences
                              ._groceryPriceEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroceryListItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).groceryPriceEntriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.listItemId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$GroceryListItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GroceryListItemsTable,
      GroceryListItem,
      $$GroceryListItemsTableFilterComposer,
      $$GroceryListItemsTableOrderingComposer,
      $$GroceryListItemsTableAnnotationComposer,
      $$GroceryListItemsTableCreateCompanionBuilder,
      $$GroceryListItemsTableUpdateCompanionBuilder,
      (GroceryListItem, $$GroceryListItemsTableReferences),
      GroceryListItem,
      PrefetchHooks Function({
        bool listId,
        bool productId,
        bool groceryPriceEntriesRefs,
      })
    >;
typedef $$GroceryPriceEntriesTableCreateCompanionBuilder =
    GroceryPriceEntriesCompanion Function({
      Value<String> id,
      required String productId,
      required double price,
      Value<String> source,
      Value<String?> listItemId,
      Value<DateTime> observedAt,
      Value<int> rowid,
    });
typedef $$GroceryPriceEntriesTableUpdateCompanionBuilder =
    GroceryPriceEntriesCompanion Function({
      Value<String> id,
      Value<String> productId,
      Value<double> price,
      Value<String> source,
      Value<String?> listItemId,
      Value<DateTime> observedAt,
      Value<int> rowid,
    });

final class $$GroceryPriceEntriesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $GroceryPriceEntriesTable,
          GroceryPriceEntry
        > {
  $$GroceryPriceEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $GroceryProductsTable _productIdTable(_$AppDatabase db) => db
      .groceryProducts
      .createAlias('grocery_price_entries__product_id__grocery_products__id');

  $$GroceryProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$GroceryProductsTableTableManager(
      $_db,
      $_db.groceryProducts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $GroceryListItemsTable _listItemIdTable(_$AppDatabase db) =>
      db.groceryListItems.createAlias(
        'grocery_price_entries__list_item_id__grocery_list_items__id',
      );

  $$GroceryListItemsTableProcessedTableManager? get listItemId {
    final $_column = $_itemColumn<String>('list_item_id');
    if ($_column == null) return null;
    final manager = $$GroceryListItemsTableTableManager(
      $_db,
      $_db.groceryListItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_listItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GroceryPriceEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $GroceryPriceEntriesTable> {
  $$GroceryPriceEntriesTableFilterComposer({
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

  ColumnFilters<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get observedAt => $composableBuilder(
    column: $table.observedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$GroceryProductsTableFilterComposer get productId {
    final $$GroceryProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.groceryProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryProductsTableFilterComposer(
            $db: $db,
            $table: $db.groceryProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GroceryListItemsTableFilterComposer get listItemId {
    final $$GroceryListItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listItemId,
      referencedTable: $db.groceryListItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListItemsTableFilterComposer(
            $db: $db,
            $table: $db.groceryListItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroceryPriceEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $GroceryPriceEntriesTable> {
  $$GroceryPriceEntriesTableOrderingComposer({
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

  ColumnOrderings<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get observedAt => $composableBuilder(
    column: $table.observedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$GroceryProductsTableOrderingComposer get productId {
    final $$GroceryProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.groceryProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryProductsTableOrderingComposer(
            $db: $db,
            $table: $db.groceryProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GroceryListItemsTableOrderingComposer get listItemId {
    final $$GroceryListItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listItemId,
      referencedTable: $db.groceryListItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListItemsTableOrderingComposer(
            $db: $db,
            $table: $db.groceryListItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroceryPriceEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroceryPriceEntriesTable> {
  $$GroceryPriceEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<DateTime> get observedAt => $composableBuilder(
    column: $table.observedAt,
    builder: (column) => column,
  );

  $$GroceryProductsTableAnnotationComposer get productId {
    final $$GroceryProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.groceryProducts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.groceryProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GroceryListItemsTableAnnotationComposer get listItemId {
    final $$GroceryListItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listItemId,
      referencedTable: $db.groceryListItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.groceryListItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroceryPriceEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GroceryPriceEntriesTable,
          GroceryPriceEntry,
          $$GroceryPriceEntriesTableFilterComposer,
          $$GroceryPriceEntriesTableOrderingComposer,
          $$GroceryPriceEntriesTableAnnotationComposer,
          $$GroceryPriceEntriesTableCreateCompanionBuilder,
          $$GroceryPriceEntriesTableUpdateCompanionBuilder,
          (GroceryPriceEntry, $$GroceryPriceEntriesTableReferences),
          GroceryPriceEntry,
          PrefetchHooks Function({bool productId, bool listItemId})
        > {
  $$GroceryPriceEntriesTableTableManager(
    _$AppDatabase db,
    $GroceryPriceEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroceryPriceEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroceryPriceEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$GroceryPriceEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<double> price = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String?> listItemId = const Value.absent(),
                Value<DateTime> observedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryPriceEntriesCompanion(
                id: id,
                productId: productId,
                price: price,
                source: source,
                listItemId: listItemId,
                observedAt: observedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String productId,
                required double price,
                Value<String> source = const Value.absent(),
                Value<String?> listItemId = const Value.absent(),
                Value<DateTime> observedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryPriceEntriesCompanion.insert(
                id: id,
                productId: productId,
                price: price,
                source: source,
                listItemId: listItemId,
                observedAt: observedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$GroceryPriceEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productId = false, listItemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (productId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.productId,
                                referencedTable:
                                    $$GroceryPriceEntriesTableReferences
                                        ._productIdTable(db),
                                referencedColumn:
                                    $$GroceryPriceEntriesTableReferences
                                        ._productIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (listItemId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.listItemId,
                                referencedTable:
                                    $$GroceryPriceEntriesTableReferences
                                        ._listItemIdTable(db),
                                referencedColumn:
                                    $$GroceryPriceEntriesTableReferences
                                        ._listItemIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GroceryPriceEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GroceryPriceEntriesTable,
      GroceryPriceEntry,
      $$GroceryPriceEntriesTableFilterComposer,
      $$GroceryPriceEntriesTableOrderingComposer,
      $$GroceryPriceEntriesTableAnnotationComposer,
      $$GroceryPriceEntriesTableCreateCompanionBuilder,
      $$GroceryPriceEntriesTableUpdateCompanionBuilder,
      (GroceryPriceEntry, $$GroceryPriceEntriesTableReferences),
      GroceryPriceEntry,
      PrefetchHooks Function({bool productId, bool listItemId})
    >;
typedef $$GroceryListRemindersTableCreateCompanionBuilder =
    GroceryListRemindersCompanion Function({
      Value<String> id,
      required String listId,
      required DateTime triggerAt,
      Value<String?> repeat,
      required int notificationId,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$GroceryListRemindersTableUpdateCompanionBuilder =
    GroceryListRemindersCompanion Function({
      Value<String> id,
      Value<String> listId,
      Value<DateTime> triggerAt,
      Value<String?> repeat,
      Value<int> notificationId,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$GroceryListRemindersTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $GroceryListRemindersTable,
          GroceryListReminder
        > {
  $$GroceryListRemindersTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $GroceryListsTable _listIdTable(_$AppDatabase db) => db.groceryLists
      .createAlias('grocery_list_reminders__list_id__grocery_lists__id');

  $$GroceryListsTableProcessedTableManager get listId {
    final $_column = $_itemColumn<String>('list_id')!;

    final manager = $$GroceryListsTableTableManager(
      $_db,
      $_db.groceryLists,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_listIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GroceryListRemindersTableFilterComposer
    extends Composer<_$AppDatabase, $GroceryListRemindersTable> {
  $$GroceryListRemindersTableFilterComposer({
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

  ColumnFilters<DateTime> get triggerAt => $composableBuilder(
    column: $table.triggerAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get repeat => $composableBuilder(
    column: $table.repeat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get notificationId => $composableBuilder(
    column: $table.notificationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$GroceryListsTableFilterComposer get listId {
    final $$GroceryListsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.groceryLists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListsTableFilterComposer(
            $db: $db,
            $table: $db.groceryLists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroceryListRemindersTableOrderingComposer
    extends Composer<_$AppDatabase, $GroceryListRemindersTable> {
  $$GroceryListRemindersTableOrderingComposer({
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

  ColumnOrderings<DateTime> get triggerAt => $composableBuilder(
    column: $table.triggerAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get repeat => $composableBuilder(
    column: $table.repeat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get notificationId => $composableBuilder(
    column: $table.notificationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$GroceryListsTableOrderingComposer get listId {
    final $$GroceryListsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.groceryLists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListsTableOrderingComposer(
            $db: $db,
            $table: $db.groceryLists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroceryListRemindersTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroceryListRemindersTable> {
  $$GroceryListRemindersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get triggerAt =>
      $composableBuilder(column: $table.triggerAt, builder: (column) => column);

  GeneratedColumn<String> get repeat =>
      $composableBuilder(column: $table.repeat, builder: (column) => column);

  GeneratedColumn<int> get notificationId => $composableBuilder(
    column: $table.notificationId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$GroceryListsTableAnnotationComposer get listId {
    final $$GroceryListsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.groceryLists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroceryListsTableAnnotationComposer(
            $db: $db,
            $table: $db.groceryLists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroceryListRemindersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GroceryListRemindersTable,
          GroceryListReminder,
          $$GroceryListRemindersTableFilterComposer,
          $$GroceryListRemindersTableOrderingComposer,
          $$GroceryListRemindersTableAnnotationComposer,
          $$GroceryListRemindersTableCreateCompanionBuilder,
          $$GroceryListRemindersTableUpdateCompanionBuilder,
          (GroceryListReminder, $$GroceryListRemindersTableReferences),
          GroceryListReminder,
          PrefetchHooks Function({bool listId})
        > {
  $$GroceryListRemindersTableTableManager(
    _$AppDatabase db,
    $GroceryListRemindersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroceryListRemindersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroceryListRemindersTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$GroceryListRemindersTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> listId = const Value.absent(),
                Value<DateTime> triggerAt = const Value.absent(),
                Value<String?> repeat = const Value.absent(),
                Value<int> notificationId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryListRemindersCompanion(
                id: id,
                listId: listId,
                triggerAt: triggerAt,
                repeat: repeat,
                notificationId: notificationId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String listId,
                required DateTime triggerAt,
                Value<String?> repeat = const Value.absent(),
                required int notificationId,
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroceryListRemindersCompanion.insert(
                id: id,
                listId: listId,
                triggerAt: triggerAt,
                repeat: repeat,
                notificationId: notificationId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$GroceryListRemindersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({listId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (listId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.listId,
                                referencedTable:
                                    $$GroceryListRemindersTableReferences
                                        ._listIdTable(db),
                                referencedColumn:
                                    $$GroceryListRemindersTableReferences
                                        ._listIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GroceryListRemindersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GroceryListRemindersTable,
      GroceryListReminder,
      $$GroceryListRemindersTableFilterComposer,
      $$GroceryListRemindersTableOrderingComposer,
      $$GroceryListRemindersTableAnnotationComposer,
      $$GroceryListRemindersTableCreateCompanionBuilder,
      $$GroceryListRemindersTableUpdateCompanionBuilder,
      (GroceryListReminder, $$GroceryListRemindersTableReferences),
      GroceryListReminder,
      PrefetchHooks Function({bool listId})
    >;
typedef $$WifiScansTableCreateCompanionBuilder =
    WifiScansCompanion Function({
      Value<String> id,
      Value<String?> ssid,
      Value<String?> bssid,
      Value<String?> securityType,
      Value<String?> vendor,
      Value<String?> gatewayIp,
      required String verdict,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$WifiScansTableUpdateCompanionBuilder =
    WifiScansCompanion Function({
      Value<String> id,
      Value<String?> ssid,
      Value<String?> bssid,
      Value<String?> securityType,
      Value<String?> vendor,
      Value<String?> gatewayIp,
      Value<String> verdict,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$WifiScansTableReferences
    extends BaseReferences<_$AppDatabase, $WifiScansTable, WifiScan> {
  $$WifiScansTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$WifiFindingsTable, List<WifiFinding>>
  _wifiFindingsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.wifiFindings,
    aliasName: 'wifi_scans__id__wifi_findings__scan_id',
  );

  $$WifiFindingsTableProcessedTableManager get wifiFindingsRefs {
    final manager = $$WifiFindingsTableTableManager(
      $_db,
      $_db.wifiFindings,
    ).filter((f) => f.scanId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_wifiFindingsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$WifiScansTableFilterComposer
    extends Composer<_$AppDatabase, $WifiScansTable> {
  $$WifiScansTableFilterComposer({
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

  ColumnFilters<String> get ssid => $composableBuilder(
    column: $table.ssid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bssid => $composableBuilder(
    column: $table.bssid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get securityType => $composableBuilder(
    column: $table.securityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vendor => $composableBuilder(
    column: $table.vendor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gatewayIp => $composableBuilder(
    column: $table.gatewayIp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verdict => $composableBuilder(
    column: $table.verdict,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> wifiFindingsRefs(
    Expression<bool> Function($$WifiFindingsTableFilterComposer f) f,
  ) {
    final $$WifiFindingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.wifiFindings,
      getReferencedColumn: (t) => t.scanId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WifiFindingsTableFilterComposer(
            $db: $db,
            $table: $db.wifiFindings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$WifiScansTableOrderingComposer
    extends Composer<_$AppDatabase, $WifiScansTable> {
  $$WifiScansTableOrderingComposer({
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

  ColumnOrderings<String> get ssid => $composableBuilder(
    column: $table.ssid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bssid => $composableBuilder(
    column: $table.bssid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get securityType => $composableBuilder(
    column: $table.securityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vendor => $composableBuilder(
    column: $table.vendor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gatewayIp => $composableBuilder(
    column: $table.gatewayIp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verdict => $composableBuilder(
    column: $table.verdict,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WifiScansTableAnnotationComposer
    extends Composer<_$AppDatabase, $WifiScansTable> {
  $$WifiScansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ssid =>
      $composableBuilder(column: $table.ssid, builder: (column) => column);

  GeneratedColumn<String> get bssid =>
      $composableBuilder(column: $table.bssid, builder: (column) => column);

  GeneratedColumn<String> get securityType => $composableBuilder(
    column: $table.securityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get vendor =>
      $composableBuilder(column: $table.vendor, builder: (column) => column);

  GeneratedColumn<String> get gatewayIp =>
      $composableBuilder(column: $table.gatewayIp, builder: (column) => column);

  GeneratedColumn<String> get verdict =>
      $composableBuilder(column: $table.verdict, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> wifiFindingsRefs<T extends Object>(
    Expression<T> Function($$WifiFindingsTableAnnotationComposer a) f,
  ) {
    final $$WifiFindingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.wifiFindings,
      getReferencedColumn: (t) => t.scanId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WifiFindingsTableAnnotationComposer(
            $db: $db,
            $table: $db.wifiFindings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$WifiScansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WifiScansTable,
          WifiScan,
          $$WifiScansTableFilterComposer,
          $$WifiScansTableOrderingComposer,
          $$WifiScansTableAnnotationComposer,
          $$WifiScansTableCreateCompanionBuilder,
          $$WifiScansTableUpdateCompanionBuilder,
          (WifiScan, $$WifiScansTableReferences),
          WifiScan,
          PrefetchHooks Function({bool wifiFindingsRefs})
        > {
  $$WifiScansTableTableManager(_$AppDatabase db, $WifiScansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WifiScansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WifiScansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WifiScansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> ssid = const Value.absent(),
                Value<String?> bssid = const Value.absent(),
                Value<String?> securityType = const Value.absent(),
                Value<String?> vendor = const Value.absent(),
                Value<String?> gatewayIp = const Value.absent(),
                Value<String> verdict = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WifiScansCompanion(
                id: id,
                ssid: ssid,
                bssid: bssid,
                securityType: securityType,
                vendor: vendor,
                gatewayIp: gatewayIp,
                verdict: verdict,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> ssid = const Value.absent(),
                Value<String?> bssid = const Value.absent(),
                Value<String?> securityType = const Value.absent(),
                Value<String?> vendor = const Value.absent(),
                Value<String?> gatewayIp = const Value.absent(),
                required String verdict,
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WifiScansCompanion.insert(
                id: id,
                ssid: ssid,
                bssid: bssid,
                securityType: securityType,
                vendor: vendor,
                gatewayIp: gatewayIp,
                verdict: verdict,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$WifiScansTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({wifiFindingsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (wifiFindingsRefs) db.wifiFindings],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (wifiFindingsRefs)
                    await $_getPrefetchedData<
                      WifiScan,
                      $WifiScansTable,
                      WifiFinding
                    >(
                      currentTable: table,
                      referencedTable: $$WifiScansTableReferences
                          ._wifiFindingsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$WifiScansTableReferences(
                            db,
                            table,
                            p0,
                          ).wifiFindingsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.scanId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$WifiScansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WifiScansTable,
      WifiScan,
      $$WifiScansTableFilterComposer,
      $$WifiScansTableOrderingComposer,
      $$WifiScansTableAnnotationComposer,
      $$WifiScansTableCreateCompanionBuilder,
      $$WifiScansTableUpdateCompanionBuilder,
      (WifiScan, $$WifiScansTableReferences),
      WifiScan,
      PrefetchHooks Function({bool wifiFindingsRefs})
    >;
typedef $$WifiFindingsTableCreateCompanionBuilder =
    WifiFindingsCompanion Function({
      Value<String> id,
      required String scanId,
      required String probe,
      required String severity,
      required String status,
      required String title,
      Value<String?> detail,
      Value<String?> advice,
      Value<String> matchedIds,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$WifiFindingsTableUpdateCompanionBuilder =
    WifiFindingsCompanion Function({
      Value<String> id,
      Value<String> scanId,
      Value<String> probe,
      Value<String> severity,
      Value<String> status,
      Value<String> title,
      Value<String?> detail,
      Value<String?> advice,
      Value<String> matchedIds,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$WifiFindingsTableReferences
    extends BaseReferences<_$AppDatabase, $WifiFindingsTable, WifiFinding> {
  $$WifiFindingsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WifiScansTable _scanIdTable(_$AppDatabase db) =>
      db.wifiScans.createAlias('wifi_findings__scan_id__wifi_scans__id');

  $$WifiScansTableProcessedTableManager get scanId {
    final $_column = $_itemColumn<String>('scan_id')!;

    final manager = $$WifiScansTableTableManager(
      $_db,
      $_db.wifiScans,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_scanIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$WifiFindingsTableFilterComposer
    extends Composer<_$AppDatabase, $WifiFindingsTable> {
  $$WifiFindingsTableFilterComposer({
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

  ColumnFilters<String> get probe => $composableBuilder(
    column: $table.probe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get advice => $composableBuilder(
    column: $table.advice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get matchedIds => $composableBuilder(
    column: $table.matchedIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WifiScansTableFilterComposer get scanId {
    final $$WifiScansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scanId,
      referencedTable: $db.wifiScans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WifiScansTableFilterComposer(
            $db: $db,
            $table: $db.wifiScans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WifiFindingsTableOrderingComposer
    extends Composer<_$AppDatabase, $WifiFindingsTable> {
  $$WifiFindingsTableOrderingComposer({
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

  ColumnOrderings<String> get probe => $composableBuilder(
    column: $table.probe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get advice => $composableBuilder(
    column: $table.advice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get matchedIds => $composableBuilder(
    column: $table.matchedIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WifiScansTableOrderingComposer get scanId {
    final $$WifiScansTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scanId,
      referencedTable: $db.wifiScans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WifiScansTableOrderingComposer(
            $db: $db,
            $table: $db.wifiScans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WifiFindingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WifiFindingsTable> {
  $$WifiFindingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get probe =>
      $composableBuilder(column: $table.probe, builder: (column) => column);

  GeneratedColumn<String> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => column);

  GeneratedColumn<String> get advice =>
      $composableBuilder(column: $table.advice, builder: (column) => column);

  GeneratedColumn<String> get matchedIds => $composableBuilder(
    column: $table.matchedIds,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$WifiScansTableAnnotationComposer get scanId {
    final $$WifiScansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scanId,
      referencedTable: $db.wifiScans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WifiScansTableAnnotationComposer(
            $db: $db,
            $table: $db.wifiScans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WifiFindingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WifiFindingsTable,
          WifiFinding,
          $$WifiFindingsTableFilterComposer,
          $$WifiFindingsTableOrderingComposer,
          $$WifiFindingsTableAnnotationComposer,
          $$WifiFindingsTableCreateCompanionBuilder,
          $$WifiFindingsTableUpdateCompanionBuilder,
          (WifiFinding, $$WifiFindingsTableReferences),
          WifiFinding,
          PrefetchHooks Function({bool scanId})
        > {
  $$WifiFindingsTableTableManager(_$AppDatabase db, $WifiFindingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WifiFindingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WifiFindingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WifiFindingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> scanId = const Value.absent(),
                Value<String> probe = const Value.absent(),
                Value<String> severity = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> detail = const Value.absent(),
                Value<String?> advice = const Value.absent(),
                Value<String> matchedIds = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WifiFindingsCompanion(
                id: id,
                scanId: scanId,
                probe: probe,
                severity: severity,
                status: status,
                title: title,
                detail: detail,
                advice: advice,
                matchedIds: matchedIds,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String scanId,
                required String probe,
                required String severity,
                required String status,
                required String title,
                Value<String?> detail = const Value.absent(),
                Value<String?> advice = const Value.absent(),
                Value<String> matchedIds = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WifiFindingsCompanion.insert(
                id: id,
                scanId: scanId,
                probe: probe,
                severity: severity,
                status: status,
                title: title,
                detail: detail,
                advice: advice,
                matchedIds: matchedIds,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$WifiFindingsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({scanId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (scanId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.scanId,
                                referencedTable: $$WifiFindingsTableReferences
                                    ._scanIdTable(db),
                                referencedColumn: $$WifiFindingsTableReferences
                                    ._scanIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$WifiFindingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WifiFindingsTable,
      WifiFinding,
      $$WifiFindingsTableFilterComposer,
      $$WifiFindingsTableOrderingComposer,
      $$WifiFindingsTableAnnotationComposer,
      $$WifiFindingsTableCreateCompanionBuilder,
      $$WifiFindingsTableUpdateCompanionBuilder,
      (WifiFinding, $$WifiFindingsTableReferences),
      WifiFinding,
      PrefetchHooks Function({bool scanId})
    >;
typedef $$ProfilesTableCreateCompanionBuilder =
    ProfilesCompanion Function({
      required String id,
      Value<String?> displayName,
      Value<String> settings,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$ProfilesTableUpdateCompanionBuilder =
    ProfilesCompanion Function({
      Value<String> id,
      Value<String?> displayName,
      Value<String> settings,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$ProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableFilterComposer({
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

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get settings => $composableBuilder(
    column: $table.settings,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableOrderingComposer({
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

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get settings => $composableBuilder(
    column: $table.settings,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get settings =>
      $composableBuilder(column: $table.settings, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProfilesTable,
          Profile,
          $$ProfilesTableFilterComposer,
          $$ProfilesTableOrderingComposer,
          $$ProfilesTableAnnotationComposer,
          $$ProfilesTableCreateCompanionBuilder,
          $$ProfilesTableUpdateCompanionBuilder,
          (Profile, BaseReferences<_$AppDatabase, $ProfilesTable, Profile>),
          Profile,
          PrefetchHooks Function()
        > {
  $$ProfilesTableTableManager(_$AppDatabase db, $ProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<String> settings = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion(
                id: id,
                displayName: displayName,
                settings: settings,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> displayName = const Value.absent(),
                Value<String> settings = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion.insert(
                id: id,
                displayName: displayName,
                settings: settings,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProfilesTable,
      Profile,
      $$ProfilesTableFilterComposer,
      $$ProfilesTableOrderingComposer,
      $$ProfilesTableAnnotationComposer,
      $$ProfilesTableCreateCompanionBuilder,
      $$ProfilesTableUpdateCompanionBuilder,
      (Profile, BaseReferences<_$AppDatabase, $ProfilesTable, Profile>),
      Profile,
      PrefetchHooks Function()
    >;
typedef $$SubappSettingsTableCreateCompanionBuilder =
    SubappSettingsCompanion Function({
      required String subappId,
      Value<bool> enabled,
      Value<int> sortOrder,
      Value<String> settings,
      Value<int> rowid,
    });
typedef $$SubappSettingsTableUpdateCompanionBuilder =
    SubappSettingsCompanion Function({
      Value<String> subappId,
      Value<bool> enabled,
      Value<int> sortOrder,
      Value<String> settings,
      Value<int> rowid,
    });

class $$SubappSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SubappSettingsTable> {
  $$SubappSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get subappId => $composableBuilder(
    column: $table.subappId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get settings => $composableBuilder(
    column: $table.settings,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SubappSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SubappSettingsTable> {
  $$SubappSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get subappId => $composableBuilder(
    column: $table.subappId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get settings => $composableBuilder(
    column: $table.settings,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SubappSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SubappSettingsTable> {
  $$SubappSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get subappId =>
      $composableBuilder(column: $table.subappId, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get settings =>
      $composableBuilder(column: $table.settings, builder: (column) => column);
}

class $$SubappSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SubappSettingsTable,
          SubappSetting,
          $$SubappSettingsTableFilterComposer,
          $$SubappSettingsTableOrderingComposer,
          $$SubappSettingsTableAnnotationComposer,
          $$SubappSettingsTableCreateCompanionBuilder,
          $$SubappSettingsTableUpdateCompanionBuilder,
          (
            SubappSetting,
            BaseReferences<_$AppDatabase, $SubappSettingsTable, SubappSetting>,
          ),
          SubappSetting,
          PrefetchHooks Function()
        > {
  $$SubappSettingsTableTableManager(
    _$AppDatabase db,
    $SubappSettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SubappSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SubappSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SubappSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> subappId = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> settings = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SubappSettingsCompanion(
                subappId: subappId,
                enabled: enabled,
                sortOrder: sortOrder,
                settings: settings,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String subappId,
                Value<bool> enabled = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> settings = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SubappSettingsCompanion.insert(
                subappId: subappId,
                enabled: enabled,
                sortOrder: sortOrder,
                settings: settings,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SubappSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SubappSettingsTable,
      SubappSetting,
      $$SubappSettingsTableFilterComposer,
      $$SubappSettingsTableOrderingComposer,
      $$SubappSettingsTableAnnotationComposer,
      $$SubappSettingsTableCreateCompanionBuilder,
      $$SubappSettingsTableUpdateCompanionBuilder,
      (
        SubappSetting,
        BaseReferences<_$AppDatabase, $SubappSettingsTable, SubappSetting>,
      ),
      SubappSetting,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$GroceryCategoriesTableTableManager get groceryCategories =>
      $$GroceryCategoriesTableTableManager(_db, _db.groceryCategories);
  $$GroceryProductsTableTableManager get groceryProducts =>
      $$GroceryProductsTableTableManager(_db, _db.groceryProducts);
  $$GroceryListsTableTableManager get groceryLists =>
      $$GroceryListsTableTableManager(_db, _db.groceryLists);
  $$GroceryListItemsTableTableManager get groceryListItems =>
      $$GroceryListItemsTableTableManager(_db, _db.groceryListItems);
  $$GroceryPriceEntriesTableTableManager get groceryPriceEntries =>
      $$GroceryPriceEntriesTableTableManager(_db, _db.groceryPriceEntries);
  $$GroceryListRemindersTableTableManager get groceryListReminders =>
      $$GroceryListRemindersTableTableManager(_db, _db.groceryListReminders);
  $$WifiScansTableTableManager get wifiScans =>
      $$WifiScansTableTableManager(_db, _db.wifiScans);
  $$WifiFindingsTableTableManager get wifiFindings =>
      $$WifiFindingsTableTableManager(_db, _db.wifiFindings);
  $$ProfilesTableTableManager get profiles =>
      $$ProfilesTableTableManager(_db, _db.profiles);
  $$SubappSettingsTableTableManager get subappSettings =>
      $$SubappSettingsTableTableManager(_db, _db.subappSettings);
}
