import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/alpha_video_player.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = context.v;
    final auth = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: v.bg,
      body: RefreshIndicator(
        color: v.accent,
        onRefresh: () async {
          await ref.read(bootstrapProvider.notifier).refresh();
          await ref.read(authProvider.notifier).refresh();
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverSafeArea(
              bottom: false,
              sliver: SliverToBoxAdapter(child: _topBar(context, auth)),
            ),
            SliverToBoxAdapter(child: _hero(context, ref)),
            SliverToBoxAdapter(child: _quickActions(context, auth)),
            SliverToBoxAdapter(child: _latestLooks(context, ref, auth)),
            const SliverToBoxAdapter(child: SizedBox(height: 26)),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- 顶部栏

  Widget _topBar(BuildContext context, AuthState auth) {
    final v = context.v;
    final s = context.s;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'VESTIA',
                style: TextStyle(
                  fontSize: 19,
                  letterSpacing: 6,
                  fontWeight: FontWeight.w300,
                  color: v.text,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${s.t('homeGreeting')} · ${auth.nickname}',
                style: context.txt.bodySmall?.copyWith(fontSize: 10.5, letterSpacing: 0.4),
              ),
            ],
          ),
          const Spacer(),
          if (auth.signedIn) ...[
            PointsPill(intOf(auth.growth?['points_balance'])),
            const SizedBox(width: 8),
          ],
          TierPill(auth.signedIn ? auth.tier : 'free'),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- 上部双栏：天气 + 纯净视频

  Widget _hero(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: SizedBox(
        height: 268,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Expanded(flex: 11, child: _WeatherCard()),
            const SizedBox(width: 10),
            Expanded(flex: 12, child: _PureVideoCarousel(videos: _showcaseVideos(ref))),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _showcaseVideos(WidgetRef ref) {
    final bootstrap = ref.watch(bootstrapProvider).valueOrNull;
    final videos = listOfMaps(bootstrap?['showcase_videos']);
    return videos
        .where((item) => strOf(item['video_url']).isNotEmpty)
        .take(6)
        .toList();
  }

  // ---------------------------------------------------------------- 2×3 快捷入口

  Widget _quickActions(BuildContext context, AuthState auth) {
    final s = context.s;
    final rows = [
      [
        (icon: Icons.checkroom_rounded, label: s.t('quickStartFitting'), note: s.t('quickStartFittingSub'), path: '/fitting', push: false),
        (icon: Icons.dashboard_customize_rounded, label: s.t('quickCanvas'), note: s.t('quickCanvasSub'), path: '/canvas', push: true),
        (icon: Icons.style_rounded, label: s.t('quickWardrobe'), note: s.t('quickWardrobeSub'), path: '/wardrobe', push: false),
      ],
      [
        (icon: Icons.storefront_rounded, label: s.t('quickMarket'), note: s.t('quickMarketSub'), path: '/wardrobe?tab=market', push: false),
        (icon: Icons.auto_awesome_rounded, label: s.t('quickStyleMe'), note: s.t('quickStyleMeSub'), path: '/community/publish?type=style_request', push: true),
        (icon: Icons.accessibility_new_rounded, label: s.t('quickAvatar'), note: s.t('quickAvatarSub'), path: '/avatar-setup', push: true),
      ],
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        children: [
          for (final row in rows) ...[
            Row(
              children: [
                for (var index = 0; index < row.length; index++) ...[
                  Expanded(
                    child: _QuickCard(
                      icon: row[index].icon,
                      label: row[index].label,
                      note: row[index].note,
                      onTap: () => row[index].push
                          ? context.push(row[index].path)
                          : context.go(row[index].path),
                    ),
                  ),
                  if (index != row.length - 1) const SizedBox(width: 10),
                ],
              ],
            ),
            if (row != rows.last) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- 历史穿搭（仅前 3 套）

  Widget _latestLooks(BuildContext context, WidgetRef ref, AuthState auth) {
    final s = context.s;
    final avatars = ref.watch(avatarsProvider).valueOrNull ?? const [];
    final avatarId = avatars.isEmpty ? '' : strOf(avatars.first['id']);
    final outfits = ref.watch(outfitsProvider(avatarId));
    final items = (outfits.valueOrNull ?? const []).take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          s.t('latestLooks'),
          trailing: GestureDetector(
            onTap: () => context.push('/history'),
            child: Row(
              children: [
                Text(
                  s.t('seeAll'),
                  style: context.txt.bodySmall?.copyWith(color: context.v.accent, fontSize: 10.5),
                ),
                Icon(Icons.chevron_right_rounded, size: 15, color: context.v.accent),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: VestiaCard(
              radius: 16,
              padding: const EdgeInsets.all(20),
              child: Text(s.t('noLooks'), style: context.txt.bodySmall?.copyWith(height: 1.6)),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                for (var index = 0; index < items.length; index++) ...[
                  Expanded(child: _LookCard(outfit: items[index])),
                  if (index != items.length - 1) const SizedBox(width: 10),
                ],
                // 不足 3 套时占位，保证卡片宽度一致。
                for (var index = items.length; index < 3; index++) ...[
                  const Spacer(),
                  if (index != 2) const SizedBox(width: 10),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- 快捷卡片

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.label,
    required this.note,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 92,
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
        decoration: BoxDecoration(
          color: v.glass,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: v.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 19, color: v.accent),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                style: context.txt.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: v.text,
                ),
              ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                note,
                maxLines: 1,
                style: context.txt.bodySmall?.copyWith(fontSize: 9, color: v.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- 天气推荐占位卡

class _WeatherCard extends ConsumerWidget {
  const _WeatherCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final weather = ref.watch(weatherProvider);

    return VestiaCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
      child: weather.when(
        loading: () => Center(child: LoadingView(label: s.t('loading'))),
        error: (_, _) => _body(context, s.t('weatherTitle'), s.t('weatherPlaceholder'), '22°', '多云'),
        data: (data) {
          final info = mapOf(data['weather']);
          final rec = mapOf(data['recommendation']);
          final temp = intOf(info['temperature_c'], 22);
          final city = strOf(mapOf(data['location'])['city'], '香港');
          final tags = listOfStrings(rec['tags']).take(2).join(' · ');
          return _body(
            context,
            strOf(rec['title'], s.t('weatherTitle')),
            tags.isEmpty ? s.t('weatherPlaceholder') : tags,
            '$temp°',
            '${strOf(info['condition'], '多云')} · $city',
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, String title, String subtitle, String temp, String condition) {
    final v = context.v;
    final s = context.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.wb_cloudy_outlined, size: 15, color: v.accent),
            const SizedBox(width: 6),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  s.t('weatherTitle'),
                  style: context.txt.bodySmall?.copyWith(fontSize: 9.5, letterSpacing: 0.6, color: v.textSoft),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(temp, style: TextStyle(fontSize: 34, height: 1, fontWeight: FontWeight.w300, color: v.text)),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(condition, style: context.txt.bodySmall?.copyWith(fontSize: 10, color: v.muted)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.txt.titleMedium?.copyWith(fontSize: 13.5, height: 1.35),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.txt.bodySmall?.copyWith(fontSize: 9.5, height: 1.5),
          ),
        ),
        GestureDetector(
          onTap: () => context.go('/fitting'),
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: v.accentSoft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: v.accentBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      s.t('tryRecommendation'),
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: v.accent),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward_rounded, size: 13, color: v.accent),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- 纯净多视频无缝轮播

class _PureVideoCarousel extends StatefulWidget {
  const _PureVideoCarousel({required this.videos});

  final List<Map<String, dynamic>> videos;

  @override
  State<_PureVideoCarousel> createState() => _PureVideoCarouselState();
}

class _PureVideoCarouselState extends State<_PureVideoCarousel> {
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void didUpdateWidget(covariant _PureVideoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videos.length != widget.videos.length) {
      _index = 0;
      _restartTimer();
    }
  }

  void _restartTimer() {
    _timer?.cancel();
    if (widget.videos.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % widget.videos.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final videos = widget.videos;
    final current = videos.isEmpty ? const <String, dynamic>{} : videos[_index];
    final url = strOf(current['video_url']);
    final alphaUrl = boolOf(current['is_packed_alpha'])
        ? strOf(current['alpha_video_url'])
        : '';
    final poster = strOf(
      current['cover_url'],
      strOf(current['still_url'], strOf(current['poster_url'])),
    );
    final posterAlpha = strOf(current['poster_alpha_url']);
    final alphaPoster = posterAlpha.isNotEmpty ? posterAlpha : poster;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        color: alphaUrl.isNotEmpty ? v.bg : v.canvas,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              child: url.isEmpty && alphaUrl.isEmpty
                  ? Container(
                      key: const ValueKey('empty'),
                      color: v.canvas,
                      alignment: Alignment.center,
                      child: Icon(Icons.play_circle_outline_rounded, size: 40, color: v.muted),
                    )
                  : alphaUrl.isNotEmpty
                      ? AlphaVideoPlayer(
                          alphaUrl,
                          key: ValueKey(alphaUrl),
                          fit: BoxFit.cover,
                          posterUrl: alphaPoster.isEmpty ? null : alphaPoster,
                        )
                      : CachedVideoPlayer(
                          url,
                          key: ValueKey(url),
                          showMuteButton: false,
                          fit: BoxFit.cover,
                          posterUrl: poster.isEmpty ? null : poster,
                        ),
            ),
            // 纯净展示：仅底部细条指示，无任何文字遮挡。
            if (videos.length > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: 8,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var index = 0; index < videos.length; index++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: index == _index ? 12 : 4,
                        height: 3,
                        decoration: BoxDecoration(
                          color: index == _index
                              ? Colors.white.withValues(alpha: 0.9)
                              : Colors.white.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- 历史穿搭卡片

class _LookCard extends StatelessWidget {
  const _LookCard({required this.outfit});

  final Map<String, dynamic> outfit;

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    return GestureDetector(
      onTap: () => context.push('/outfit/${strOf(outfit['id'])}'),
      child: AspectRatio(
        aspectRatio: 0.74,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              RemoteImage(
                strOf(outfit['thumb_url'], strOf(outfit['still_url'], strOf(outfit['render_url']))),
                placeholder: Container(color: v.surfaceHi),
              ),
              if (strOf(outfit['video_url']).isNotEmpty)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Icon(Icons.play_arrow_rounded, size: 11, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
