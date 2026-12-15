import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

/// The token tests check colour pairs on paper. This one renders real
/// widgets in each theme and lets Flutter's own textContrastGuideline measure
/// the text it finds on screen, so a component theme that puts the wrong
/// token on the wrong background fails here even if every token pair is
/// fine.
void main() {
  for (final (String mode, ThemeData theme) in <(String, ThemeData)>[
    ('light', WmTheme.light()),
    ('dark', WmTheme.dark()),
  ]) {
    testWidgets('text meets the contrast guideline in $mode mode', (
      WidgetTester tester,
    ) async {
      // A 390 x 844 phone, so everything below is on screen.
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(_Scene(theme: theme));

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}

class _Scene extends StatelessWidget {
  const _Scene({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: Builder(
        builder: (BuildContext context) {
          final WmTokens t = WmTokens.of(context);
          return Scaffold(
            appBar: AppBar(title: const Text('Send money')),
            body: ListView(
              padding: const EdgeInsets.all(WmSize.screen),
              children: <Widget>[
                _BrandCard(t: t),
                const SizedBox(height: WmSize.md),
                const Text('Recent transfers', style: WmType.heading),
                Text(
                  'Updated just now',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: WmSize.xs),
                Wrap(
                  spacing: WmSize.xs,
                  runSpacing: WmSize.xs,
                  children: <Widget>[
                    for (final (String word, WmTone tone) in <(String, WmTone)>[
                      ('Pending', WmTone.warning),
                      ('Paid', WmTone.success),
                      ('Failed', WmTone.error),
                      ('Cancelled', WmTone.neutral),
                    ]) ...<Widget>[
                      _Chip(word: word, colors: t.tone(tone), filled: false),
                      _Chip(word: word, colors: t.tone(tone), filled: true),
                    ],
                  ],
                ),
                const SizedBox(height: WmSize.md),
                const TextField(
                  decoration: InputDecoration(
                    hintText: 'Recipient name',
                    errorText: 'Enter a name',
                  ),
                ),
                const SizedBox(height: WmSize.md),
                FilledButton(onPressed: () {}, child: const Text('Continue')),
                const SizedBox(height: WmSize.sm),
                OutlinedButton(
                  onPressed: () {},
                  child: const Text('Add recipient'),
                ),
                TextButton(onPressed: () {}, child: const Text('Get help')),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BrandCard extends StatelessWidget {
  const _BrandCard({required this.t});

  final WmTokens t;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(WmSize.md),
      decoration: BoxDecoration(
        color: t.brand,
        borderRadius: const BorderRadius.all(Radius.circular(WmRadius.card)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Available balance',
            style: WmType.caption.copyWith(color: t.onBrandMuted),
          ),
          Text('£1,204.50', style: WmType.display.copyWith(color: t.onBrand)),
          Text(
            'Rate locked for 30 minutes',
            style: WmType.caption.copyWith(color: t.primary),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.word, required this.colors, required this.filled});

  final String word;
  final WmToneColors colors;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: filled ? colors.fill : colors.tint,
        borderRadius: const BorderRadius.all(Radius.circular(WmRadius.pill)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: WmSize.sm,
          vertical: WmSize.xxs,
        ),
        child: Text(
          word,
          style: WmType.caption.copyWith(
            color: filled ? colors.onFill : colors.onTint,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
