import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../core/cache/media_cache.dart';
import '../core/config.dart';
import '../core/theme/app_theme.dart';
import 'widgets.dart';

/// Packed-Alpha 透明人像视频播放器。
///
/// 视频为左右拼接的 `2W × H`（左半 RGB | 右半 Alpha），通过 Impeller
/// `ui.ImageFilter.shader` 在 Metal GPU 内实时还原真透明人像；不支持的
/// 环境自动降级为仅裁切左半幅的彩色画面，绝不崩溃。
class AlphaVideoPlayer extends StatefulWidget {
  const AlphaVideoPlayer(
    this.url, {
    super.key,
    this.autoPlay = true,
    this.loop = true,
    this.posterUrl,
    this.fit = BoxFit.cover,
  });

  final String url;
  final bool autoPlay;
  final bool loop;
  final String? posterUrl;
  final BoxFit fit;

  @override
  State<AlphaVideoPlayer> createState() => _AlphaVideoPlayerState();
}

class _AlphaVideoPlayerState extends State<AlphaVideoPlayer> {
  static Future<ui.FragmentProgram?>? _programFuture;

  ui.FragmentShader? _shader;
  VideoPlayerController? _controller;
  bool _failed = false;

  static Future<ui.FragmentProgram?> _loadProgram() {
    return _programFuture ??= ui.FragmentProgram.fromAsset('shaders/alpha_video.frag')
        .then<ui.FragmentProgram?>((program) => program)
        .catchError((Object _) => null);
  }

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  Future<void> _init() async {
    unawaited(_loadShader());
    final url = AppConfig.mediaUrl(widget.url);
    if (url.isEmpty) {
      if (mounted) setState(() => _failed = true);
      return;
    }

    File? cached;
    try {
      final info = await vestiaVideoCacheManager.getFileFromCache(url);
      if (info != null && await info.file.exists() && await info.file.length() > 0) {
        cached = info.file;
      }
    } catch (_) {
      // 缓存索引异常时退回网络播放
    }

    if (cached != null && await _play(VideoPlayerController.file(cached))) return;

    // 让网络播放独占带宽，首帧稳定后再低优先级异步落盘。
    final network = VideoPlayerController.networkUrl(Uri.parse(url));
    if (await _play(network)) {
      unawaited(_cacheWhenIdle(url, network));
      return;
    }
    if (mounted) setState(() => _failed = true);
  }

  Future<void> _loadShader() async {
    final program = await _loadProgram();
    if (!mounted || program == null) return;
    try {
      setState(() => _shader = program.fragmentShader());
    } catch (_) {
      // 少数环境编译失败时保持降级渲染
    }
  }

  Future<void> _cacheWhenIdle(String url, VideoPlayerController controller) async {
    await Future<void>.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    final value = controller.value;
    if (identical(_controller, controller) &&
        value.isInitialized &&
        value.isPlaying &&
        value.position > Duration.zero) {
      try {
        await vestiaVideoCacheManager.downloadFile(url);
      } catch (_) {
        // 缓存失败不影响当前播放
      }
    }
  }

  Future<bool> _play(VideoPlayerController controller) async {
    try {
      await controller.initialize();
      await controller.setLooping(widget.loop);
      await controller.setVolume(0);
      if (widget.autoPlay) await controller.play();
      if (!mounted) {
        await controller.dispose();
        return false;
      }
      _controller = controller;
      setState(() {});
      return true;
    } catch (_) {
      await controller.dispose();
      return false;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Widget _poster(BuildContext context) {
    final v = context.v;
    final poster = (widget.posterUrl ?? '').trim();
    return Stack(
      fit: StackFit.expand,
      children: [
        if (poster.isNotEmpty)
          RemoteImage(poster, fit: widget.fit, placeholder: Container(color: Colors.transparent))
        else
          const SizedBox.shrink(),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SizedBox(
            height: 1.4,
            child: LinearProgressIndicator(
              minHeight: 1.4,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(v.accent.withValues(alpha: 0.6)),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_failed) return _poster(context);
    if (controller == null || !controller.value.isInitialized) {
      return _poster(context);
    }

    final videoWidth = controller.value.size.width;
    final videoHeight = controller.value.size.height;

    final shader = _shader;

    // 当 shader 可用时：ImageFiltered 必须运行在未裁切的完整 2W×H 上，再用 BoxFit.fill 还原为 W×H
    final Widget visual = shader != null
        ? SizedBox(
            width: videoWidth / 2,
            height: videoHeight,
            child: FittedBox(
              fit: BoxFit.fill,
              child: SizedBox(
                width: videoWidth,
                height: videoHeight,
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.shader(shader),
                  child: SizedBox(
                    width: videoWidth,
                    height: videoHeight,
                    child: VideoPlayer(controller),
                  ),
                ),
              ),
            ),
          )
        // 无 shader 降级时：仅裁切左半幅彩色画面
        : SizedBox(
            width: videoWidth / 2,
            height: videoHeight,
            child: ClipRect(
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: 0.5,
                child: SizedBox(
                  width: videoWidth,
                  height: videoHeight,
                  child: VideoPlayer(controller),
                ),
              ),
            ),
          );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: FittedBox(
        key: ValueKey('alpha-${widget.url}'),
        fit: widget.fit,
        clipBehavior: Clip.hardEdge,
        child: visual,
      ),
    );
  }
}
