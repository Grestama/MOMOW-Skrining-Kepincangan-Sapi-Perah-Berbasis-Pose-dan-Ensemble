import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:momow/core/theme/momow_colors.dart';
import 'package:momow/core/theme/momow_theme.dart';
import 'package:momow/core/widgets/farm_illustrations.dart';
import 'package:momow/core/widgets/momo_mascot.dart';
import 'package:momow/core/widgets/momow_components.dart';
import 'package:momow/core/widgets/momow_logo.dart';

void main() {
  group('Phase 1 — Assets & Integrity', () {
    test('All extracted model & demo assets exist and SHA-256 matches config', () {
      final configFile = File('assets/models/model_config.json');
      expect(configFile.existsSync(), isTrue);

      final config = jsonDecode(configFile.readAsStringSync()) as Map<String, dynamic>;
      final models = config['models'] as Map<String, dynamic>;
      for (final entry in models.entries) {
        final spec = entry.value as Map<String, dynamic>;
        final modelFile = File('assets/${spec['file']}');
        expect(modelFile.existsSync(), isTrue, reason: 'Missing ${spec['file']}');
        final digest = sha256.convert(modelFile.readAsBytesSync()).toString();
        expect(digest, equals(spec['sha256']), reason: 'SHA256 mismatch for ${entry.key}');
      }

      expect(File('assets/models/feature_schema.json').existsSync(), isTrue);
      expect(File('assets/demo/sample_trajectories.json').existsSync(), isTrue);
      expect(File('assets/demo/reference_predictions.json').existsSync(), isTrue);
      expect(File('assets/demo/onnx_parity.csv').existsSync(), isTrue);
      expect(
        File('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png').existsSync(),
        isTrue,
      );
    });
  });

  group('Phase 1 — Design System, Mascot & Illustrations', () {
    test('Color palette tokens match exact specification', () {
      expect(MomowColors.meadowGreen, const Color(0xFF387F58));
      expect(MomowColors.freshLime, const Color(0xFFBDE5A4));
      expect(MomowColors.sunnyYellow, const Color(0xFFFFDA79));
      expect(MomowColors.skyBlue, const Color(0xFFB9DEFA));
      expect(MomowColors.softPeach, const Color(0xFFFFD2BE));
      expect(MomowColors.lavender, const Color(0xFFDCD4F8));
      expect(MomowColors.milkWhite, const Color(0xFFFFFCF4));
      expect(MomowColors.darkForest, const Color(0xFF23392C));
      expect(MomowColors.secondaryText, const Color(0xFF68756D));
    });

    for (final size in [const Size(320, 640), const Size(390, 844)]) {
      testWidgets('Renders all 7 Momo expressions & illustrations at ${size.width}x${size.height}',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: MomowTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const MomowLogo(),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final expr in MomoExpression.values)
                          MomoMascot(expression: expr, size: 72),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const FarmHeroIllustration(height: 150),
                    const SizedBox(height: 12),
                    const RecordingComparisonIllustration(),
                    const SizedBox(height: 12),
                    const CowAnatomyIllustration(
                      highlightedRegions: {CowBodyRegion.back, CowBodyRegion.hindLegs},
                    ),
                    const SizedBox(height: 12),
                    const StatusBadge(
                      label: 'Tidak Terlihat Indikasi Kepincangan',
                      tone: StatusTone.normal,
                    ),
                    const SizedBox(height: 12),
                    MomowPrimaryButton(label: 'Periksa Sapi', onPressed: () {}),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);
        expect(find.text('Every Step Matters.'), findsOneWidget);
        expect(find.text('Periksa Sapi'), findsOneWidget);
      });
    }
  });
}
