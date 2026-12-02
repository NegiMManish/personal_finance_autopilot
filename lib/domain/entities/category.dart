/// Domain entity: Category.
library category_entity;

import 'package:equatable/equatable.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';

class Category extends Equatable {
  const Category({
    required this.id,
    required this.name,
    required this.categoryType,
    this.parentId,
    this.iconCode,
    this.colorHex,
    this.isSystem = false,
    this.isActive = true,
  });

  final String id;
  final String name;
  final CategoryType categoryType;

  /// If set, this is a sub-category.
  final String? parentId;

  /// Material icon codepoint as hex string.
  final String? iconCode;
  final String? colorHex;

  /// System categories cannot be deleted.
  final bool isSystem;
  final bool isActive;

  bool get isSubcategory => parentId != null;

  Category copyWith({
    String? id,
    String? name,
    CategoryType? categoryType,
    String? parentId,
    String? iconCode,
    String? colorHex,
    bool? isSystem,
    bool? isActive,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryType: categoryType ?? this.categoryType,
      parentId: parentId ?? this.parentId,
      iconCode: iconCode ?? this.iconCode,
      colorHex: colorHex ?? this.colorHex,
      isSystem: isSystem ?? this.isSystem,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, name, categoryType, parentId, isSystem, isActive];
}
