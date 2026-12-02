library local_merchant_repository;

import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:personal_finance_autopilot/core/errors/failures.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/data/local/daos/merchant_dao.dart';
import 'package:personal_finance_autopilot/data/local/database/pfa_database.dart';
import 'package:personal_finance_autopilot/domain/entities/merchant.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';

class LocalMerchantRepository implements MerchantRepository {
  const LocalMerchantRepository(this._dao);

  final MerchantDao _dao;

  @override
  Future<Result<Merchant>> getById(String id) async {
    try {
      final row = await _dao.findById(id);
      if (row == null) {
        return failure(NotFoundFailure(message: 'Merchant not found: $id'));
      }
      return success(_toDomain(row));
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<Merchant?>> findByAlias(String alias) async {
    try {
      final clean = alias.trim().toLowerCase();
      if (clean.isEmpty) return success(null);

      // 1. Try match by normalized name (lowercase)
      final byNormalized = await _dao.findByNormalizedName(clean);
      if (byNormalized != null) {
        return success(_toDomain(byNormalized));
      }

      // If casing was different, try exact trim
      if (clean != alias.trim()) {
        final byExact = await _dao.findByNormalizedName(alias.trim());
        if (byExact != null) {
          return success(_toDomain(byExact));
        }
      }

      // 2. Try match inside aliasesJson with SQL substring filter
      final candidates = await _dao.findByAliasSubstring(clean);
      for (final row in candidates) {
        final aliases = _parseAliases(row.aliasesJson);
        if (aliases.any((a) => a.trim().toLowerCase() == clean)) {
          return success(_toDomain(row));
        }
      }

      // 3. Fallback: Search all merchants in case alias format was slightly different
      final all = await _dao.getAll();
      for (final row in all) {
        if (row.name.trim().toLowerCase() == clean ||
            row.normalizedName.trim().toLowerCase() == clean) {
          return success(_toDomain(row));
        }
        final aliases = _parseAliases(row.aliasesJson);
        if (aliases.any((a) => a.trim().toLowerCase() == clean)) {
          return success(_toDomain(row));
        }
      }

      return success(null);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<List<Merchant>>> search(String query) async {
    try {
      final rows = await _dao.search(query.trim());
      return success(rows.map(_toDomain).toList());
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<Merchant>> create(Merchant merchant) async {
    try {
      await _dao.insertMerchant(_toCompanion(merchant));
      return success(merchant);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<Merchant>> update(Merchant merchant) async {
    try {
      await _dao.updateMerchant(_toCompanion(merchant));
      return success(merchant);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Result<void>> addAlias(String merchantId, String alias) async {
    try {
      final row = await _dao.findById(merchantId);
      if (row == null) {
        return failure(NotFoundFailure(message: 'Merchant not found: $merchantId'));
      }
      final clean = alias.trim();
      final aliases = _parseAliases(row.aliasesJson);
      if (!aliases.any((a) => a.toLowerCase() == clean.toLowerCase())) {
        final updated = [...aliases, clean];
        await _dao.updateMerchant(MerchantsTableCompanion(
          id: drift.Value(row.id),
          name: drift.Value(row.name),
          normalizedName: drift.Value(row.normalizedName),
          categoryId: drift.Value(row.categoryId),
          logoUrl: drift.Value(row.logoUrl),
          website: drift.Value(row.website),
          aliasesJson: drift.Value(jsonEncode(updated)),
          isVerified: drift.Value(row.isVerified),
        ));
      }
      return success(null);
    } catch (e, st) {
      return failure(DatabaseFailure(message: e.toString(), stackTrace: st));
    }
  }

  Merchant _toDomain(MerchantRow row) {
    return Merchant(
      id: row.id,
      name: row.name,
      normalizedName: row.normalizedName,
      categoryId: row.categoryId,
      logoUrl: row.logoUrl,
      website: row.website,
      aliases: _parseAliases(row.aliasesJson),
      isVerified: row.isVerified,
    );
  }

  MerchantsTableCompanion _toCompanion(Merchant m) {
    return MerchantsTableCompanion(
      id: drift.Value(m.id),
      name: drift.Value(m.name),
      normalizedName: drift.Value(m.normalizedName),
      categoryId: drift.Value(m.categoryId),
      logoUrl: drift.Value(m.logoUrl),
      website: drift.Value(m.website),
      aliasesJson: drift.Value(jsonEncode(m.aliases)),
      isVerified: drift.Value(m.isVerified),
    );
  }

  List<String> _parseAliases(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return const [];
  }
}
