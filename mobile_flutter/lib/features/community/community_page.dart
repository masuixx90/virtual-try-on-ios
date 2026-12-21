import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/alpha_video_player.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class CommunityPage extends ConsumerStatefulWidget {
  const CommunityPage({super.key});

  @override
  ConsumerState<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends ConsumerState<CommunityPage> {
  final _scroll = ScrollController();
  final _searchCtrl = TextEditingController();
  final Map<String, GlobalKey> _keys = {};
  String? _activeVideo;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(communityProvider.notifier).load();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _pickActiveVideo() {
    if (!mounted) return;
    final height = MediaQuery.of(context).size.height;
    String? bestId;
    var bestDistance = double.infinity;
    for (final entry in _keys.entries) {
      final ctx = entry.value.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final pos = box.localToGlobal(Offset.zero);
      if (pos.dy > height || pos.dy + box.size.height < 0) continue;
      final center = pos.dy + box.size.height / 2;
      final distance = (center - height * 0.45).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        bestId = entry.key;
      }
    }
    if (bestId != _activeVideo) setState(() => _activeVideo = bestId);
  }

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final s = context.s;
    final state = ref.watch(communityProvider);
    final auth = ref.watch(authProvider);
    final boot = ref.watch(bootstrapProvider).valueOrNull ?? const {};
    final notice = mapOf(boot['community_notice']);
    final tabs = [
      (key: 'recommend', label: s.t('tabRecommend')),
      (key: 'latest', label: s.t('tabLatest')),
      (key: 'style_request', label: s.t('tabStyle')),
      (key: 'canvas', label: s.t('tabCanvas')),
    ];

    final items = state.items;
    final left = <int>[];
    final right = <int>[];
    for (var i = 0; i < items.length; i++) {
      (i.isEven ? left : right).add(i);
    }

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 14, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('communityTitle'), style: context.txt.headlineMedium?.copyWith(fontSize: 24)),
                        const SizedBox(height: 4),
                        Text(
                          strOf(notice['text'], '分享穿搭 · 获赞返积分'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.txt.bodySmall?.copyWith(fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _searching = !_searching),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: v.glass, border: Border.all(color: v.line)),
                      child: Icon(Icons.search_rounded, size: 17, color: v.textSoft),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => context.push('/community/publish'),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: v.accent),
                      child: Icon(Icons.add_rounded, size: 20, color: v.onAccent),
                    ),
                  ),
                ],
              ),
            ),
            if (_searching)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                child: TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: s.t('searchPosts'),
                    prefixIcon: Icon(Icons.search_rounded, size: 17, color: v.muted),
                    suffixIcon: IconButton(
                      icon: Icon(Icons.close_rounded, size: 16, color: v.muted),
                      onPressed: () {
                        _searchCtrl.clear();
                        ref.read(communityProvider.notifier).load(keyword: '');
                        setState(() => _searching = false);
                      },
                    ),
                  ),
                  onSubmitted: (value) => ref.read(communityProvider.notifier).load(keyword: value.trim()),
                ),
              ),
            SegmentedTabs(
              tabs: tabs,
              value: state.tab,
              onChanged: (value) => ref.read(communityProvider.notifier).load(tab: value),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: RefreshIndicator(
                color: v.accent,
                onRefresh: () => ref.read(communityProvider.notifier).load(),
                child: NotificationListener<ScrollEndNotification>(
                  onNotification: (_) {
                    _pickActiveVideo();
                    return false;
                  },
                  child: SafeArea(
                    top: false,
                    bottom: false,
                    child: (state.loading && state.items.isEmpty)
                        ? const LoadingView()
                        : (state.error != null && state.items.isEmpty)
                            ? ErrorState(
                                message: state.error!,
                                onRetry: () => ref.read(communityProvider.notifier).load(),
                                retryLabel: s.t('retry'),
                              )
                            : state.items.isEmpty
                                ? EmptyState(
                                    icon: Icons.grid_view_rounded,
                                    message: s.t('noPosts'),
                                    action: VestiaGhostButton(
                                      label: s.t('publish'),
                                      expand: false,
                                      onTap: () => context.push('/community/publish'),
                                    ),
                                  )
                                : SingleChildScrollView(
                                    controller: _scroll,
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 90),
                                    child: Column(
                                      children: [
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Expanded(child: _column(left, items, auth)),
                                            const SizedBox(width: 10),
                                            Expanded(child: _column(right, items, auth)),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        if (state.hasMore)
                                          VestiaGhostButton(
                                            label: s.t('seeAll'),
                                            expand: false,
                                            onTap: () => ref.read(communityProvider.notifier).loadMore(),
                                          )
                                        else
                                          Text('— VESTIA —', style: context.txt.bodySmall?.copyWith(fontSize: 9, letterSpacing: 3)),
                                      ],
                                    ),
                                  ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _column(List<int> indices, List<Map<String, dynamic>> items, AuthState auth) {
    return Column(
      children: indices.map((index) {
        final post = items[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _postCard(post, index, auth),
        );
      }).toList(),
    );
  }

  Widget _postCard(Map<String, dynamic> post, int index, AuthState auth) {
    final v = context.v;
    final id = strOf(post['id']);
    final author = mapOf(post['author']);
    final hasVideo = boolOf(post['has_video']);
    final videoUrl = strOf(post['video_url']);
    final alphaUrl = boolOf(post['is_packed_alpha']) ? strOf(post['alpha_video_url']) : '';
    final posterAlpha = strOf(post['poster_alpha_url']);
    final coverUrl = strOf(post['cover_url'], strOf(post['still_url']));
    final coverThumbUrl = strOf(post['cover_thumb_url'], coverUrl);
    final liked = boolOf(post['liked']);
    final aspect = index % 5 == 0 ? 0.74 : (index % 3 == 0 ? 0.86 : 1.0);
    final level = intOf(author['display_level'], intOf(author['level'], 1));
    final titleId = strOf(mapOf(author['equipped_title'])['id']);
    final tier = strOf(author['plan_tier'], 'free');
    final isMine = strOf(author['id']) == auth.userId;

    final card = Container(
      decoration: BoxDecoration(
        color: v.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: v.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => context.push('/community/post/$id'),
            child: AspectRatio(
              aspectRatio: aspect,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasVideo && _activeVideo == id && alphaUrl.isNotEmpty)
                    AlphaVideoPlayer(
                      alphaUrl,
                      key: ValueKey('card-$alphaUrl'),
                      fit: BoxFit.cover,
                      posterUrl: posterAlpha.isEmpty ? coverThumbUrl : posterAlpha,
                    )
                  else if (hasVideo && _activeVideo == id && videoUrl.isNotEmpty)
                    NetworkVideo(videoUrl, showMuteButton: false)
                  else
                    RemoteImage(coverThumbUrl, placeholder: Container(color: v.canvas)),
                  if (hasVideo && _activeVideo != id)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), shape: BoxShape.circle),
                        child: const Icon(Icons.play_arrow_rounded, size: 15, color: Colors.white),
                      ),
                    ),
                  if (strOf(post['post_type']) == 'canvas')
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text('Canvas', style: TextStyle(fontSize: 7.5, color: v.accent)),
                      ),
                    ),
                  if (strOf(post['post_type']) == 'style_request')
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: v.accent,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text('Style Me', style: TextStyle(fontSize: 7.5, color: v.onAccent, fontWeight: FontWeight.w600)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: v.glass),
                      clipBehavior: Clip.antiAlias,
                      child: RemoteImage(
                        strOf(author['avatar_url']),
                        placeholder: Icon(Icons.person_outline_rounded, size: 11, color: v.muted),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        strOf(author['nickname'], 'VESTIA'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9.5, color: v.textSoft),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _openMore(post, isMine),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Icon(Icons.more_horiz_rounded, size: 15, color: v.muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (strOf(post['caption']).isNotEmpty)
                  Text(
                    strOf(post['caption']),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, height: 1.45, color: v.text),
                  ),
                if (listOfStrings(post['tags']).isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    listOfStrings(post['tags']).take(2).map((e) => '#$e').join(' '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 8.5, color: v.accent),
                  ),
                ],
                const SizedBox(height: 7),
                Row(
                  children: [
                    IdentityBadges(level: level, titleId: titleId, tier: tier, size: 15, showTier: false),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => ref.read(communityProvider.notifier).toggleLike(id),
                      child: Row(
                        children: [
                          Icon(
                            liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            size: 12,
                            color: liked ? v.accent : v.muted,
                          ),
                          const SizedBox(width: 3),
                          Text('${intOf(post['like_count'])}', style: TextStyle(fontSize: 9, color: v.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (hasVideo && videoUrl.isNotEmpty) {
      return KeyedSubtree(
        key: _keys.putIfAbsent(id, () => GlobalKey()),
        child: card,
      );
    }
    return card;
  }

  Future<void> _openMore(Map<String, dynamic> post, bool isMine) async {
    final s = context.s;
    await showVestiaSheet<void>(
      context,
      VestiaSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.flag_outlined, size: 20, color: context.v.textSoft),
              title: Text(s.t('report'), style: context.txt.bodyMedium?.copyWith(color: context.v.text)),
              trailing: const Icon(Icons.chevron_right_rounded, size: 18),
              onTap: () {
                Navigator.pop(context);
                _openReport(post);
              },
            ),
            if (!isMine)
              ListTile(
                leading: Icon(Icons.block_rounded, size: 20, color: const Color(0xFFC2605F)),
                title: Text(s.t('block'), style: context.txt.bodyMedium?.copyWith(color: const Color(0xFFC2605F))),
                onTap: () {
                  Navigator.pop(context);
                  _confirmBlock(post);
                },
              ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Future<void> _openReport(Map<String, dynamic> post) async {
    final s = context.s;
    var reason = 'spam';
    final detail = TextEditingController();
    final reasons = [
      (key: 'spam', label: s.t('reportReasonSpam')),
      (key: 'inappropriate', label: s.t('reportReasonInappropriate')),
      (key: 'privacy', label: s.t('reportReasonPrivacy')),
      (key: 'harassment', label: s.t('reportReasonHarassment')),
      (key: 'other', label: s.t('reportReasonOther')),
    ];
    await showVestiaSheet<void>(
      context,
      StatefulBuilder(
        builder: (context, setSheetState) {
          final v = context.v;
          return VestiaSheet(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('reportTitle'), style: context.txt.titleLarge),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: reasons.map((item) {
                    final active = reason == item.key;
                    return GestureDetector(
                      onTap: () => setSheetState(() => reason = item.key),
                      child: Container(
                        height: 30,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: active ? v.accentSoft : v.glass,
                          border: Border.all(color: active ? v.accentBorder : v.line),
                        ),
                        alignment: Alignment.center,
                        child: Text(item.label, style: TextStyle(fontSize: 11, color: active ? v.accent : v.textSoft)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: detail,
                  maxLines: 2,
                  decoration: InputDecoration(hintText: s.t('reportDetailHint')),
                ),
                const SizedBox(height: 16),
                VestiaPrimaryButton(
                  label: s.t('submit'),
                  onTap: () async {
                    Navigator.pop(context);
                    try {
                      final data = await ref.read(apiProvider).reportPost(
                            strOf(post['id']),
                            reason: reason,
                            detail: detail.text.trim(),
                          );
                      _toast(strOf(data['message'], s.t('report')));
                    } catch (error) {
                      _toast(ApiClient.toException(error).message);
                    }
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmBlock(Map<String, dynamic> post) async {
    final author = mapOf(post['author']);
    final id = strOf(author['id']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.v.surfaceHi,
        content: Text(context.s.t('blockConfirm'), style: context.txt.bodyMedium?.copyWith(height: 1.6)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.s.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(context.s.t('block'))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final data = await ref.read(apiProvider).blockUser(id);
      ref.read(communityProvider.notifier).removePost(strOf(post['id']));
      if (!mounted) return;
      _toast(strOf(data['message'], context.s.t('block')));
    } catch (error) {
      _toast(ApiClient.toException(error).message);
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }
}
