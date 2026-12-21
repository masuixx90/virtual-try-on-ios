import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../core/cache/media_cache.dart';
import '../core/config.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/json_utils.dart';

String badgeAssetForLevel(int level) =>
    'assets/badges/lv${level.clamp(1, 7)}.png';

String badgeAssetForTitle(String? titleId) {
  final match = RegExp(r'(\d+)').firstMatch(titleId ?? '');
  final index = int.tryParse(match?.group(1) ?? '') ?? 1;
  return 'assets/badges/t${index.clamp(1, 8).toString().padLeft(2, '0')}.png';
}

String titleDisplayName(String? titleId, Map<String, dynamic>? bootstrap) {
  if (titleId == null || titleId.isEmpty) return '';
  final titles = listOfMaps(bootstrap?['titles']);
  for (final item in titles) {
    if (strOf(item['id']) == titleId) return strOf(item['name'], titleId);
  }
  return titleId;
}

class RemoteImage extends StatelessWidget {
  const RemoteImage(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.radius = 0,
    this.placeholder,
    this.decodeWidth,
  });

  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final double radius;
  final Widget? placeholder;

  /// 解码目标宽度（物理像素）；不传时按控件宽度或 1080 上限自动计算。
  final int? decodeWidth;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final resolved = AppConfig.mediaUrl(url);
    Widget child;
    if (resolved.isEmpty) {
      child = placeholder ?? _fallback(v);
    } else {
      final targetWidth = decodeWidth ?? _targetDecodeWidth(context);
      child = CachedNetworkImage(
        imageUrl: resolved,
        cacheManager: vestiaImageCacheManager,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: targetWidth,
        maxWidthDiskCache: targetWidth,
        fadeInDuration: const Duration(milliseconds: 140),
        placeholder: (_, _) => _loading(v),
        errorWidget: (_, _, _) => placeholder ?? _fallback(v),
      );
    }
    if (radius <= 0) return child;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: child);
  }

  int _targetDecodeWidth(BuildContext context) {
    final logical = width != null && width! > 0 ? width! : 360.0;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return (logical * dpr).clamp(160, 1080).round();
  }

  Widget _loading(VestiaTokens v) => Container(
        width: width,
        height: height,
        color: v.glass,
        alignment: Alignment.center,
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 1.4, color: v.muted),
        ),
      );

  Widget _fallback(VestiaTokens v) => Container(
        width: width,
        height: height,
        color: v.glass,
        alignment: Alignment.center,
        child: Icon(Icons.checkroom_outlined, color: v.muted, size: 22),
      );
}

class VestiaTopBar extends StatelessWidget {
  const VestiaTopBar({
    super.key,
    this.title,
    this.subtitle,
    this.showBack = true,
    this.actions,
    this.transparent = false,
  });

  final String? title;
  final String? subtitle;
  final bool showBack;
  final List<Widget>? actions;
  final bool transparent;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: SizedBox(
          height: 44,
          child: Row(
            children: [
              if (showBack)
                _CircleIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: () => Navigator.of(context).maybePop(),
                )
              else
                const SizedBox(width: 40),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null)
                      Text(title!, style: context.txt.titleMedium?.copyWith(letterSpacing: 0.6)),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(subtitle!, style: context.txt.bodySmall),
                      ),
                  ],
                ),
              ),
              ...?actions,
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  double get size => 38;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: v.glass,
          shape: BoxShape.circle,
          border: Border.all(color: v.line),
        ),
        child: Icon(icon, size: 16, color: v.text),
      ),
    );
  }
}

class VestiaPrimaryButton extends StatelessWidget {
  const VestiaPrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.loading = false,
    this.icon,
    this.expand = true,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final IconData? icon;
  final bool expand;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final active = enabled && !loading && onTap != null;
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 1.6, color: v.onAccent),
          )
        else if (icon != null)
          Icon(icon, size: 17, color: v.onAccent),
        if (loading || icon != null) const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: active ? v.onAccent : v.muted,
          ),
        ),
      ],
    );
    return GestureDetector(
      onTap: active ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 48,
        padding: EdgeInsets.symmetric(horizontal: expand ? 18 : 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: active
              ? LinearGradient(
                  colors: [v.accent, Color.lerp(v.accent, Colors.white, 0.18)!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: active ? null : v.glass,
          border: Border.all(color: active ? Colors.transparent : v.line),
          boxShadow: active
              ? [BoxShadow(color: v.accentGlow, blurRadius: 18, offset: const Offset(0, 8))]
              : null,
        ),
        child: content,
      ),
    );
  }
}

class VestiaGhostButton extends StatelessWidget {
  const VestiaGhostButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.expand = true,
  });
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        padding: EdgeInsets.symmetric(horizontal: expand ? 18 : 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: v.lineStrong),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: v.textSoft),
              const SizedBox(width: 8),
            ],
            Text(label, style: TextStyle(fontSize: 13.5, color: v.textSoft, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class VestiaCard extends StatelessWidget {
  const VestiaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 18,
    this.onTap,
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? v.glass,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? v.line),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing, this.padding = const EdgeInsets.fromLTRB(20, 22, 20, 12)});
  final String title;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Container(width: 3, height: 14, decoration: BoxDecoration(color: context.v.accent, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: context.txt.titleMedium?.copyWith(fontSize: 15.5))),
          ?trailing,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message, this.icon = Icons.auto_awesome_outlined, this.action});
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(shape: BoxShape.circle, color: v.glass, border: Border.all(color: v.line)),
              child: Icon(icon, color: v.muted, size: 26),
            ),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: context.txt.bodyMedium?.copyWith(color: v.muted)),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry, this.retryLabel = '重试'});
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.wifi_off_rounded,
      message: message,
      action: onRetry == null
          ? null
          : VestiaGhostButton(label: retryLabel, onTap: onRetry, expand: false),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 1.6, color: v.accent),
          ),
          if (label != null) ...[
            const SizedBox(height: 14),
            Text(label!, style: context.txt.bodySmall),
          ],
        ],
      ),
    );
  }
}

class TierPill extends StatelessWidget {
  const TierPill(this.tier, {super.key, this.compact = false});
  final String tier;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final value = tier.toUpperCase();
    final isPro = value == 'PRO';
    final isPlus = value == 'PLUS';
    final color = isPro ? v.accent : isPlus ? const Color(0xFF8FA9C4) : v.muted;
    return Container(
      height: compact ? 18 : 20,
      padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.55)),
        color: color.withValues(alpha: 0.10),
      ),
      alignment: Alignment.center,
      child: Text(
        value,
        style: TextStyle(
          fontSize: compact ? 8.5 : 9.5,
          height: 1,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: color,
        ),
      ),
    );
  }
}

class IdentityBadges extends StatelessWidget {
  const IdentityBadges({
    super.key,
    required this.level,
    this.titleId,
    required this.tier,
    this.size = 20,
    this.showTier = true,
  });

  final int level;
  final String? titleId;
  final String tier;
  final double size;
  final bool showTier;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(badgeAssetForLevel(level), height: size, width: size, fit: BoxFit.contain),
        if (titleId != null && titleId!.isNotEmpty) ...[
          const SizedBox(width: 4),
          Image.asset(badgeAssetForTitle(titleId), height: size, width: size, fit: BoxFit.contain),
        ],
        if (showTier) ...[
          const SizedBox(width: 6),
          TierPill(tier, compact: size <= 20),
        ],
      ],
    );
  }
}

class PointsPill extends StatelessWidget {
  const PointsPill(this.points, {super.key});
  final int points;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: v.accentSoft,
        border: Border.all(color: v.accentBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.diamond_outlined, size: 11, color: v.accent),
          const SizedBox(width: 4),
          Text('$points', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: v.accent)),
        ],
      ),
    );
  }
}

class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.tabs,
    required this.value,
    required this.onChanged,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  final List<({String key, String label})> tabs;
  final String value;
  final ValueChanged<String> onChanged;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    return Padding(
      padding: padding,
      child: Row(
        children: tabs.map((tab) {
          final active = tab.key == value;
          return Padding(
            padding: const EdgeInsets.only(right: 22),
            child: GestureDetector(
              onTap: () => onChanged(tab.key),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tab.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      color: active ? v.text : v.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: active ? 18 : 0,
                    height: 2,
                    decoration: BoxDecoration(color: v.accent, borderRadius: BorderRadius.circular(2)),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class ChoiceChipRow extends StatelessWidget {
  const ChoiceChipRow({super.key, required this.options, required this.value, required this.onChanged});
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: options.map((option) {
          final active = option == value;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onChanged(option),
              child: Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: active ? v.accentSoft : v.glass,
                  border: Border.all(color: active ? v.accentBorder : v.line),
                ),
                alignment: Alignment.center,
                child: Text(
                  option,
                  style: TextStyle(fontSize: 11.5, height: 1, color: active ? v.accent : v.textSoft),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class VestiaSheet extends StatelessWidget {
  const VestiaSheet({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(20, 10, 20, 20), this.height});
  final Widget child;
  final EdgeInsets padding;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: v.sheet,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: v.lineStrong)),
      ),
      child: Column(
        mainAxisSize: height == null ? MainAxisSize.min : MainAxisSize.max,
        children: [
          const SizedBox(height: 10),
          Container(width: 36, height: 4, decoration: BoxDecoration(color: v.handle, borderRadius: BorderRadius.circular(4))),
          Flexible(child: Padding(padding: padding, child: child)),
        ],
      ),
    );
  }
}

Future<T?> showVestiaSheet<T>(BuildContext context, Widget child, {bool isScrollControlled = true}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (_) => child,
  );
}

/// 展示视频缓存播放器：首帧优先生播，首帧稳定后再低优先级落盘缓存。
class CachedVideoPlayer extends StatefulWidget {
  const CachedVideoPlayer(
    this.url, {
    super.key,
    this.autoPlay = true,
    this.loop = true,
    this.showMuteButton = true,
    this.fit = BoxFit.cover,
    this.posterUrl,
  });

  final String url;
  final bool autoPlay;
  final bool loop;
  final bool showMuteButton;
  final BoxFit fit;

  /// 缓冲期间展示的定妆照/首帧封面，消灭灰屏转圈。
  final String? posterUrl;

  @override
  State<CachedVideoPlayer> createState() => _CachedVideoPlayerState();
}

class _CachedVideoPlayerState extends State<CachedVideoPlayer> {
  VideoPlayerController? _controller;
  bool _muted = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  Future<void> _init() async {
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

    if (cached != null && await _play(VideoPlayerController.file(cached))) {
      return;
    }

    // 首次播放：让网络播放独占带宽，绝不同时 downloadFile 抢同一条链路。
    final network = VideoPlayerController.networkUrl(Uri.parse(url));
    if (await _play(network)) {
      unawaited(_cacheWhenIdle(url, network));
      return;
    }
    if (mounted) setState(() => _failed = true);
  }

  /// 等首帧稳定播放 3 秒后再低优先级异步落盘，供下次本地秒播。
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
      await controller.setVolume(_muted ? 0 : 1);
      if (widget.autoPlay) await controller.play();
      if (!mounted) {
        await controller.dispose();
        return false;
      }
      _controller = controller;
      controller.addListener(_onTick);
      setState(() {});
      return true;
    } catch (_) {
      await controller.dispose();
      return false;
    }
  }

  void _onTick() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    if (controller.value.isInitialized && !controller.value.isBuffering) return;
  }

  @override
  void dispose() {
    _controller?.removeListener(_onTick);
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
          RemoteImage(
            poster,
            fit: widget.fit,
            placeholder: Container(color: v.glass),
          )
        else
          Container(color: v.glass),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SizedBox(
            height: 1.6,
            child: LinearProgressIndicator(
              minHeight: 1.6,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(v.accent.withValues(alpha: 0.65)),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final controller = _controller;
    if (_failed) {
      final hasPoster = (widget.posterUrl ?? '').trim().isNotEmpty;
      if (hasPoster) return _poster(context);
      return Container(
        color: v.glass,
        alignment: Alignment.center,
        child: Icon(Icons.videocam_off_outlined, color: v.muted, size: 26),
      );
    }
    if (controller == null || !controller.value.isInitialized) {
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: KeyedSubtree(key: const ValueKey('poster'), child: _poster(context)),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 380),
          child: FittedBox(
            key: ValueKey('video-${widget.url}'),
            fit: widget.fit,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: controller.value.size.width,
              height: controller.value.size.height,
              child: VideoPlayer(controller),
            ),
          ),
        ),
        if (widget.showMuteButton)
          Positioned(
            right: 10,
            bottom: 10,
            child: GestureDetector(
              onTap: () async {
                setState(() => _muted = !_muted);
                await controller.setVolume(_muted ? 0 : 1);
              },
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: Icon(_muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, size: 14, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}

/// 兼容原有调用点，内部统一走 CachedVideoPlayer。
class NetworkVideo extends StatelessWidget {
  const NetworkVideo(
    this.url, {
    super.key,
    this.autoPlay = true,
    this.loop = true,
    this.showMuteButton = true,
    this.fit = BoxFit.cover,
    this.posterUrl,
  });

  final String url;
  final bool autoPlay;
  final bool loop;
  final bool showMuteButton;
  final BoxFit fit;
  final String? posterUrl;

  @override
  Widget build(BuildContext context) => CachedVideoPlayer(
        url,
        autoPlay: autoPlay,
        loop: loop,
        showMuteButton: showMuteButton,
        fit: fit,
        posterUrl: posterUrl,
      );
}

class GradientText extends StatelessWidget {
  const GradientText(this.text, {super.key, this.style, this.colors, this.textAlign});
  final String text;
  final TextStyle? style;
  final List<Color>? colors;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final palette = colors ?? [v.text, v.accent];
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (rect) => LinearGradient(colors: palette).createShader(rect),
      child: Text(text, style: style, textAlign: textAlign),
    );
  }
}
