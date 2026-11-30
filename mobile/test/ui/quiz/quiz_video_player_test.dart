import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/ui/quiz/widgets/quiz_video_player.dart';

void main() {
  test('the player is embedded only where there is a webview', () {
    for (final platform in TargetPlatform.values) {
      final expected = switch (platform) {
        TargetPlatform.android ||
        TargetPlatform.iOS ||
        TargetPlatform.macOS => true,
        _ => false,
      };
      expect(
        canEmbedYoutube(isWeb: false, platform: platform),
        expected,
        reason: platform.name,
      );
      // The web always embeds it, in an iframe
      expect(canEmbedYoutube(isWeb: true, platform: platform), isTrue);
    }
  });

  test('Windows and Linux desktop get a link instead of the player', () {
    for (final (platform, type) in [
      (TargetPlatform.windows, ExternalVideoLink),
      (TargetPlatform.linux, ExternalVideoLink),
      (TargetPlatform.android, YoutubeQuizPlayer),
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      final container = ProviderContainer();
      final widget = container.read(quizVideoPlayerProvider)('aqz-KE-bpKQ');
      container.dispose();
      debugDefaultTargetPlatformOverride = null;

      expect(widget.runtimeType, type, reason: platform.name);
    }
  });

  group('the link', () {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final opened = <String>[];

    Future<void> pumpLink(WidgetTester tester, {required bool launches}) async {
      opened.clear();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method == 'launch') {
          opened.add((call.arguments as Map)['url'] as String);
          return launches;
        }
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ExternalVideoLink(videoId: 'aqz-KE-bpKQ')),
        ),
      );
    }

    testWidgets('opens the video on YouTube', (tester) async {
      await pumpLink(tester, launches: true);
      expect(
        find.text('O vídeo não pode ser exibido neste dispositivo.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Abrir no YouTube'));
      await tester.pumpAndSettle();

      expect(opened, ['https://www.youtube.com/watch?v=aqz-KE-bpKQ']);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('says so when the video can not be opened', (tester) async {
      await pumpLink(tester, launches: false);

      await tester.tap(find.text('Abrir no YouTube'));
      await tester.pumpAndSettle();

      expect(find.text('Não foi possível abrir o vídeo.'), findsOneWidget);
    });
  });
}
