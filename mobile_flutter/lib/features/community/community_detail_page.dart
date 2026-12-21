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

class CommunityDetailPage extends ConsumerStatefulWidget {
  const CommunityDetailPage({super.key, required this.postId});
  final String postId;

  @override
  ConsumerState<CommunityDetailPage> createState() => _CommunityDetailPageState();
}

class _CommunityDetailPageState extends ConsumerState<CommunityDetailPage> {
  Map<String, dynamic>? _post;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ref.read(apiProvider).communityPost(widget.postId);
      setState(() => _post = mapOf(data['post'] ?? data));
    } catch (error) {
      setState(() => _error = ApiClient.toException(error).message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final s = context.s;
    final post = _post;
    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(title: s.t('communityTitle')),
            Expanded(
              child: _loading
                  ? const LoadingView()
                  : _error != null
                      ? ErrorState(message: _error!, onRetry: _load, retryLabel: s.t('retry'))
                      : post == null
                          ? EmptyState(message: s.t('empty'))
                          : _content(post),
            ),
            if (post != null && !_loading) _bottomBar(post),
          ],
        ),
      ),
    );
  }

  Widget _content(Map<String, dynamic> post) {
    final v = context.v;
    final s = context.s;
    final author = mapOf(post['author']);
    final hasVideo = boolOf(post['has_video']);
    final videoUrl = strOf(post['video_url']);
    final alphaUrl = boolOf(post['is_packed_alpha']) ? strOf(post['alpha_video_url']) : '';
    final posterAlpha = strOf(post['poster_alpha_url']);
    final coverUrl = strOf(post['cover_url'], strOf(post['still_url']));
    final isCanvas = strOf(post['post_type']) == 'canvas';

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasVideo && alphaUrl.isNotEmpty && !isCanvas)
            AspectRatio(
              aspectRatio: 3 / 4,
              child: AlphaVideoPlayer(
                alphaUrl,
                key: ValueKey(alphaUrl),
                fit: BoxFit.cover,
                posterUrl: posterAlpha.isEmpty ? coverUrl : posterAlpha,
              ),
            )
          else if (hasVideo && videoUrl.isNotEmpty && !isCanvas)
            AspectRatio(aspectRatio: 3 / 4, child: NetworkVideo(videoUrl, showMuteButton: true))
          else
            AspectRatio(
              aspectRatio: 3 / 4,
              child: RemoteImage(coverUrl, placeholder: Container(color: v.canvas)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: v.glass),
                      clipBehavior: Clip.antiAlias,
                      child: RemoteImage(
                        strOf(author['avatar_url']),
                        placeholder: Icon(Icons.person_outline_rounded, size: 16, color: v.muted),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(strOf(author['nickname'], 'VESTIA'), style: context.txt.titleMedium?.copyWith(fontSize: 13)),
                          const SizedBox(height: 4),
                          IdentityBadges(
                            level: intOf(author['display_level'], intOf(author['level'], 1)),
                            titleId: strOf(mapOf(author['equipped_title'])['id']),
                            tier: strOf(author['plan_tier'], 'free'),
                            size: 17,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _more(post),
                      icon: Icon(Icons.more_horiz_rounded, color: v.muted, size: 20),
                    ),
                  ],
                ),
                if (strOf(post['caption']).isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(strOf(post['caption']), style: context.txt.bodyMedium?.copyWith(fontSize: 13.5, height: 1.7, color: v.text)),
                ],
                if (listOfStrings(post['tags']).isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: listOfStrings(post['tags']).map((tag) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: v.accentSoft,
                          border: Border.all(color: v.accentBorder),
                        ),
                        child: Text('#$tag', style: TextStyle(fontSize: 9.5, color: v.accent)),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      '${intOf(post['like_count'])} ${s.t('likes')}',
                      style: context.txt.bodySmall?.copyWith(fontSize: 10.5),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      '${intOf(post['reuse_count'])} reuse',
                      style: context.txt.bodySmall?.copyWith(fontSize: 10.5),
                    ),
                    const Spacer(),
                    Text(
                      timeAgo(DateTime.tryParse(strOf(post['created_at']))),
                      style: context.txt.bodySmall?.copyWith(fontSize: 9.5),
                    ),
                  ],
                ),
                if (strOf(post['post_type']) == 'style_request') ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: v.accentSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: v.accentBorder),
                    ),
                    child: Text(
                      'Style Me · ${s.t('tabStyle')}',
                      style: TextStyle(fontSize: 11, color: v.accent, letterSpacing: 0.4),
                    ),
                  ),
                ],
                ..._garmentSection(post),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 「本套穿搭单品」清单：市场单品支持一键收入衣柜 / 试穿同款。
  List<Widget> _garmentSection(Map<String, dynamic> post) {
    final v = context.v;
    final s = context.s;
    final garments = listOfMaps(post['garments']).isNotEmpty
        ? listOfMaps(post['garments'])
        : listOfMaps(post['outfit_items']);
    if (garments.isEmpty) return const [];
    return [
      const SizedBox(height: 22),
      Text(
        '${s.t('outfitGarments')}（${garments.length} ${s.t('items')}）',
        style: context.txt.titleMedium?.copyWith(fontSize: 14),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 196,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: garments.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final item = garments[index];
            final marketId = strOf(item['market_item_id']);
            final layer = intOf(item['wear_layer'], intOf(item['layer']));
            return Container(
              width: 116,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: v.glass,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: v.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: v.canvas,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: RemoteImage(
                        strOf(
                          item['thumb_url'],
                          strOf(item['cutout_url'], strOf(item['studio_url'], strOf(item['raw_url']))),
                        ),
                        decodeWidth: 260,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    strOf(item['name'], 'Item'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.txt.bodySmall?.copyWith(
                      fontSize: 10,
                      color: v.text,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'L$layer ${strOf(item['category'], '')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.txt.bodySmall?.copyWith(fontSize: 9),
                  ),
                  if (marketId.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () => _collectAndTry(marketId),
                      child: Container(
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: v.accentSoft,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: v.accentBorder),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '+ ${s.t('collectToWardrobe')} / ${s.t('trySameItem')}',
                            style: TextStyle(fontSize: 9.5, color: v.accent),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    ];
  }

  Future<void> _collectAndTry(String marketId) async {
    final s = context.s;
    final data = await ref.read(marketProvider.notifier).collect(marketId);
    if (data == null) {
      _toast(s.t('operationFailed'));
      return;
    }
    final garmentId = strOf(data['garment_id']);
    _toast(boolOf(data['already_collected']) ? s.t('collected') : s.t('collected'));
    if (garmentId.isNotEmpty) {
      ref.read(fittingSeedProvider.notifier).state = {garmentId};
      ref.read(wardrobeProvider.notifier).load(ref.read(authProvider).userId, silent: true);
      if (mounted) context.go('/fitting');
    }
  }

  Widget _bottomBar(Map<String, dynamic> post) {
    final v = context.v;
    final s = context.s;
    final liked = boolOf(post['liked']);
    final canAdopt = boolOf(post['can_adopt']);
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, MediaQuery.of(context).padding.bottom + 10),
      decoration: BoxDecoration(
        color: v.bg,
        border: Border(top: BorderSide(color: v.line)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () async {
              try {
                final data = await ref.read(apiProvider).toggleLike(widget.postId);
                setState(() {
                  _post = {
                    ...post,
                    'liked': boolOf(data['liked']),
                    'like_count': intOf(data['likes']),
                  };
                });
              } catch (error) {
                _toast(ApiClient.toException(error).message);
              }
            },
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: v.glass,
                border: Border.all(color: liked ? v.accentBorder : v.line),
              ),
              child: Icon(
                liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 20,
                color: liked ? v.accent : v.textSoft,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: canAdopt
                ? VestiaPrimaryButton(
                    label: s.t('reuseLook'),
                    icon: Icons.auto_awesome_outlined,
                    onTap: () async {
                      try {
                        await ref.read(apiProvider).adoptPost(widget.postId);
                        _toast(s.t('reuseLook'));
                        await _load();
                      } catch (error) {
                        _toast(ApiClient.toException(error).message);
                      }
                    },
                  )
                : VestiaGhostButton(
                    label: s.t('shareCommunity'),
                    onTap: () => context.push('/community/publish?from=${strOf(post['id'])}'),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _more(Map<String, dynamic> post) async {
    final s = context.s;
    final authorId = strOf(mapOf(post['author'])['id']);
    final isMine = authorId == ref.read(authProvider).userId;
    await showVestiaSheet<void>(
      context,
      VestiaSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.flag_outlined, color: context.v.textSoft, size: 20),
              title: Text(s.t('report'), style: context.txt.bodyMedium?.copyWith(color: context.v.text)),
              onTap: () {
                Navigator.pop(context);
                _report(post);
              },
            ),
            if (!isMine)
              ListTile(
                leading: const Icon(Icons.block_rounded, color: Color(0xFFC2605F), size: 20),
                title: Text(s.t('block'), style: context.txt.bodyMedium?.copyWith(color: const Color(0xFFC2605F))),
                onTap: () async {
                  Navigator.pop(context);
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
                  if (ok == true) {
                    try {
                      final data = await ref.read(apiProvider).blockUser(authorId);
                      _toast(strOf(data['message'], s.t('block')));
                      if (mounted) context.pop();
                    } catch (error) {
                      _toast(ApiClient.toException(error).message);
                    }
                  }
                },
              ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Future<void> _report(Map<String, dynamic> post) async {
    final s = context.s;
    var reason = 'spam';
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
                const SizedBox(height: 16),
                VestiaPrimaryButton(
                  label: s.t('submit'),
                  onTap: () async {
                    Navigator.pop(context);
                    try {
                      final data = await ref.read(apiProvider).reportPost(strOf(post['id']), reason: reason);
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
}
