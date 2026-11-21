import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluent_lyrics/i18n/strings.g.dart';
import 'package:fluent_lyrics/screens/about/licenses_screen.dart';

Stream<LicenseEntry> _fakeLicenses() async* {
  yield const LicenseEntryWithLineBreaks(
    ['alpha_mit'],
    'MIT License. Permission is hereby granted, free of charge, to any person '
    'obtaining a copy of this software.',
  );
  yield const LicenseEntryWithLineBreaks([
    'beta_apache',
  ], 'Apache License Version 2.0, January 2004.');
  // A second, signature-less entry for the same package (an Apache NOTICE
  // file). The package must still be tagged Apache-2.0, not Others.
  yield const LicenseEntryWithLineBreaks([
    'beta_apache',
  ], 'Beta project\nCopyright 2024 Example. Portions derived from Foo.');
  // Short "BSD-style license" reference with no license body.
  yield const LicenseEntryWithLineBreaks(
    ['delta_bsd_ref'],
    'Copyright 2013 The Flutter Authors. Use of this source code is governed '
    'by a BSD-style license that can be found in the LICENSE file.',
  );
  // Two distinct identified licenses for one package -> "Mixed".
  yield const LicenseEntryWithLineBreaks(
    ['epsilon_mixed'],
    'Permission is hereby granted, free of charge, to any person obtaining a '
    'copy of this software.',
  );
  yield const LicenseEntryWithLineBreaks([
    'epsilon_mixed',
  ], 'Apache License Version 2.0, January 2004.');
  yield const LicenseEntryWithLineBreaks([
    'gamma_unknown',
  ], 'Proprietary. All rights reserved.');
}

void main() {
  setUp(() {
    LocaleSettings.setLocaleSync(AppLocale.en);
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: AboutLicensesScreen(licenses: _fakeLicenses)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists packages with SPDX tags and an Others bucket', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('alpha_mit'), findsOneWidget);
    expect(find.text('beta_apache'), findsOneWidget);
    expect(find.text('delta_bsd_ref'), findsOneWidget);
    expect(find.text('epsilon_mixed'), findsOneWidget);
    expect(find.text('gamma_unknown'), findsOneWidget);

    // Tags and filter chips.
    expect(find.text('MIT'), findsWidgets);
    expect(find.text('Apache-2.0'), findsWidgets);
    expect(find.text('BSD-2/3-Clause'), findsWidgets);
    expect(find.text('Mixed'), findsWidgets);
    expect(find.text('Others'), findsWidgets);
    expect(find.text('All'), findsOneWidget);
  });

  testWidgets('a package with two distinct licenses is Mixed and also joins '
      'each license bucket', (tester) async {
    await pump(tester);

    // Filtering by one of the mixed package's licenses still lists it.
    await tester.ensureVisible(find.text('MIT').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('MIT').first);
    await tester.pumpAndSettle();
    expect(find.text('epsilon_mixed'), findsOneWidget);
    expect(find.text('alpha_mit'), findsOneWidget);
    expect(find.text('gamma_unknown'), findsNothing);

    // The Mixed filter lists it too.
    await tester.ensureVisible(find.text('Mixed').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mixed').first);
    await tester.pumpAndSettle();
    expect(find.text('epsilon_mixed'), findsOneWidget);
    expect(find.text('alpha_mit'), findsNothing);
  });

  testWidgets('a signature-less NOTICE entry does not force a package to '
      'Others', (tester) async {
    await pump(tester);

    // beta_apache has both the Apache text and a NOTICE entry; tap the
    // Apache-2.0 filter and it should remain listed.
    await tester.tap(find.text('Apache-2.0').first);
    await tester.pumpAndSettle();

    expect(find.text('beta_apache'), findsOneWidget);
    expect(find.text('gamma_unknown'), findsNothing);
  });

  testWidgets('tapping a filter chip narrows the list', (tester) async {
    await pump(tester);

    // The first "Others" is the filter chip (the filter bar sits above the
    // list); a package row also carries an "Others" tag. The chip sits last in
    // the horizontally scrolling bar, so bring it into view before tapping.
    await tester.ensureVisible(find.text('Others').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Others').first);
    await tester.pumpAndSettle();

    expect(find.text('gamma_unknown'), findsOneWidget);
    expect(find.text('alpha_mit'), findsNothing);
    expect(find.text('beta_apache'), findsNothing);
  });

  testWidgets('tapping a package opens its license text in a tab', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('alpha_mit'));
    await tester.pumpAndSettle();

    // The full body text only exists on the detail page.
    expect(find.textContaining('Permission is hereby granted'), findsOneWidget);
    // Each entry is labelled with its detected license as a tab.
    expect(find.text('MIT'), findsWidgets);
  });
}
