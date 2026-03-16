import 'package:hive/hive.dart';

class Appliance extends HiveObject {
  String id;
  String name;
  String type;
  String brand;
  String model;
  DateTime? purchaseDate;
  DateTime? warrantyEndDate;
  String? warrantyCardImagePath;
  DateTime createdAt;
  DateTime updatedAt;

  Appliance({
    required this.id,
    required this.name,
    required this.type,
    this.brand = '',
    this.model = '',
    this.purchaseDate,
    this.warrantyEndDate,
    this.warrantyCardImagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  Appliance copyWith({
    String? id,
    String? name,
    String? type,
    String? brand,
    String? model,
    DateTime? purchaseDate,
    DateTime? warrantyEndDate,
    String? warrantyCardImagePath,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Appliance(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      warrantyEndDate: warrantyEndDate ?? this.warrantyEndDate,
      warrantyCardImagePath: warrantyCardImagePath ?? this.warrantyCardImagePath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get isWarrantyValid {
    if (warrantyEndDate == null) return false;
    return warrantyEndDate!.isAfter(DateTime.now());
  }

  int? get daysUntilWarrantyExpires {
    if (warrantyEndDate == null) return null;
    return warrantyEndDate!.difference(DateTime.now()).inDays;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'brand': brand,
      'model': model,
      'purchaseDate': purchaseDate?.toIso8601String(),
      'warrantyEndDate': warrantyEndDate?.toIso8601String(),
      'warrantyCardImagePath': warrantyCardImagePath,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Appliance.fromMap(Map<dynamic, dynamic> map) {
    return Appliance(
      id: map['id'] as String,
      name: map['name'] as String,
      type: map['type'] as String,
      brand: map['brand'] as String? ?? '',
      model: map['model'] as String? ?? '',
      purchaseDate: map['purchaseDate'] != null 
          ? DateTime.tryParse(map['purchaseDate'] as String) 
          : null,
      warrantyEndDate: map['warrantyEndDate'] != null 
          ? DateTime.tryParse(map['warrantyEndDate'] as String) 
          : null,
      warrantyCardImagePath: map['warrantyCardImagePath'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }
}

class ApplianceAdapter extends TypeAdapter<Appliance> {
  @override
  final int typeId = 0;

  @override
  Appliance read(BinaryReader reader) {
    final map = reader.readMap();
    return Appliance.fromMap(map);
  }

  @override
  void write(BinaryWriter writer, Appliance obj) {
    writer.writeMap(obj.toMap());
  }
}
