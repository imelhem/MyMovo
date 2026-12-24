// Port of legacy-rn/src/hooks/useLogValidation.tsx: one confirmation
// surface for every log form. No write proceeds on review or dismiss.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/utils/read_timeout.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/sql.dart';
import '../../data/validation/log_validation.dart';
import '../../data/validation/validation_history.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/inline_modal.dart';
import '../widgets/tw.dart';

class LogValidator extends ChangeNotifier {
  LogValidator({
    required this.db,
    required this.format,
    this.readTimeout = const Duration(seconds: 30),
    String Function()? today,
    this.loadHistory,
  }) : _today = today ?? (() => isoDate(DateTime.now()));

  final AppDatabase db;

  /// The current formatting settings, read when a review opens.
  final AppFormat Function() format;
  final Duration readTimeout;
  final String Function() _today;

  /// Replaces [loadValidationHistory] (tests stall it).
  final Future<List<LogDraft>> Function(LogDraft draft)? loadHistory;

  List<LogIssue>? _review;
  Completer<bool>? _pending;
  var _busy = false;
  var _mounted = true;

  /// The issues on screen, or null when no dialog is open. Routine checks
  /// never open one: a valid save shows nothing.
  List<LogIssue>? get review => _review;
  bool get blocked =>
      _review?.any((i) => i.severity == IssueSeverity.error) ?? false;

  void respond(bool accept) {
    final pending = _pending;
    _pending = null;
    _review = null;
    if (_mounted) notifyListeners();
    pending?.complete(accept);
  }

  Future<bool> _ask(List<LogIssue> issues) {
    _review = issues;
    _pending = Completer<bool>();
    notifyListeners();
    return _pending!.future;
  }

  /// True when the draft may be saved: no issues, or warnings the user
  /// accepted (recorded in `log_validation_acknowledgements`).
  Future<bool> validate(LogDraft draft) async {
    if (_busy) return false;
    _busy = true;
    try {
      final (history, vehicle) = await readWithTimeout(
        (
          loadHistory?.call(draft) ??
              loadValidationHistory(db, draft.vehicleId, draft),
          VehicleRepository(db).byId(draft.vehicleId),
        ).wait,
        readTimeout,
      );
      final meterUnit = vehicle?.odometerUnit.name;
      draft = draft.copyWith(meterUnit: meterUnit);
      if (!_mounted) return false;
      final issues = checkLog(draft, history, _today());
      if (issues.isEmpty) return true;
      final accepted = await _ask([
        for (final issue in issues) _forDisplay(issue, draft, meterUnit),
      ]);
      if (!accepted ||
          issues.any((i) => i.severity == IssueSeverity.error) ||
          !_mounted) {
        return false;
      }
      // Acknowledges the draft; it does not claim the save succeeded.
      await db.customInsert(
        'INSERT INTO log_validation_acknowledgements (vehicle_id, kind, record_id, draft_json, warnings_json) VALUES (?, ?, ?, ?, ?)',
        variables: sqlArgs([
          draft.vehicleId,
          draft.kind.name,
          draft.id,
          jsonEncode(draft.toJson()),
          jsonEncode([for (final i in issues) i.toJson()]),
        ]),
      );
      return _mounted;
    } catch (_) {
      if (_mounted) {
        await _ask(const [
          LogIssue('checkFailed', 'record', IssueSeverity.error),
        ]);
      }
      return false;
    } finally {
      _busy = false;
    }
  }

  LogIssue _forDisplay(LogIssue issue, LogDraft draft, String? meterUnit) {
    final values = issue.values;
    if (issue.code != 'unusualValue' || values == null) return issue;
    final f = format();
    final electric = draft.category?.trim().toLowerCase() == 'electric';
    String display(num value) => switch (issue.field) {
      'amount' => f.money(value),
      'distance' => f.km(value, meterUnit),
      'quantity' =>
        '${formatFillAmount(electric ? value : f.convertLiters(value))} ${electric ? 'kWh' : f.fillUnitSuffix}',
      _ =>
        '${f.money(electric ? value : f.pricePerFillUnit(value))}/${electric ? 'kWh' : f.fillUnitSuffix}',
    };
    return LogIssue(issue.code, issue.field, issue.severity, {
      ...values,
      'value': display(values['value']! as num),
      'usual': display(values['usual']! as num),
    });
  }

  @override
  void dispose() {
    if (!_mounted) return;
    _mounted = false;
    _pending?.complete(false);
    _pending = null;
    super.dispose();
  }
}

/// Legacy `humanizeKey`, the i18next missing-key fallback.
String humanizeKey(String key) {
  final last = key.split(RegExp('[:.]')).last;
  final words = last
      .replaceAllMapped(RegExp('([a-z0-9])([A-Z])'), (m) => '${m[1]} ${m[2]}')
      .replaceAll(RegExp('[_-]+'), ' ')
      .trim();
  if (words.isEmpty) return key;
  return words[0].toUpperCase() + words.substring(1);
}

String _fieldLabel(AppLocalizations l, String field) => switch (field) {
  'amount' => l.commonLogValidationFieldsAmount,
  'capacity' => l.commonLogValidationFieldsCapacity,
  'date' => l.commonLogValidationFieldsDate,
  'distance' => l.commonLogValidationFieldsDistance,
  'driverPay' => l.commonLogValidationFieldsDriverPay,
  'freightValue' => l.commonLogValidationFieldsFreightValue,
  'income' => l.commonLogValidationFieldsIncome,
  'interval' => l.commonLogValidationFieldsInterval,
  'odometer' => l.commonLogValidationFieldsOdometer,
  'quantity' => l.commonLogValidationFieldsQuantity,
  'record' => l.commonLogValidationFieldsRecord,
  'repeatCount' => l.commonLogValidationFieldsRepeatCount,
  'startOdometer' => l.commonLogValidationFieldsStartOdometer,
  'unitPrice' => l.commonLogValidationFieldsUnitPrice,
  'volume' => l.commonLogValidationFieldsVolume,
  'weight' => l.commonLogValidationFieldsWeight,
  _ => humanizeKey(field),
};

String _n(Object? v) => v is num ? jsNumberString(v) : '$v';

String _issueText(AppLocalizations l, LogIssue issue) {
  final v = issue.values ?? const {};
  return switch (issue.code) {
    'capacity' => l.commonLogValidationIssuesCapacity(
      _n(v['value']),
      _n(v['capacity']),
    ),
    'checkFailed' => l.commonLogValidationIssuesCheckFailed,
    'duplicate' => l.commonLogValidationIssuesDuplicate,
    'endBeforeStart' => l.commonLogValidationIssuesEndBeforeStart,
    'futureDate' => l.commonLogValidationIssuesFutureDate,
    'invalidNumber' => l.commonLogValidationIssuesInvalidNumber,
    'largeMileage' => l.commonLogValidationIssuesLargeMileage(_n(v['limit'])),
    'odometerOrder' => l.commonLogValidationIssuesOdometerOrder,
    'tripSpeed' => l.commonLogValidationIssuesTripSpeed(_n(v['limit'])),
    'unusualValue' => l.commonLogValidationIssuesUnusualValue(
      _n(v['value']),
      _n(v['usual']),
      (v['count'] as num?)?.toInt() ?? 0,
    ),
    'zeroCost' => l.commonLogValidationIssuesZeroCost,
    _ => humanizeKey(issue.code),
  };
}

/// `<Trans>` with a `bold` component: `<bold>…</bold>` spans are bold.
List<TextSpan> boldTagSpans(String text, TextStyle bold) => [
  for (final (i, part) in text.split(RegExp('</?bold>')).indexed)
    if (part.isNotEmpty) TextSpan(text: part, style: i.isOdd ? bold : null),
];

class LogValidationDialog extends StatelessWidget {
  const LogValidationDialog({super.key, required this.validator});
  final LogValidator validator;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: validator,
    builder: (context, _) => InlineModal(
      visible: validator.review != null,
      onRequestClose: () => validator.respond(false),
      child: validator.review == null
          ? const SizedBox.shrink()
          : _body(context, validator.review!),
    ),
  );

  Widget _body(BuildContext context, List<LogIssue> review) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final blocked = validator.blocked;
    final zeroCost = review.any((i) => i.code == 'zeroCost');
    final muted = tw(TwSize.sm, TwWeight.regular, p.foregroundMuted);
    return Padding(
      padding: EdgeInsets.all(sp(5)),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 36 * twRem,
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(sp(5)),
            decoration: BoxDecoration(
              color: p.background,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(radius3xl),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    blocked
                        ? l.commonLogValidationFixTitle
                        : l.commonLogValidationTitle,
                    style: tw(TwSize.xl, TwWeight.bold, p.foreground),
                  ),
                ),
                if (!zeroCost)
                  Padding(
                    padding: EdgeInsets.only(top: sp(2)),
                    child: Text(l.commonLogValidationDescription, style: muted),
                  ),
                Flexible(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: sp(4)),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          for (final issue in review)
                            Container(
                              padding: EdgeInsets.all(sp(3)),
                              decoration: BoxDecoration(
                                color: p.card,
                                border: Border.all(color: p.border),
                                borderRadius: BorderRadius.circular(radiusXl),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _fieldLabel(l, issue.field),
                                    style: tw(
                                      TwSize.sm,
                                      TwWeight.semibold,
                                      p.foreground,
                                    ),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.only(top: sp(1)),
                                    child: Text.rich(
                                      TextSpan(
                                        style: muted,
                                        children: boldTagSpans(
                                          _issueText(l, issue),
                                          tw(
                                            TwSize.sm,
                                            TwWeight.bold,
                                            p.foregroundMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: sp(3),
                  children: [
                    Pressed(
                      onTap: () => validator.respond(false),
                      child: Container(
                        padding: EdgeInsets.all(sp(3)),
                        decoration: BoxDecoration(
                          border: Border.all(color: p.brand),
                          borderRadius: BorderRadius.circular(radiusXl),
                        ),
                        child: Text(
                          zeroCost
                              ? l.commonCancel
                              : l.commonLogValidationReview,
                          textAlign: TextAlign.center,
                          style: tw(TwSize.base, TwWeight.semibold, p.brand),
                        ),
                      ),
                    ),
                    if (!blocked)
                      Pressed(
                        onTap: () => validator.respond(true),
                        child: Container(
                          padding: EdgeInsets.all(sp(3)),
                          decoration: BoxDecoration(
                            color: p.brand,
                            borderRadius: BorderRadius.circular(radiusXl),
                          ),
                          child: Text(
                            l.commonLogValidationSaveAnyway,
                            textAlign: TextAlign.center,
                            style: tw(
                              TwSize.base,
                              TwWeight.semibold,
                              p.onBrand,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
