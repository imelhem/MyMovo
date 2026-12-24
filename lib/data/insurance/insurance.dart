// Port of legacy-rn/src/db/insurance.ts: insurance policies, a vehicle
// entity of their own (not expenses, not reminders). A stored `active`
// policy whose end date has passed reads as expired, so no job is needed.
import 'package:drift/drift.dart' show QueryRow, Variable;

import '../../core/dates.dart';
import '../db/database.dart' show AppDatabase;
import '../sql.dart';

/// Legacy `PolicyStatus`, in lifecycle order (the form's pill order).
enum PolicyStatus { active, pending, expired, cancelled }

/// Legacy `POLICY_TYPES`. Stored as free text, so a row may hold others.
const policyTypes = [
  'Comprehensive',
  'ThirdParty',
  'Liability',
  'Collision',
  'Other',
];

PolicyStatus _toStatus(String? value) => switch (value) {
  'pending' => PolicyStatus.pending,
  'cancelled' => PolicyStatus.cancelled,
  'expired' => PolicyStatus.expired,
  _ => PolicyStatus.active,
};

class InsurancePolicy {
  const InsurancePolicy({
    required this.id,
    required this.vehicleId,
    required this.provider,
    required this.policyNumber,
    required this.policyType,
    required this.premium,
    required this.currency,
    required this.deductible,
    required this.coverageAmount,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.notes,
    required this.attachments,
    required this.createdAt,
    required this.updatedAt,
  });

  factory InsurancePolicy.fromRow(QueryRow r) {
    final d = r.data;
    final type = d['policy_type'] as String?;
    return InsurancePolicy(
      id: d['id'] as int,
      vehicleId: d['vehicle_id'] as int,
      provider: d['provider'] as String,
      policyNumber: d['policy_number'] as String?,
      policyType: type == null || type.isEmpty ? 'Comprehensive' : type,
      premium: d['premium'] as num? ?? 0,
      currency: d['currency'] as String?,
      deductible: d['deductible'] as num?,
      coverageAmount: d['coverage_amount'] as num?,
      startDate: d['start_date'] as String,
      endDate: d['end_date'] as String?,
      status: _toStatus(d['status'] as String?),
      notes: d['notes'] as String?,
      attachments: d['attachments'] as String?,
      createdAt: d['created_at'] as String,
      updatedAt: d['updated_at'] as String,
    );
  }

  final int id;
  final int vehicleId;
  final String provider;
  final String? policyNumber;
  final String policyType;
  final num premium;
  final String? currency;
  final num? deductible;
  final num? coverageAmount;

  /// `YYYY-MM-DD`.
  final String startDate;

  /// `YYYY-MM-DD`, or null for an open-ended policy.
  final String? endDate;

  /// The stored status; [effectiveStatus] derives today's.
  final PolicyStatus status;
  final String? notes;
  final String? attachments;
  final String createdAt;
  final String updatedAt;
}

class InsurancePolicyInput {
  const InsurancePolicyInput({
    required this.vehicleId,
    required this.provider,
    required this.startDate,
    this.policyNumber,
    this.policyType,
    this.premium,
    this.currency,
    this.deductible,
    this.coverageAmount,
    this.endDate,
    this.status,
    this.notes,
    this.attachments,
  });

  final int vehicleId;
  final String provider;
  final String? policyNumber;
  final String? policyType;
  final num? premium;
  final String? currency;
  final num? deductible;
  final num? coverageAmount;
  final String startDate;
  final String? endDate;
  final PolicyStatus? status;
  final String? notes;
  final String? attachments;

  /// JS `value?.trim() || fallback`.
  static String? _blank(String? v) {
    final t = v?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  List<Object?> get _columns => [
    vehicleId,
    provider.trim(),
    _blank(policyNumber),
    _blank(policyType) ?? 'Comprehensive',
    premium ?? 0,
    currency,
    deductible,
    coverageAmount,
    startDate,
    _blank(endDate),
    (status ?? PolicyStatus.active).name,
    _blank(notes),
    attachments,
  ];
}

/// The status a policy has on [today]: a lapsed `active` (or stored
/// `expired`) policy is expired, cancelled and pending stay as stored.
PolicyStatus effectiveStatus(
  ({PolicyStatus status, String? endDate}) policy, [
  String? today,
]) {
  if (policy.status == PolicyStatus.cancelled ||
      policy.status == PolicyStatus.pending) {
    return policy.status;
  }
  final end = policy.endDate;
  if (end != null && end.compareTo(today ?? todayIso()) < 0) {
    return PolicyStatus.expired;
  }
  return PolicyStatus.active;
}

extension InsurancePolicyStatus on InsurancePolicy {
  PolicyStatus effective([String? today]) =>
      effectiveStatus((status: status, endDate: endDate), today);
}

/// Whole days until [endDate]; negative once past, null if open-ended or
/// unparseable.
int? daysUntilExpiry(String? endDate, [String? today]) {
  if (endDate == null || endDate.isEmpty) return null;
  DateTime? utc(String s) =>
      DateTime.tryParse('${s.length > 10 ? s.substring(0, 10) : s}T00:00:00Z');
  final from = utc(today ?? todayIso());
  final to = utc(endDate);
  if (from == null || to == null) return null;
  return (to.difference(from).inMilliseconds / 86400000).round();
}

typedef InsuranceSummary = ({
  int activeCount,
  int expiringSoonCount,
  int expiredCount,
  num activeAnnualPremium,
  num? cheapestActivePremium,
});

const defaultSoonDays = 30;

InsuranceSummary summarizeInsurancePolicies(
  List<InsurancePolicy> policies, {
  int soonDays = defaultSoonDays,
  String? today,
}) {
  var active = 0, soon = 0, expired = 0;
  num premium = 0;
  num? cheapest;
  for (final policy in policies) {
    final status = policy.effective(today);
    if (status == PolicyStatus.expired) {
      expired++;
      continue;
    }
    if (status != PolicyStatus.active) continue;
    active++;
    premium += policy.premium;
    if (cheapest == null || policy.premium < cheapest) {
      cheapest = policy.premium;
    }
    final remaining = daysUntilExpiry(policy.endDate, today);
    if (remaining != null && remaining >= 0 && remaining <= soonDays) soon++;
  }
  return (
    activeCount: active,
    expiringSoonCount: soon,
    expiredCount: expired,
    activeAnnualPremium: premium,
    cheapestActivePremium: cheapest,
  );
}

class InsuranceRepository {
  InsuranceRepository(this._db);
  final AppDatabase _db;

  /// One vehicle's policies, or the fleet's when [vehicleId] is null;
  /// latest end date first, open-ended last.
  Future<List<InsurancePolicy>> list([int? vehicleId]) async {
    final rows = await _db.customSelect(
      '''SELECT * FROM insurance_policies WHERE (? IS NULL OR vehicle_id = ?)
         ORDER BY end_date IS NULL, end_date DESC, id DESC''',
      variables: sqlArgs([vehicleId, vehicleId]),
    ).get();
    return rows.map(InsurancePolicy.fromRow).toList();
  }

  Future<InsurancePolicy?> byId(int id) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM insurance_policies WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingleOrNull();
    return row == null ? null : InsurancePolicy.fromRow(row);
  }

  /// Policies in force: neither cancelled, pending nor expired.
  Future<List<InsurancePolicy>> active({int? vehicleId, String? today}) async =>
      [
        for (final p in await list(vehicleId))
          if (p.effective(today) == PolicyStatus.active) p,
      ];

  Future<InsurancePolicy?> create(InsurancePolicyInput input) async {
    final id = await _db.customInsert(
      '''INSERT INTO insurance_policies
           (vehicle_id, provider, policy_number, policy_type, premium, currency,
            deductible, coverage_amount, start_date, end_date, status, notes, attachments)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
      variables: sqlArgs(input._columns),
    );
    return byId(id);
  }

  /// Null when [id] no longer exists.
  Future<InsurancePolicy?> update(int id, InsurancePolicyInput input) async {
    final changed = await _db.customUpdate('''UPDATE insurance_policies SET
           vehicle_id = ?, provider = ?, policy_number = ?, policy_type = ?,
           premium = ?, currency = ?, deductible = ?, coverage_amount = ?,
           start_date = ?, end_date = ?, status = ?, notes = ?, attachments = ?,
           updated_at = datetime('now')
         WHERE id = ?''', variables: sqlArgs([...input._columns, id]));
    return changed == 0 ? null : byId(id);
  }

  /// For a mis-entry; the UI cancels instead, to keep renewal history.
  Future<bool> delete(int id) async =>
      await _db.customUpdate(
        'DELETE FROM insurance_policies WHERE id = ?',
        variables: [Variable.withInt(id)],
      ) >
      0;

  Future<InsurancePolicy?> cancel(int id) async {
    final changed = await _db.customUpdate(
      '''UPDATE insurance_policies SET status = 'cancelled', updated_at = datetime('now')
         WHERE id = ?''',
      variables: [Variable.withInt(id)],
    );
    return changed == 0 ? null : byId(id);
  }

  Future<InsuranceSummary> summary({
    int? vehicleId,
    int soonDays = defaultSoonDays,
    String? today,
  }) async => summarizeInsurancePolicies(
    await list(vehicleId),
    soonDays: soonDays,
    today: today,
  );
}
