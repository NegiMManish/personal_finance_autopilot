/// Domain entity: FinancialAccount.
library financial_account_entity;

import 'package:equatable/equatable.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';

class FinancialAccount extends Equatable {
  const FinancialAccount({
    required this.id,
    required this.name,
    required this.accountType,
    required this.currency,
    this.institutionName,
    this.lastFourDigits,
    this.currentBalance,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final AccountType accountType;
  final String currency;
  final String? institutionName;

  /// Last 4 digits of card/account — safe to display.
  final String? lastFourDigits;

  /// Balance — may be null if unknown (cash accounts).
  final Money? currentBalance;
  final bool isActive;

  final DateTime createdAt;
  final DateTime updatedAt;

  FinancialAccount copyWith({
    String? id,
    String? name,
    AccountType? accountType,
    String? currency,
    String? institutionName,
    String? lastFourDigits,
    Money? currentBalance,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FinancialAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      accountType: accountType ?? this.accountType,
      currency: currency ?? this.currency,
      institutionName: institutionName ?? this.institutionName,
      lastFourDigits: lastFourDigits ?? this.lastFourDigits,
      currentBalance: currentBalance ?? this.currentBalance,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id, name, accountType, currency, institutionName,
        lastFourDigits, isActive, createdAt, updatedAt,
      ];
}
