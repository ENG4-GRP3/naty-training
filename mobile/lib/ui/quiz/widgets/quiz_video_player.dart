import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../../utils/youtube.dart';

/// Builds the embedded player for the YouTube video [videoId].
typedef QuizVideoPlayerBuilder = Widget Function(String videoId);

/// Whether [platform] can embed the YouTube player. It needs a webview:
/// webview_flutter on Android, iOS and macOS, an iframe on the web. Windows
/// and Linux desktop have none, and building the player there throws.
bool canEmbedYoutube({required bool isWeb, required TargetPlatform platform}) =>
    isWeb ||
    switch (platform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS => true,
      _ => false,
    };

/// The player the quiz screen embeds before the questions, or a link to the
/// video where it can't be embedded. Tests override it: flutter_test has no
/// webview to run the real one in.
final quizVideoPlayerProvider = Provider<QuizVideoPlayerBuilder>((ref) {
  final embed = canEmbedYoutube(isWeb: kIsWeb, platform: defaultTargetPlatform);
  return (videoId) => embed
      ? YoutubeQuizPlayer(key: ValueKey(videoId), videoId: videoId)
      : ExternalVideoLink(key: ValueKey(videoId), videoId: videoId);
});

/// A YouTube video played inline at 16:9: in a webview on Android, iOS and
/// macOS, in an iframe on the web. It starts paused and owns its controller.
class YoutubeQuizPlayer extends StatefulWidget {
  const YoutubeQuizPlayer({required this.videoId, super.key});

  final String videoId;

  @override
  State<YoutubeQuizPlayer> createState() => _YoutubeQuizPlayerState();
}

class _YoutubeQuizPlayerState extends State<YoutubeQuizPlayer> {
  late final YoutubePlayerController _controller =
      YoutubePlayerController.fromVideoId(
        videoId: widget.videoId,
        params: const YoutubePlayerParams(
          // Fullscreen needs YoutubePlayerScaffold around the whole page;
          // without it the button would do nothing
          showFullscreenButton: false,
          strictRelatedVideos: true,
          interfaceLanguage: 'pt',
          captionLanguage: 'pt',
        ),
      );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayer(
      controller: _controller,
      // A vertical drag scrolls the page instead
      enableFullScreenOnVerticalDrag: false,
    );
  }
}

/// Where the player can't be embedded (Windows and Linux desktop): a 16:9
/// panel that opens the video on YouTube, in the browser.
class ExternalVideoLink extends StatelessWidget {
  const ExternalVideoLink({required this.videoId, super.key});

  final String videoId;

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(youtubeWatchUrl(videoId)),
        mode: LaunchMode.externalApplication,
      );
    } on Exception {
      opened = false;
    }
    if (!opened) {
      messenger?.showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o vídeo.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(
        color: Colors.black,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.ondemand_video_rounded,
                  size: 40,
                  color: Colors.white70,
                ),
                const SizedBox(height: 8),
                const Text(
                  'O vídeo não pode ser exibido neste dispositivo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => _open(context),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('Abrir no YouTube'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
