/// Domain entity: Merchant.
library merchant_entity;

import 'package:equatable/equatable.dart';

class Merchant extends Equatable {
  const Merchant({
    required this.id,
    required this.name,
    required this.normalizedName,
    this.categoryId,
    this.logoUrl,
    this.website,
    this.aliases = const [],
    this.isVerified = false,
  });

  final String id;
  final String name;

  /// Normalized, canonical merchant name used for matching and display.
  /// e.g. "Amazon" for "AMZN PAY", "amazon.in", "AMAZON SELLER"
  final String normalizedName;

  /// Default category for this merchant.
  final String? categoryId;
  final String? logoUrl;
  final String? website;

  /// Alternative names/patterns that should map to this merchant.
  final List<String> aliases;

  /// Merchants verified by PFA (e.g. from a curated database).
  final bool isVerified;

  Merchant copyWith({
    String? id,
    String? name,
    String? normalizedName,
    String? categoryId,
    String? logoUrl,
    String? website,
    List<String>? aliases,
    bool? isVerified,
  }) {
    return Merchant(
      id: id ?? this.id,
      name: name ?? this.name,
      normalizedName: normalizedName ?? this.normalizedName,
      categoryId: categoryId ?? this.categoryId,
      logoUrl: logoUrl ?? this.logoUrl,
      website: website ?? this.website,
      aliases: aliases ?? this.aliases,
      isVerified: isVerified ?? this.isVerified,
    );
  }

  @override
  List<Object?> get props => [id, normalizedName, isVerified];
}
