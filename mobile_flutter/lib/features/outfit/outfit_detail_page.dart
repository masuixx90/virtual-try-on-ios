import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config.dart';
import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/alpha_video_player.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class OutfitDetailPage extends ConsumerStatefulWidget {
  const OutfitDetailPage({super.key, required this.outfitId});
  final String outfitId;

  @override
  ConsumerState<OutfitDetailPage> createState() => _OutfitDetailPageState();
}

class _OutfitDetailPageState extends ConsumerState<OutfitDetailPage> {
  Map<String, dynamic>? _outfit;
  List<Map<String, dynamic>> _garments = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = ref.read(apiProvider);
      final data = await api.lookDetail(widget.outfitId);
      final garments = listOfMaps(data['garments']);
      setState(() {
        _outfit = data;
        _garments = garments.isNotEmpty ? garments : listOfMaps(data['outfit_items']);
        _loading = false;
      });
    } catch (error) {
      // 详情接口异常时退回本地穿搭列表查询，避免整页不可用。
      try {
        final api = ref.read(apiProvider);
        final userId = ref.read(authProvider).userId;
        final avatars = await api.avatars(userId);
        final lists = await Future.wait(
          avatars.map((avatar) => api.outfits(avatarId: strOf(avatar['id']))),
        );
        final outfits = lists.expand((e) => e).toList();
        final matched = outfits.where((e) => strOf(e['id']) == widget.outfitId).toList();
        final ids = matched.isEmpty ? <String>[] : listOfStrings(matched.first['garment_ids']);
        final wardrobe = await api.garments(userId);
        setState(() {
          _outfit = matched.isEmpty ? null : matched.first;
          _garments = wardrobe.where((item) => ids.contains(strOf(item['id']))).toList();
          _loading = false;
        });
      } catch (inner) {
        setState(() {
          _error = ApiClient.toException(inner).message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _generateVideo() async {
    final s = context.s;
    final outfit = _outfit;
    if (outfit == null) return;
    setState(() => _busy = true);
    try {
      final result = await ref.read(apiProvider).createVideo(
            outfitId: widget.outfitId,
            poseId: strOf(outfit['pose_id'], 'pose_idle_sway'),
            mood: strOf(outfit['mood'], 'mood_calm_confident'),
          );
      var url = strOf(result['video_url']);
      final jobId = strOf(result['job_id']);
      if (url.isEmpty && jobId.isNotEmpty) {
        for (var i = 0; i < 120; i++) {
          await Future<void>.delayed(const Duration(seconds: 2));
          final job = await ref.read(apiProvider).job(jobId);
          final status = strOf(job['status']);
          if (status == 'succeeded') {
            url = strOf(mapOf(job['result'])['video_url']);
            break;
          }
          if (status == 'failed') {
            throw ApiException(strOf(job['error_message'], s.t('operationFailed')));
          }
        }
      }
      await _load();
      if (url.isNotEmpty) _toast(s.t('videoReady'));
    } catch (error) {
      _toast(ApiClient.toException(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 保存到相册 / 分享外部：只导出正常单画面成片，绝不导出左右拼接的 alpha 视频。
  Future<void> _exportVideo() async {
    final outfit = _outfit;
    if (outfit == null) return;
    final s = context.s;
    final taskId = strOf(outfit['task_id']);
    final rawUrl = strOf(outfit['raw_video_url'], strOf(outfit['video_url']));
    final theme = Theme.of(context).brightness == Brightness.dark ? 'dark' : 'light';
    try {
      String target = '';
      if (taskId.isNotEmpty) {
        final data = await ref.read(apiProvider).videoExport(taskId, theme: theme);
        target = strOf(data['export_url']);
      }
      if (target.isEmpty) target = rawUrl;
      final url = AppConfig.mediaUrl(target);
      if (url.isEmpty) {
        _toast(s.t('operationFailed'));
        return;
      }
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok) _toast(s.t('operationFailed'));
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

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final s = context.s;
    final outfit = _outfit;
    final videoUrl = outfit == null ? '' : strOf(outfit['video_url']);
    final alphaUrl = outfit == null ? '' : strOf(outfit['latest_alpha_video_url']);
    final posterAlpha = outfit == null ? '' : strOf(outfit['latest_poster_alpha_url']);
    final stillUrl = outfit == null ? '' : strOf(outfit['still_url'], strOf(outfit['render_url']));

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(
              title: s.t('outfitDetail'),
              actions: [
                IconButton(
                  onPressed: outfit == null ? null : _exportVideo,
                  tooltip: s.t('exportVideo'),
                  icon: Icon(Icons.ios_share_rounded, size: 19, color: v.text),
                ),
              ],
            ),
            Expanded(
              child: _loading
                  ? const LoadingView()
                  : _error != null
                      ? ErrorState(message: _error!, onRetry: _load, retryLabel: s.t('retry'))
                      : outfit == null
                          ? EmptyState(message: s.t('noHistory'))
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: AspectRatio(
                                    aspectRatio: 3 / 4,
                                    child: alphaUrl.isNotEmpty
                                        ? Container(
                                            decoration: BoxDecoration(
                                              gradient: RadialGradient(
                                                center: const Alignment(0, 0.55),
                                                radius: 1.1,
                                                colors: [v.accentSoft, v.bg],
                                              ),
                                            ),
                                            child: AlphaVideoPlayer(
                                              alphaUrl,
                                              key: ValueKey(alphaUrl),
                                              fit: BoxFit.contain,
                                              posterUrl: posterAlpha,
                                            ),
                                          )
                                        : videoUrl.isNotEmpty
                                            ? NetworkVideo(videoUrl)
                                            : RemoteImage(stillUrl, placeholder: Container(color: v.canvas)),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    Expanded(
                                      child: VestiaPrimaryButton(
                                        label: s.t('shareCommunity'),
                                        icon: Icons.ios_share_rounded,
                                        onTap: () => context.push('/community/publish?outfit=${strOf(outfit['id'])}'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: VestiaGhostButton(
                                        label: videoUrl.isEmpty ? '5s' : s.t('videoReady'),
                                        icon: Icons.videocam_outlined,
                                        onTap: _busy ? null : _generateVideo,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 22),
                                Row(
                                  children: [
                                    Text(
                                      '${s.t('outfitGarments')}（${_garments.length} ${s.t('items')}）',
                                      style: context.txt.titleMedium?.copyWith(fontSize: 14),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                if (_garments.isEmpty)
                                  Text('—', style: context.txt.bodySmall)
                                else
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: v.glass,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: v.line),
                                    ),
                                    child: SizedBox(
                                      height: 148,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: _garments.length,
                                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                                        itemBuilder: (context, index) {
                                          final item = _garments[index];
                                          final layer = intOf(item['wear_layer'], intOf(item['layer']));
                                          return SizedBox(
                                            width: 92,
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Container(
                                                    width: 92,
                                                    decoration: BoxDecoration(
                                                      color: v.canvas,
                                                      borderRadius: BorderRadius.circular(10),
                                                    ),
                                                    clipBehavior: Clip.antiAlias,
                                                    child: RemoteImage(
                                                      strOf(
                                                        item['thumb_url'],
                                                        strOf(
                                                          item['cutout_url'],
                                                          strOf(item['studio_url'], strOf(item['raw_url'])),
                                                        ),
                                                      ),
                                                      decodeWidth: 220,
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
                                              ],
                                            ),
                                          );
                                        },
                                      ),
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
