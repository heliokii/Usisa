import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:usisa/app/theme.dart';
import 'package:usisa/features/check/check.dart';
import 'package:usisa/features/check/home_screen.dart';
import 'package:usisa/features/check/paste_screen.dart';
import 'package:usisa/features/check/screenshot_screen.dart';
import 'package:usisa/features/check/verdict_screen.dart';
import 'package:usisa/l10n/app_localizations.dart';

Future<CheckResult> _never(CheckInput input) => throw UnimplementedError();

Future<void> pumpPage(WidgetTester tester, Widget page, {double scale = 1, String language = 'en'}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildUsisaTheme(),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
        child: child!,
      ),
      home: page,
    ),
  );
  await tester.pump();
}

void main() {
  final pages = <String, Widget>{
    'message': const PasteScreen(runCheck: _never),
    'link': const PasteScreen(runCheck: _never, source: CheckSource.link),
    'screenshot': ScreenshotScreen(readScreenshot: () async => null, takePhoto: () async => null, runCheck: _never),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    // 2.6 is the phone's 2x text with the app's Extra large on top.
    testWidgets('the $name page fits a small phone with very large text', (tester) async {
      for (final language in ['en', 'fil']) {
        await pumpPage(tester, page, scale: 2.6, language: language);
        expect(tester.takeException(), isNull, reason: language);
      }
    });
  }

  testWidgets('the link field is a full-size touch target', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpPage(tester, pages['link']!);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('home tiles are buttons and the tagline is not spelled in capitals', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpPage(tester, Scaffold(body: HomeScreen(onCheck: (_) {}, smsOn: false, onSmsChanged: (_) {})));
    expect(tester.getSemantics(find.text('Check a link')), isSemantics(isButton: true, hasTapAction: true));
    expect(find.bySemanticsLabel('A little check, a lot safer.'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the verdict word is announced as the screen opens', (tester) async {
    final handle = tester.ensureSemantics();
    const result = CheckResult(text: 'hi', verdict: Verdict.couldntCheck, reasons: ['no_signs'], checkedOnPhone: true);
    await pumpPage(tester, const VerdictScreen(result: result));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getSemantics(find.text("Couldn't check")), isSemantics(isHeader: true, isLiveRegion: true));
    handle.dispose();
  });
}
