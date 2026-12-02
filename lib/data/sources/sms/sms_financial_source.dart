/// SmsFinancialSource — Android SMS platform adapter with live scanning and parsing.
library sms_financial_source;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:personal_finance_autopilot/application/transaction/financial_text_parser.dart';
import 'package:personal_finance_autopilot/core/errors/failures.dart';
import 'package:personal_finance_autopilot/core/logging/pfa_logger.dart';
import 'package:personal_finance_autopilot/core/result/result.dart';
import 'package:personal_finance_autopilot/domain/entities/enums.dart';
import 'package:personal_finance_autopilot/domain/entities/raw_financial_event.dart';
import 'package:personal_finance_autopilot/domain/repositories/repositories.dart';
import 'package:personal_finance_autopilot/domain/services/domain_services.dart';
import 'package:personal_finance_autopilot/domain/value_objects/value_objects.dart';
import 'package:uuid/uuid.dart';

class SmsFinancialSource implements FinancialSource {
  SmsFinancialSource([this._rawEventRepository]);

  final RawFinancialEventRepository? _rawEventRepository;
  final _log = PfaLogger.forComponent('SmsFinancialSource');
  final _parser = const FinancialTextParser();
  final _smsQuery = SmsQuery();

  @override
  SourceType get type => SourceType.sms;

  @override
  Future<bool> isAvailable() async {
    return Platform.isAndroid;
  }

  /// Checks the current SMS permission status.
  Future<PermissionStatus> checkPermissionStatus() async {
    return await Permission.sms.status;
  }

  /// Requests the READ_SMS permission from the OS.
  Future<PermissionStatus> requestPermission() async {
    _log.info('Requesting SMS permission from OS');
    final status = await Permission.sms.request();
    _log.info('SMS permission result: $status');
    return status;
  }

  /// Opens the device app settings if permission is permanently denied.
  Future<bool> openSettings() async {
    return await openAppSettings();
  }

  /// Queries SMS inbox on Android and extracts financial data.
  /// Defaults to scanning up to 500 messages sorted chronologically so multi-message
  /// conversation threads from banks are thoroughly parsed.
  Future<Result<List<ExtractedFinancialData>>> scanInbox({int count = 500}) async {
    if (!Platform.isAndroid) {
      _log.warning('SMS scanning is only supported on Android');
      return success(const []);
    }

    final status = await Permission.sms.status;
    if (!status.isGranted) {
      return failure(const PermissionDeniedFailure(
        message: 'SMS permission not granted. Please allow SMS permission in app settings.',
        code: 'SMS_PERMISSION_DENIED',
      ));
    }

    try {
      _log.info('Querying Android SMS inbox (limit: $count)');
      final messages = await _smsQuery.querySms(
        kinds: [SmsQueryKind.inbox],
        count: count,
        sort: true,
      );

      final List<ExtractedFinancialData> extractedList = [];

      for (final msg in messages) {
        final body = msg.body;
        if (body == null || body.trim().isEmpty) continue;

        // Use native Android SMS _id if available so every message in a conversation
        // thread has a unique, deterministic ID that persists across scans.
        final eventId = msg.id != null ? 'sms_${msg.id}' : null;

        final extracted = _parser.parse(
          body,
          sender: msg.address,
          timestamp: msg.date,
          eventId: eventId,
        );

        if (extracted != null) {
          extractedList.add(extracted);
        }
      }

      _log.info('Scanned ${messages.length} SMS messages, extracted ${extractedList.length} financial transactions');
      return success(extractedList);
    } catch (e, st) {
      _log.error('Error querying SMS inbox', error: e, stackTrace: st);
      return failure(SourceAccessFailure(
        message: 'Failed to read SMS inbox: $e',
        stackTrace: st,
      ));
    }
  }

  /// Collects raw events for the domain ingestion pipeline.
  @override
  Future<Result<List<RawFinancialEvent>>> collect() async {
    if (!Platform.isAndroid) {
      return success(const []);
    }

    final status = await Permission.sms.status;
    if (!status.isGranted) {
      return failure(const PermissionDeniedFailure(
        message: 'SMS permission is required to ingest SMS messages.',
        code: 'SMS_PERMISSION_DENIED',
      ));
    }

    try {
      final messages = await _smsQuery.querySms(
        kinds: [SmsQueryKind.inbox],
        count: 50,
      );

      final List<RawFinancialEvent> events = [];

      for (final msg in messages) {
        final body = msg.body ?? '';
        if (body.isEmpty) continue;

        final hash = sha256.convert(utf8.encode(body)).toString();

        if (_rawEventRepository != null) {
          final exists = await _rawEventRepository.existsByContentHash(hash);
          if (exists.isSuccess && exists.value) continue;
        }

        final event = RawFinancialEvent(
          id: const Uuid().v4(),
          sourceType: SourceType.sms,
          sourceReference: msg.address,
          receivedAt: msg.date ?? DateTime.now(),
          contentHash: ContentHash(hash),
          processingStatus: ProcessingStatus.received,
          createdAt: DateTime.now(),
        );

        if (_rawEventRepository != null) {
          await _rawEventRepository.create(event);
        }

        events.add(event);
      }

      return success(events);
    } catch (e, st) {
      return failure(SourceAccessFailure(message: e.toString(), stackTrace: st));
    }
  }

  /// Parses a single raw SMS text on the fly.
  ExtractedFinancialData? parseText(String text, {String? sender, DateTime? date}) {
    return _parser.parse(text, sender: sender, timestamp: date);
  }

  /// Returns rich sample banking SMS messages for instant simulation & testing.
  List<ExtractedFinancialData> getSampleMessages() {
    return _getSampleParsedEvents();
  }

  List<ExtractedFinancialData> _getSampleParsedEvents() {
    final now = DateTime.now();
    final fmt = DateFormat('dd-MMM-yy');
    final d0 = now.subtract(const Duration(hours: 2));
    final d1 = now.subtract(const Duration(hours: 5));
    final d2 = now.subtract(const Duration(days: 1, hours: 3));
    final d3 = now.subtract(const Duration(days: 4));
    final d4 = now.subtract(const Duration(days: 2));
    final d5 = now.subtract(const Duration(days: 3));
    final d6 = now.subtract(const Duration(days: 1, hours: 8));

    final samples = [
      (
        'Rs. 1,450.00 debited from A/C XX1234 on ${fmt.format(d0)} to SWIGGY. Ref: 4280123. Avl Bal: Rs 42,300',
        'HDFCBK',
        d0,
      ),
      (
        'INR 2,299.00 spent on your ICICI Bank Card ending 8910 at AMAZON INDIA on ${fmt.format(d1)}. Ref: IC89120',
        'ICICIB',
        d1,
      ),
      (
        'Paid Rs. 180 to ZOMATO via Paytm UPI on ${fmt.format(d2)}. UPI Ref: 429182390. Txn successful.',
        'PAYTMB',
        d2,
      ),
      (
        'Dear Customer, A/C ending 5678 is credited with Rs 75,000.00 on ${fmt.format(d3)} by SALARY ACME TECH. Avl Bal: Rs 95,200',
        'SBIPSG',
        d3,
      ),
      (
        'Sent Rs. 420.00 to Ramesh via PhonePe UPI on ${fmt.format(d4)}. Ref: 981240192.',
        'PHONEPE',
        d4,
      ),
      (
        'Rs. 499.00 debited from Kotak Bank A/C XX9012 towards NETFLIX on ${fmt.format(d5)}. Available balance: Rs 15,200.',
        'KOTAKB',
        d5,
      ),
      (
        'Alert: Rs 680.00 spent on Axis Bank Card XX3412 at UBER RIDES on ${fmt.format(d6)}. Ref: AX481920',
        'AXISBK',
        d6,
      ),
    ];

    return samples.map((s) {
      return _parser.parse(s.$1, sender: s.$2, timestamp: s.$3)!;
    }).toList();
  }
}
