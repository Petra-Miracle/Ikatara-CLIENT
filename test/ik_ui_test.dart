import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/core/widgets/ik_ui.dart';

Widget app(Widget home, {bool dark = false}) => MaterialApp(
  builder: ikateraAppBuilder,
  theme: dark ? AppTheme.dark() : AppTheme.light(),
  home: Scaffold(body: Center(child: home)),
);

void main() {
  testWidgets('IkButton: semua varian ≥48dp, bisa ditekan, loading menonaktifkan', (tester) async {
    var taps = 0;
    await tester.pumpWidget(app(Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final v in IkButtonVariant.values) IkButton(variant: v, onPressed: () => taps++, child: Text(v.name)),
        IkButton(loading: true, onPressed: () => taps++, child: const Text('memuat')),
      ],
    )));
    for (final v in IkButtonVariant.values) {
      final size = tester.getSize(find.widgetWithText(FButton, v.name));
      expect(size.height, greaterThanOrEqualTo(48), reason: v.name);
      await tester.tap(find.text(v.name));
    }
    expect(taps, IkButtonVariant.values.length);
    await tester.tap(find.text('memuat'), warnIfMissed: false);
    expect(taps, IkButtonVariant.values.length);
    expect(find.byType(FCircularProgress), findsOneWidget);
    // FTappable memasang timer 100 ms saat ditekan.
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('IkBadge memakai FBadge dengan ikon + label', (tester) async {
    await tester.pumpWidget(app(const IkBadge(icon: Icons.check, label: 'Otomatis', fg: Color(0xFF0F7A5F))));
    expect(find.byType(FBadge), findsOneWidget);
    expect(find.text('Otomatis'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('toast dan dialog Forui tampil (terang & gelap)', (tester) async {
    for (final dark in [false, true]) {
      await tester.pumpWidget(app(dark: dark, Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IkButton(onPressed: () => showIkToast(context, 'Tersimpan'), child: const Text('toast')),
            IkButton(
              onPressed: () => showIkDialog<void>(
                context: context,
                title: 'Judul',
                body: const Text('Isi'),
                actions: (d) => [IkButton(onPressed: () => Navigator.of(d).pop(), child: const Text('Tutup'))],
              ),
              child: const Text('dialog'),
            ),
          ],
        ),
      )));
      await tester.tap(find.text('toast'));
      await tester.pumpAndSettle();
      expect(find.text('Tersimpan'), findsOneWidget);
      await tester.tap(find.text('dialog'));
      await tester.pumpAndSettle();
      expect(find.byType(FDialog), findsOneWidget);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.byType(FDialog), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle(const Duration(seconds: 5));
    }
  });
}
