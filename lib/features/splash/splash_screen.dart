import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../core/palette.dart';
import '../../core/providers.dart';
import 'animated_splash.dart';

/// Opens the next screen after either splash: the age question on first
/// launch, then (and every time after) the choice of what to learn.
void leaveSplash(BuildContext context, WidgetRef ref) {
  final chosen = ref.read(progressStoreProvider).ageChosen;
  context.go(chosen ? '/categories' : '/welcome');
}

/// Shows the Reader intro video. If the video cannot play on this device, the
/// animated letters play instead.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _videoFailed = false;

  /// The intro plays on the first launch, and after that only if Grown-ups
  /// asks for it every time.
  late final bool _play =
      !ref.read(progressStoreProvider).introSeen ||
      ref.read(introEveryTimeProvider);

  @override
  void initState() {
    super.initState();
    ref.read(progressStoreProvider).saveIntroSeen();
    if (!_play) {
      // Load content, then go straight on.
      ref.read(catalogProvider.future).ignore();
      ref.read(artIndexProvider.future).ignore();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) leaveSplash(context, ref);
      });
    }
  }

  @override
  Widget build(BuildContext context) => !_play
      ? const ColoredBox(color: paperColor, child: SizedBox.expand())
      : !_videoFailed
      ? VideoSplash(onFailed: () => setState(() => _videoFailed = true))
      : const AnimatedSplash();
}

/// Plays `assets/splash/reader-intro.mp4` once, then moves on. Tap to skip.
class VideoSplash extends ConsumerStatefulWidget {
  const VideoSplash({super.key, required this.onFailed});

  static const asset = 'assets/splash/reader-intro.mp4';

  /// The colour at the video's edges, behind it while it scales in.
  static const edgeColor = Color(0xFFE9E8E6);

  /// Share of the video's width that always stays on screen. The characters
  /// stand between about 5% and 95% across.
  static const keepWidth = 0.92;

  /// Where the crop falls when the screen is wider than the video: 0 takes
  /// it all from the top, 1 all from the bottom. The title and characters
  /// sit low in the frame, so most comes off the empty top.
  static const cropFromTop = 0.75;

  final VoidCallback onFailed;

  @override
  ConsumerState<VideoSplash> createState() => _VideoSplashState();
}

class _VideoSplashState extends ConsumerState<VideoSplash> {
  late final VideoPlayerController _video;
  Timer? _safety;
  bool _ready = false;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    // Preload content while the intro plays.
    ref.read(catalogProvider.future).ignore();
    ref.read(patternsProvider.future).ignore();
    ref.read(artIndexProvider.future).ignore();

    _video = VideoPlayerController.asset(
      VideoSplash.asset,
      // Do not stop music or other audio already playing on the device.
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _start();
  }

  Future<void> _start() async {
    try {
      await _video.initialize().timeout(const Duration(seconds: 3));
      if (!mounted) return;
      await _video.setVolume(ref.read(soundEnabledProvider) ? 1 : 0);
      _video.addListener(_onTick);
      await _video.play();
      // In case the end is never reported, move on shortly after it.
      _safety = Timer(
        _video.value.duration + const Duration(seconds: 2),
        _leave,
      );
      setState(() => _ready = true);
    } catch (_) {
      if (mounted) widget.onFailed();
    }
  }

  void _onTick() {
    final v = _video.value;
    if (v.hasError) {
      if (mounted && !_left) widget.onFailed();
      return;
    }
    if (v.isInitialized && !v.isPlaying && v.position >= v.duration) {
      _leave();
    }
  }

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    _video.pause();
    leaveSplash(context, ref);
  }

  @override
  void dispose() {
    _safety?.cancel();
    _video.removeListener(_onTick);
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    // Until the first frame is ready, match the launch screen.
    backgroundColor: _ready ? VideoSplash.edgeColor : paperColor,
    body: GestureDetector(
      key: const Key('video_splash'),
      behavior: HitTestBehavior.opaque,
      onTap: _leave,
      child: _ready ? LayoutBuilder(builder: _fill) : const SizedBox.expand(),
    ),
  );

  /// The video fills the whole screen, with no bars at the sides: on a phone
  /// (wider than the video) a little of its empty top and bottom is cut off.
  /// On a tablet (narrower) the sides are cut, but never into the
  /// characters; any space left over is a thin band above and below.
  Widget _fill(BuildContext context, BoxConstraints box) {
    final screen = box.biggest;
    final video = _video.value.size;
    if (video.isEmpty) return const SizedBox.expand();
    final cover = max(screen.width / video.width, screen.height / video.height);
    final scale = min(
      cover,
      screen.width / (video.width * VideoSplash.keepWidth),
    );
    final w = video.width * scale;
    final h = video.height * scale;
    final top = h > screen.height
        ? (screen.height - h) * VideoSplash.cropFromTop
        : (screen.height - h) / 2;
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned(
          left: (screen.width - w) / 2,
          top: top,
          width: w,
          height: h,
          child: VideoPlayer(_video),
        ),
      ],
    );
  }
}
