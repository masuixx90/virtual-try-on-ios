import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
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
      final userId = ref.read(authProvider).userId;
      final avatars = await api.avatars(userId);
      final lists = await Future.wait(
        avatars.map((avatar) => api.outfits(avatarId: strOf(avatar['id']))),
      );
      final outfits = lists.expand((e) => e).toList();
      final outfit = outfits.where((e) => strOf(e['id']) == widget.outfitId).toList();
      final ids = outfit.isEmpty ? <String>[] : listOfStrings(outfit.first['garment_ids']);
      final wardrobe = await api.garments(userId);
      setState(() {
        _outfit = outfit.isEmpty ? null : outfit.first;
        _garments = wardrobe.where((item) => ids.contains(strOf(item['id']))).toList();
        _loading = false;
      });
    } catch (error) {
      setState(() {
        _error = ApiClient.toException(error).message;
        _loading = false;
      });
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
    final stillUrl = outfit == null ? '' : strOf(outfit['still_url'], strOf(outfit['render_url']));

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(title: s.t('outfitDetail')),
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
                                    child: videoUrl.isNotEmpty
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
                                Text(s.t('items'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                                const SizedBox(height: 10),
                                if (_garments.isEmpty)
                                  Text('—', style: context.txt.bodySmall)
                                else
                                  ..._garments.map((item) {
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: v.glass,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: v.line),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 46,
                                            height: 56,
                                            decoration: BoxDecoration(
                                              color: v.canvas,
                                              borderRadius: BorderRadius.circular(9),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: RemoteImage(
                                              strOf(item['thumb_url'], strOf(item['cutout_url'], strOf(item['studio_url'], strOf(item['raw_url'])))),
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                          const SizedBox(width: 11),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(strOf(item['name'], 'Item'), style: context.txt.titleMedium?.copyWith(fontSize: 12)),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${strOf(item['category'], '—')} · L${intOf(item['layer'])}',
                                                  style: context.txt.bodySmall?.copyWith(fontSize: 9.5),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                              ],
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
