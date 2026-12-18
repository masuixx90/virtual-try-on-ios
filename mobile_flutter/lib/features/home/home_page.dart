import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = context.v;
    final s = context.s;
    final auth = ref.watch(authProvider);
    final bootstrap = ref.watch(bootstrapProvider);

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
              sliver: SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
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
                ),
              ),
            ),
            SliverToBoxAdapter(child: _hero(context, ref, bootstrap)),
            SliverToBoxAdapter(child: _quickActions(context, ref, auth)),
            SliverToBoxAdapter(child: _twinCard(context, ref, auth)),
            SliverToBoxAdapter(child: _latestLooks(context, ref, auth)),
            const SliverToBoxAdapter(child: SizedBox(height: 26)),
          ],
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, WidgetRef ref, AsyncValue<Map<String, dynamic>> bootstrap) {
    final v = context.v;
    final s = context.s;
    final data = bootstrap.valueOrNull;
    final videos = listOfMaps(data?['showcase_videos']);
    final first = videos.isEmpty ? <String, dynamic>{} : videos.first;
    final videoUrl = strOf(first['video_url']);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: AspectRatio(
          aspectRatio: 0.86,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [v.surfaceHi, v.canvas],
                  ),
                ),
              ),
              if (videoUrl.isNotEmpty)
                NetworkVideo(videoUrl, showMuteButton: false)
              else
                Center(
                  child: Icon(Icons.play_circle_outline_rounded, size: 46, color: v.muted),
                ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.center,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black.withValues(alpha: 0.68)],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('homeHeroTitle'),
                      style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w300, color: Colors.white, letterSpacing: 0.6),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.t('homeHeroSub'),
                      style: TextStyle(fontSize: 11.5, color: Colors.white.withValues(alpha: 0.72)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => context.go('/fitting'),
                          child: Container(
                            height: 38,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            decoration: BoxDecoration(
                              color: v.accent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              children: [
                                Text(
                                  s.t('startFitting'),
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: v.onAccent),
                                ),
                                const SizedBox(width: 5),
                                Icon(Icons.arrow_forward_rounded, size: 14, color: v.onAccent),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => context.push('/canvas'),
                          child: Container(
                            height: 38,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                              color: Colors.black.withValues(alpha: 0.18),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              s.t('canvasPlay'),
                              style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickActions(BuildContext context, WidgetRef ref, AuthState auth) {
    final s = context.s;
    final items = [
      (icon: Icons.checkroom_outlined, label: s.t('myWardrobe'), path: '/wardrobe', note: s.t('quotaFree')),
      (icon: Icons.person_outline_rounded, label: s.t('buildAvatar'), path: '/avatar-setup', note: ''),
      (icon: Icons.dashboard_customize_outlined, label: s.t('canvasPlay'), path: '/canvas', note: s.t('shakeHint')),
      (icon: Icons.auto_awesome_outlined, label: s.t('styleMe'), path: '/community/publish?type=style_request', note: ''),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Row(
        children: items.map((item) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: item == items.last ? 0 : 9),
              child: GestureDetector(
                onTap: () => item.path.startsWith('/community') ? context.push(item.path) : context.go(item.path),
                child: VestiaCard(
                  padding: const EdgeInsets.fromLTRB(11, 14, 11, 13),
                  radius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(item.icon, size: 19, color: context.v.accent),
                      const SizedBox(height: 12),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.txt.bodySmall?.copyWith(fontSize: 11, color: context.v.text, fontWeight: FontWeight.w500),
                      ),
                      if (item.note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.txt.bodySmall?.copyWith(fontSize: 8.5),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _twinCard(BuildContext context, WidgetRef ref, AuthState auth) {
    final s = context.s;
    final avatars = ref.watch(avatarsProvider);
    final list = avatars.valueOrNull ?? const [];
    final twin = list.isEmpty ? null : list.first;
    if (!auth.signedIn) return const SizedBox.shrink();
    final ready = twin != null && strOf(twin['status']) == 'succeeded';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: VestiaCard(
        radius: 18,
        onTap: () => context.push('/avatar-setup'),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 62,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: context.v.surfaceHi,
                border: Border.all(color: context.v.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: RemoteImage(
                twin == null ? null : strOf(twin['fullbody_url'], strOf(twin['portrait_url'])),
                fit: BoxFit.cover,
                placeholder: Icon(Icons.accessibility_new_rounded, size: 22, color: context.v.muted),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ready ? s.t('twinReady') : s.t('buildAvatar'),
                    style: context.txt.titleMedium?.copyWith(fontSize: 13.5),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    ready ? 'SMPL-X · 55 joints · ready' : s.t('avatarTips').split('。').first,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.txt.bodySmall?.copyWith(fontSize: 10, height: 1.5),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: context.v.muted),
          ],
        ),
      ),
    );
  }

  Widget _latestLooks(BuildContext context, WidgetRef ref, AuthState auth) {
    final s = context.s;
    final avatars = ref.watch(avatarsProvider).valueOrNull ?? const [];
    final avatarId = avatars.isEmpty ? '' : strOf(avatars.first['id']);
    final outfits = ref.watch(outfitsProvider(avatarId));
    final items = outfits.valueOrNull ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          s.t('latestLooks'),
          trailing: GestureDetector(
            onTap: () => context.push('/history'),
            child: Text(s.t('seeAll'), style: context.txt.bodySmall?.copyWith(color: context.v.accent, fontSize: 10.5)),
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
          SizedBox(
            height: 186,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final outfit = items[index];
                return GestureDetector(
                  onTap: () => context.push('/outfit/${strOf(outfit['id'])}'),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: 128,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          RemoteImage(
                            strOf(outfit['thumb_url'], strOf(outfit['still_url'], strOf(outfit['render_url']))),
                            placeholder: Container(color: context.v.surfaceHi),
                          ),
                          Positioned(
                            left: 8,
                            bottom: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${listOfStrings(outfit['garment_ids']).length} ${s.t('items')}',
                                style: const TextStyle(fontSize: 8.5, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
