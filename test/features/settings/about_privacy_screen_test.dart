// The About and Privacy screens. Legacy had no test for either.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/features/settings/about_screen.dart';
import 'package:mymovo/features/settings/privacy_screen.dart';
import 'package:mymovo/l10n/gen/app_localizations_en.dart';

import '../../support/form_helpers.dart' show tapVisible;
import '../../support/pump_app.dart';

Future<void> open(WidgetTester tester, String path) async {
  await pumpMyMovo(tester);
  GoRouter.of(tester.element(find.byType(Scaffold).first)).push(path);
  await drainIo(tester);
}

final l = AppLocalizationsEn();

/// The pushed screen's own list (the tab below keeps its scrollables).
Finder listOf(Type screen) => find
    .descendant(of: find.byType(screen), matching: find.byType(Scrollable))
    .first;

void main() {
  testWidgets('About shows the app card and highlights, and links to the '
      'policy', (tester) async {
    await open(tester, '/about');
    expect(find.byType(AboutScreen), findsOneWidget);
    expect(find.text(l.commonAppSlogan.toUpperCase()), findsOneWidget);
    expect(find.textContaining('Version'), findsWidgets);
    for (final title in [
      l.aboutHighlightsLocalTitle,
      l.aboutHighlightsNoTrackingTitle,
    ]) {
      await tester.scrollUntilVisible(
        find.text(title, findRichText: true),
        200,
        scrollable: listOf(AboutScreen),
      );
    }
    await tapVisible(
      tester,
      find.text(l.aboutRowsPrivacyPolicy, findRichText: true),
    );
    expect(find.byType(PrivacyScreen), findsOneWidget);
  });

  testWidgets('Privacy lists all 14 sections in legacy order', (tester) async {
    await open(tester, '/privacy');
    final sections = policySections(l);
    expect(sections, hasLength(14));
    expect(sections.first.$1, l.aboutPolicySectionsSummaryTitle);
    expect(sections.last.$1, l.aboutPolicySectionsChangesTitle);
    await tester.scrollUntilVisible(
      find.textContaining(l.aboutPolicyEffectiveDate),
      400,
      scrollable: listOf(PrivacyScreen),
    );
    expect(find.textContaining(l.aboutPolicyEffectiveDate), findsOneWidget);
  });
}
