import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/alpha_video_player.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class _CanvasItem {
  _CanvasItem({
    required this.id,
    required this.name,
    required this.url,
    this.dx = 0.5,
    this.dy = 0.5,
    this.scale = 1,
    this.rotation = 0,
    this.layer = 1,
  });

  double baseScale = 1;
  double baseRotation = 0;

  final String id;
  final String name;
  final String url;
  int layer = 1;
  double dx;
  double dy;
  double scale;
  double rotation;
  double opacity = 1;
}

class FittingPage extends ConsumerStatefulWidget {
  const FittingPage({super.key, this.initialCanvas = false, this.standalone = false});
  final bool initialCanvas;
  final bool standalone;

  @override
  ConsumerState<FittingPage> createState() => _FittingPageState();
}

class _FittingPageState extends ConsumerState<FittingPage> {
  late bool _canvasMode;
  late bool _immersive;
  final Set<String> _selected = {};
  final List<_CanvasItem> _canvasItems = [];
  String _poseId = '';
  String _moodKey = '';
  bool _busy = false;
  String? _progressLabel;
  String? _stillUrl;
  String? _videoUrl;
  String? _alphaVideoUrl;
  String _outfitId = '';
  String _videoPoseId = '';
  String _pickLayer = '1';
  String _pickSource = 'mine';
  bool _marketRequested = false;
  final Map<String, String> _poseVideos = {};
  List<Map<String, dynamic>> _latestOutfits = const [];

  StreamSubscription<AccelerometerEvent>? _accelerometer;
  DateTime _lastShake = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    // 首次进入默认落在「沉浸展示」，仅在明确从画布入口进入时使用画布模式。
    _canvasMode = widget.initialCanvas;
    _immersive = !_canvasMode;
    final seed = ref.read(fittingSeedProvider);
    _selected.addAll(seed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = ref.read(authProvider);
      ref.read(wardrobeProvider.notifier).load(auth.userId);
      _listenShake();
    });
  }

  @override
  void dispose() {
    _accelerometer?.cancel();
    super.dispose();
  }

  void _listenShake() {
    try {
      _accelerometer = accelerometerEventStream(
        samplingPeriod: SensorInterval.normalInterval,
      ).listen(
        (event) {
          final magnitude = math.sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
          final now = DateTime.now();
          if (magnitude > 23 && now.difference(_lastShake) > const Duration(milliseconds: 1400)) {
            _lastShake = now;
            _shuffleCanvas();
          }
        },
        onError: (_) {},
      );
    } catch (_) {
      // Windows 桌面或无传感器设备静默降级，仍可用按钮摇一摇
    }
  }

  void _shuffleCanvas() {
    if (_canvasItems.isEmpty) return;
    final random = math.Random();
    setState(() {
      for (final item in _canvasItems) {
        item
          ..dx = 0.3 + random.nextDouble() * 0.4
          ..dy = 0.22 + random.nextDouble() * 0.5
          ..scale = 0.65 + random.nextDouble() * 0.6
          ..rotation = (random.nextDouble() - 0.5) * 0.5
          ..opacity = 0.88 + random.nextDouble() * 0.12;
      }
      _canvasItems.shuffle();
    });
    _toast(context.s.t('shakeHint'));
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Map<String, dynamic> _poseById(List<Map<String, dynamic>> poses) {
    if (poses.isEmpty) return <String, dynamic>{};
    if (_poseId.isNotEmpty) {
      for (final pose in poses) {
        if (strOf(pose['id']) == _poseId) return pose;
      }
    }
    for (final pose in poses) {
      if (boolOf(pose['featured_in_quick_bar'])) return pose;
    }
    return poses.first;
  }

  String _poseIdOf(Map<String, dynamic> pose) => strOf(pose['id']);

  /// 切换姿势：优先播放该姿势已生成的视频，否则保留默认动态并轻提示。
  void _selectPose(Map<String, dynamic> pose) {
    final poseId = _poseIdOf(pose);
    final hasOwn = (_poseVideos[poseId] ?? '').isNotEmpty ||
        ((_videoUrl ?? '').isNotEmpty && _videoPoseId == poseId);
    final matched = _matchedOutfitVideo(pose).isNotEmpty;
    setState(() => _poseId = poseId);
    if (!hasOwn && !matched) _toast(context.s.t('poseVideoHint'));
  }

  /// 历史穿搭中与当前姿势匹配的 5s 视频（无匹配返回空串）。
  String _matchedOutfitVideo(Map<String, dynamic> pose) {
    if (_latestOutfits.isEmpty) return '';
    final poseId = _poseIdOf(pose);
    final poseKey = strOf(pose['pose_key']);
    for (final outfit in _latestOutfits) {
      final video = strOf(outfit['video_url']);
      if (video.isEmpty) continue;
      final videoPose = strOf(outfit['video_pose'], strOf(outfit['pose']));
      if (videoPose.isEmpty || videoPose == poseId || videoPose == poseKey) return video;
    }
    return '';
  }

  /// 沉浸展示的默认内容优先级：
  /// 本次生成 → 最近一次历史穿搭（按姿势匹配）→ 分身打底 → 官方 showcase。
  String _immersiveVideo(Map<String, dynamic> pose) {
    final poseId = _poseIdOf(pose);
    final own = _poseVideos[poseId] ?? '';
    if (own.isNotEmpty) return own;
    if ((_videoUrl ?? '').isNotEmpty && (_videoPoseId.isEmpty || _videoPoseId == poseId)) {
      return _videoUrl!;
    }
    final matched = _matchedOutfitVideo(pose);
    if (matched.isNotEmpty) return matched;
    if (_latestOutfits.isNotEmpty) {
      // 该套穿搭其余姿势暂无视频时，预览它的默认动态，避免黑屏。
      final fallback = strOf(_latestOutfits.first['video_url']);
      if (fallback.isNotEmpty) return fallback;
    }
    return '';
  }

  /// 找到与该视频配套的 Packed-Alpha 透明视频（无则为空串）。
  String _alphaFor(String videoUrl, [String showcaseAlpha = '']) {
    if (videoUrl.isEmpty) return '';
    if (videoUrl == (_videoUrl ?? '') && (_alphaVideoUrl ?? '').isNotEmpty) {
      return _alphaVideoUrl!;
    }
    for (final outfit in _latestOutfits) {
      if (strOf(outfit['video_url']) != videoUrl) continue;
      // 优先使用持久化落库的透明成片（回填 / 自动透明化产物）
      final latest = strOf(outfit['latest_alpha_video_url']);
      if (latest.isNotEmpty) return latest;
      if (boolOf(outfit['is_packed_alpha'])) return strOf(outfit['alpha_video_url']);
    }
    return showcaseAlpha;
  }

  /// 透明视频配套的透明底封面（无则返回空串，直接透出主题舞台底色）。
  String _alphaPosterFor(String videoUrl, String showcasePoster) {
    for (final outfit in _latestOutfits) {
      if (strOf(outfit['video_url']) != videoUrl) continue;
      final poster = strOf(outfit['latest_poster_alpha_url']);
      if (poster.isNotEmpty) return poster;
    }
    return showcasePoster;
  }

  /// 沉浸展示封面（定妆照）：本次生成 → 最近穿搭 → 分身打底照。
  String _immersivePoster(Map<String, dynamic>? avatar) {
    if ((_stillUrl ?? '').isNotEmpty) return _stillUrl!;
    if (_latestOutfits.isNotEmpty) {
      final latest = _latestOutfits.first;
      final poster = strOf(
        latest['still_url'],
        strOf(latest['thumb_url'], strOf(latest['render_url'])),
      );
      if (poster.isNotEmpty) return poster;
    }
    if (avatar != null) {
      return strOf(avatar['basewear_url'], strOf(avatar['fullbody_url']));
    }
    return '';
  }

  int _tierRank(String tier) => switch (tier.toLowerCase()) {
        'pro' => 2,
        'plus' => 1,
        _ => 0,
      };

  Future<void> _generate({required bool video}) async {
    final s = context.s;
    final auth = ref.read(authProvider);
    final boot = ref.read(bootstrapProvider).valueOrNull ?? const {};
    final posesPayload = mapOf(boot['poses_payload']);
    final poses = listOfMaps(posesPayload['poses']);
    final pose = _poseById(poses);
    final mood = _moodKey.isEmpty ? strOf((listOfMaps(posesPayload['moods']).firstOrNull ?? {})['key']) : _moodKey;

    final items = _canvasMode
        ? _canvasItems.map((e) => e.id).toList()
        : _selected.toList();

    if (auth.userId.isEmpty) {
      context.go('/login');
      return;
    }
    if (items.isEmpty) {
      _toast(s.t('noGarmentSelected'));
      return;
    }

    setState(() {
      _busy = true;
      _progressLabel = s.t('generating');
      _stillUrl = null;
      _videoUrl = null;
      _alphaVideoUrl = null;
    });
    try {
      final avatarList = ref.read(avatarsProvider).valueOrNull ?? const [];
      if (avatarList.isEmpty) {
        setState(() => _busy = false);
        context.push('/avatar-setup');
        return;
      }
      final avatarId = strOf(avatarList.first['id']);
      final poseId = strOf(pose['id'], strOf(pose['pose_key']));
      final result = await ref.read(apiProvider).tryon(
            avatarId: avatarId,
            garmentIds: items,
            pose: strOf(pose['pose_key'], strOf(pose['id'], 'pose_idle_sway')),
            mood: mood,
          );
      _outfitId = strOf(result['outfit_id']);
      var still = strOf(result['still_url']);
      final jobId = strOf(result['job_id']);
      if (still.isEmpty && jobId.isNotEmpty) {
        still = await _pollJob(jobId, const ['still_url', 'render_url']) ?? '';
      }
      if (!mounted) return;
      setState(() {
        _stillUrl = still.isEmpty ? null : still;
        _progressLabel = null;
      });
      if (video) {
        if (_outfitId.isEmpty) throw ApiException(s.t('operationFailed'));
        final videoResult = await ref.read(apiProvider).createVideo(
              outfitId: _outfitId,
              poseId: poseId,
              mood: mood,
            );
        var url = strOf(videoResult['video_url']);
        final vJob = strOf(videoResult['job_id']);
        if (url.isEmpty && vJob.isNotEmpty) {
          url = await _pollJob(vJob, const ['video_url']) ?? '';
        }
        if (!mounted) return;
        setState(() {
          _videoUrl = url.isEmpty ? null : url;
          _alphaVideoUrl = boolOf(videoResult['is_packed_alpha'])
              ? strOf(videoResult['alpha_video_url'])
              : null;
          _progressLabel = null;
          if (url.isNotEmpty) {
            _videoPoseId = poseId;
            _poseVideos[poseId] = url;
          }
        });
      }
      if (!mounted) return;
      // 生成视频成功后自动切回「沉浸展示」，全屏播放刚刚生成的新穿搭视频。
      if (video && (_videoUrl ?? '').isNotEmpty) {
        setState(() {
          _immersive = true;
          _canvasMode = false;
        });
        ref.read(fittingModeProvider.notifier).state = false;
        ref.invalidate(outfitsProvider(avatarId));
      } else {
        _showResultSheet();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _progressLabel = null;
      });
      _toast(ApiClient.toException(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _pollJob(String jobId, List<String> keys) async {
    final failedText = context.s.t('operationFailed');
    final generatingText = context.s.t('generating');
    for (var index = 0; index < 120; index++) {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      final job = await ref.read(apiProvider).job(jobId);
      final status = strOf(job['status']);
      final progress = intOf(job['progress']);
      if (mounted) {
        setState(() => _progressLabel = '$generatingText $progress%');
      }
      if (status == 'succeeded') {
        final result = mapOf(job['result']);
        for (final key in keys) {
          final value = strOf(result[key]);
          if (value.isNotEmpty) return value;
        }
        return null;
      }
      if (status == 'failed') {
        throw ApiException(strOf(job['error_message'], failedText));
      }
    }
    throw ApiException(failedText);
  }

  void _showResultSheet() {
    showVestiaSheet<void>(
      context,
      VestiaSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _videoUrl != null ? context.s.t('videoReady') : context.s.t('saveLook'),
              style: context.txt.titleLarge,
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: _videoUrl != null
                    ? NetworkVideo(_videoUrl!)
                    : RemoteImage(_stillUrl, placeholder: Container(color: context.v.canvas)),
              ),
            ),
            const SizedBox(height: 16),
            VestiaPrimaryButton(
              label: context.s.t('shareCommunity'),
              onTap: () {
                Navigator.pop(context);
                context.push('/community/publish?outfit=$_outfitId&video=${_videoUrl != null ? '1' : '0'}');
              },
            ),
            const SizedBox(height: 8),
            VestiaGhostButton(
              label: context.s.t('close'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _addCanvasItem(Map<String, dynamic> garment) {
    final id = strOf(garment['id']);
    if (_canvasItems.any((e) => e.id == id)) {
      _toast('${strOf(garment['name'], 'Item')} · ✓');
      return;
    }
    final random = math.Random();
    setState(() {
      _canvasItems.add(_CanvasItem(
        id: id,
        name: strOf(garment['name'], strOf(garment['category'], 'Item')),
        url: strOf(garment['cutout_url'], strOf(garment['studio_url'], strOf(garment['raw_url']))),
        layer: _layerOf(garment),
        dx: 0.36 + random.nextDouble() * 0.28,
        dy: 0.28 + random.nextDouble() * 0.34,
        scale: 0.8 + random.nextDouble() * 0.3,
        rotation: (random.nextDouble() - 0.5) * 0.25,
      ));
    });
  }

  void _openCanvasItemActions(_CanvasItem item) {
    showVestiaSheet<void>(
      context,
      StatefulBuilder(
        builder: (context, setSheetState) {
          final v = context.v;
          final s = context.s;
          return VestiaSheet(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: context.txt.titleMedium),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(s.t('opacity'), style: context.txt.bodySmall?.copyWith(fontSize: 10.5)),
                    Expanded(
                      child: Slider(
                        value: item.opacity,
                        min: 0.2,
                        max: 1,
                        activeColor: v.accent,
                        onChanged: (value) {
                          setSheetState(() => item.opacity = value);
                          setState(() {});
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: VestiaGhostButton(
                        label: s.t('bringFront'),
                        onTap: () {
                          setState(() {
                            _canvasItems.remove(item);
                            _canvasItems.add(item);
                          });
                          Navigator.pop(context);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: VestiaGhostButton(
                        label: s.t('sendBack'),
                        onTap: () {
                          setState(() {
                            _canvasItems.remove(item);
                            _canvasItems.insert(0, item);
                          });
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                VestiaGhostButton(
                  label: s.t('remove'),
                  onTap: () {
                    setState(() => _canvasItems.remove(item));
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final s = context.s;
    final boot = ref.watch(bootstrapProvider).valueOrNull ?? const {};
    final posesPayload = mapOf(boot['poses_payload']);
    final poses = listOfMaps(posesPayload['poses']);
    final moods = listOfMaps(posesPayload['moods']);
    final pose = _poseById(poses);
    if (_moodKey.isEmpty && moods.isNotEmpty) _moodKey = strOf(moods.first['key']);
    final poseGroups = listOfMaps(posesPayload['groups']);
    final auth = ref.watch(authProvider);
    final avatars = ref.watch(avatarsProvider).valueOrNull ?? const [];
    final avatar = avatars.isEmpty ? null : avatars.first;
    final avatarId = avatar == null ? '' : strOf(avatar['id']);
    final latestOutfits = avatarId.isEmpty
        ? const <Map<String, dynamic>>[]
        : (ref.watch(outfitsProvider(avatarId)).valueOrNull ?? const []);
    _latestOutfits = latestOutfits;
    final pricing = mapOf(boot['points_pricing']);
    final stillCost = intOf(pricing['tryon_still']);
    final videoCost = intOf(pricing['video_5s']);
    final showcases = listOfMaps(boot['showcase_videos']);
    final showcase = showcases.isEmpty
        ? <String, dynamic>{}
        : (showcases.firstWhere(
            (item) => strOf(item['pose_key']) == strOf(pose['pose_key']),
            orElse: () => showcases.first,
          ));

    final showcaseVideo = strOf(showcase['video_url']);
    final showcaseAlpha = boolOf(showcase['is_packed_alpha']) ? strOf(showcase['alpha_video_url']) : '';
    final ownedVideo = _immersiveVideo(pose);
    final displayVideo = ownedVideo.isNotEmpty ? ownedVideo : showcaseVideo;
    final displayAlpha = _alphaFor(displayVideo, showcaseAlpha);
    final displayPoster = _immersivePoster(avatar);
    final stagePoster = displayAlpha.isEmpty
        ? displayPoster
        : _alphaPosterFor(displayVideo, strOf(showcase['poster_alpha_url']));
    final avatarUrl = avatar == null ? '' : strOf(avatar['fullbody_url'], strOf(avatar['glb_url']));

    return Scaffold(
      backgroundColor: v.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_immersive)
            _immersiveStage(context, displayVideo, stagePoster, displayAlpha)
          else
            Positioned.fill(
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _canvasPreview(context, avatarUrl),
                        if (_canvasItems.isNotEmpty)
                          Positioned(
                            right: 12,
                            top: MediaQuery.of(context).padding.top + 62,
                            child: Column(
                              children: [
                                _canvasFab(Icons.casino_rounded, _shuffleCanvas),
                                const SizedBox(height: 8),
                                _canvasFab(Icons.delete_outline_rounded, _clearCanvas),
                              ],
                            ),
                          ),
                        if (_canvasItems.isNotEmpty)
                          Positioned(
                            left: 14,
                            bottom: 12,
                            child: _canvasCountPill(context),
                          ),
                      ],
                    ),
                  ),
                  // 底部仅 1 行高定 Dock：选衣 / 姿势 / 试穿生成。
                  _canvasDock(
                    context,
                    pose,
                    poses,
                    poseGroups,
                    moods,
                    stillCost,
                    videoCost,
                    avatar == null,
                  ),
                ],
              ),
            ),
          if (_immersive)
            Positioned(
              right: 10,
              top: MediaQuery.of(context).padding.top + 70,
              bottom: MediaQuery.of(context).padding.bottom + 96,
              child: _poseRail(context, poses, pose, poseGroups, moods),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: _topBar(context, auth, s),
          ),
          if (_busy)
            Positioned.fill(
              child: Container(
                color: v.shadow.withValues(alpha: 0.35),
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
                  decoration: BoxDecoration(
                    color: v.surface.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: v.line),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 1.6, color: v.accent),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _progressLabel ?? s.t('generating'),
                        style: context.txt.bodySmall?.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          // 沉浸展示为极致纯净全屏：不渲染任何底部 Dock。
        ],
      ),
    );
  }

  Widget _canvasFab(IconData icon, VoidCallback onTap) {
    final v = context.v;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: v.glassStrong,
          shape: BoxShape.circle,
          border: Border.all(color: v.line),
          boxShadow: [
            BoxShadow(color: v.shadow.withValues(alpha: 0.16), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 17, color: v.text),
      ),
    );
  }

  Widget _canvasCountPill(BuildContext context) {
    final v = context.v;
    final s = context.s;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: v.glassStrong,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: v.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.layers_rounded, size: 12, color: v.accent),
          const SizedBox(width: 5),
          Text(
            '${s.t('canvasPicked')} ${_canvasItems.length} ${s.t('itemsUnit')}',
            style: TextStyle(fontSize: 10, color: v.textSoft, letterSpacing: 0.4),
          ),
        ],
      ),
    );
  }

  void _clearCanvas() {
    setState(() => _canvasItems.clear());
  }

  /// 底部 1 行高定 Dock：+ 选衣服 / 姿势 / ✨ 试穿生成。
  Widget _canvasDock(
    BuildContext context,
    Map<String, dynamic> pose,
    List<Map<String, dynamic>> poses,
    List<Map<String, dynamic>> groups,
    List<Map<String, dynamic>> moods,
    int stillCost,
    int videoCost,
    bool noAvatar,
  ) {
    final v = context.v;
    final s = context.s;
    final poseName = strOf(pose['name'], s.t('pose'));
    return Container(
      padding: EdgeInsets.fromLTRB(12, 8, 12, 8 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: v.sheet,
        border: Border(top: BorderSide(color: v.line)),
      ),
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            GestureDetector(
              onTap: () => _openGarmentPicker(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11),
                height: 56,
                decoration: BoxDecoration(
                  color: v.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: v.line),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_rounded, size: 17, color: v.text),
                    const SizedBox(height: 1),
                    Text(s.t('dockPick'), style: TextStyle(fontSize: 8.5, color: v.textSoft)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () => _openPoseDrawer(poses, groups, moods),
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: v.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: v.line),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.self_improvement_rounded, size: 15, color: v.accent),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          poseName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: v.text, letterSpacing: 0.3),
                        ),
                      ),
                      Icon(Icons.keyboard_arrow_up_rounded, size: 15, color: v.muted),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: noAvatar
                  ? () => context.push('/avatar-setup')
                  : () => _openGenerateSheet(stillCost, videoCost),
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [v.accent, Color.lerp(v.accent, Colors.black, 0.24)!]),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  '✨ ${s.t('dockGenerate')}',
                  maxLines: 1,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: v.onAccent, letterSpacing: 0.3),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 半屏选衣抽屉：我的衣柜 | 衣柜市场 + L0~L3 分层单品网格。
  void _openGarmentPicker(BuildContext context) {
    if (_pickSource == 'market' && !_marketRequested) {
      _marketRequested = true;
      ref.read(marketProvider.notifier).load();
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (sheetCtx, setSheet) {
          final v = sheetCtx.v;
          final s = sheetCtx.s;
          final wardrobe = ref.read(wardrobeProvider).items;
          final market = ref.read(marketProvider);
          final rows = (_pickSource == 'market' ? market.items : wardrobe)
              .cast<Map<String, dynamic>>();
          final filtered = rows.where((item) {
            if (_pickSource == 'mine') {
              final status = strOf(item['status'], 'ready');
              if (status != 'ready' && status != 'succeeded') return false;
            }
            if (_pickLayer == 'all') return true;
            return _layerOf(item) == intOf(_pickLayer);
          }).toList();
          return VestiaSheet(
            child: SizedBox(
              height: MediaQuery.of(sheetCtx).size.height * 0.56,
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        s.t('selectGarments'),
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: v.text, letterSpacing: 0.4),
                      ),
                      const Spacer(),
                      Text('${_canvasItems.length} ${s.t('items')}',
                          style: TextStyle(fontSize: 10, color: v.textSoft)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      SegmentedTabs(
                        tabs: [
                          (key: 'mine', label: s.t('marketTabMine')),
                          (key: 'market', label: s.t('marketTabMarket')),
                        ],
                        value: _pickSource,
                        padding: EdgeInsets.zero,
                        onChanged: (value) {
                          setSheet(() => _pickSource = value);
                          if (value == 'market' && !_marketRequested) {
                            _marketRequested = true;
                            ref.read(marketProvider.notifier).load();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 28,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final row in const [
                          ['0', 'layerL0'],
                          ['1', 'layerL1'],
                          ['2', 'layerL2'],
                          ['3', 'layerL3'],
                          ['all', 'layerAll'],
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: GestureDetector(
                              onTap: () => setSheet(() => _pickLayer = row[0]),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _pickLayer == row[0] ? v.accentSoft : v.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _pickLayer == row[0] ? v.accentBorder : v.line),
                                ),
                                child: Text(
                                  s.t(row[1]),
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color: _pickLayer == row[0] ? v.accent : v.textSoft,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              _pickSource == 'mine' ? s.t('emptyWardrobe') : s.t('marketEmpty'),
                              style: TextStyle(fontSize: 11, color: v.muted),
                            ),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.only(bottom: 12),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                              childAspectRatio: 0.78,
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              final item = filtered[i];
                              final picked = _canvasItems.any((e) => e.id == strOf(item['id']));
                              return GestureDetector(
                                onTap: () {
                                  _pickFromPanel(item, _pickSource == 'market');
                                  setSheet(() {});
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: v.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: picked ? v.accent : v.line),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      RemoteImage(
                                        strOf(item['cutout_url'], strOf(item['thumb_url'], strOf(item['studio_url']))),
                                        fit: BoxFit.contain,
                                        placeholder: Container(color: v.canvas),
                                      ),
                                      if (picked)
                                        Positioned(
                                          right: 5,
                                          top: 5,
                                          child: Container(
                                            width: 18,
                                            height: 18,
                                            decoration: BoxDecoration(color: v.accent, shape: BoxShape.circle),
                                            child: Icon(Icons.check_rounded, size: 12, color: v.onAccent),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// 生成方式二选一：静态定妆照 / 5s 视频。
  void _openGenerateSheet(int stillCost, int videoCost) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final v = sheetCtx.v;
        final s = sheetCtx.s;
        return VestiaSheet(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('dockGenerate'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: v.text, letterSpacing: 0.4),
                ),
                const SizedBox(height: 12),
                _generateOption(
                  sheetCtx,
                  title: s.t('genStillOption'),
                  subtitle: '$stillCost ${s.t('points')}',
                  icon: Icons.photo_camera_back_rounded,
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _generate(video: false);
                  },
                ),
                const SizedBox(height: 10),
                _generateOption(
                  sheetCtx,
                  title: s.t('genVideoOption'),
                  subtitle: '$videoCost ${s.t('points')}',
                  icon: Icons.movie_filter_rounded,
                  highlight: true,
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _generate(video: true);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _generateOption(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    bool highlight = false,
  }) {
    final v = context.v;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: highlight ? v.accent.withValues(alpha: 0.10) : v.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: highlight ? v.accent : v.line),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: highlight ? v.accent : v.surfaceHi,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 17, color: highlight ? v.onAccent : v.text),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 2, style: TextStyle(fontSize: 12, color: v.text, height: 1.25)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: TextStyle(fontSize: 10, color: v.muted)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 16, color: v.muted),
          ],
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context, AuthState auth, AppStrings s) {
    final v = context.v;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
        child: Row(
          children: [
            if (widget.standalone)
              GestureDetector(
                onTap: () => Navigator.of(context).maybePop(),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: v.glass, shape: BoxShape.circle, border: Border.all(color: v.line)),
                  child: Icon(Icons.arrow_back_ios_new_rounded, size: 15, color: v.text),
                ),
              )
            else
              const SizedBox(width: 4),
            const Spacer(),
            Container(
              height: 34,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: v.glass,
                border: Border.all(color: v.line),
              ),
              child: Row(
                children: [
                  _modeChip(s.t('modeImmersive'), _immersive, () {
                    setState(() {
                      _immersive = true;
                      _canvasMode = false;
                    });
                    ref.read(fittingModeProvider.notifier).state = false;
                  }),
                  _modeChip(s.t('modeCanvas'), !_immersive, () {
                    setState(() {
                      _immersive = false;
                      _canvasMode = true;
                    });
                    ref.read(fittingModeProvider.notifier).state = true;
                  }),
                ],
              ),
            ),
            const Spacer(),
            PointsPill(intOf(auth.growth?['points_balance'])),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }

  Widget _modeChip(String label, bool active, VoidCallback onTap) {
    final v = context.v;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: active ? v.accent : Colors.transparent,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            color: active ? v.onAccent : v.textSoft,
          ),
        ),
      ),
    );
  }

  /// 动态主题舞台：随深浅主题与 5 款强调色实时换肤的秀场背景。
  Widget _themeStage(BuildContext context) {
    final v = context.v;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: v.bg),
        // 强调色径向秀场氛围光
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.28),
              radius: 1.05,
              colors: [v.accent.withValues(alpha: 0.18), v.accent.withValues(alpha: 0)],
              stops: const [0, 1],
            ),
          ),
        ),
        // 人物脚底柔和落地椭圆阴影
        Align(
          alignment: const Alignment(0, 0.82),
          child: FractionallySizedBox(
            widthFactor: 0.52,
            child: Container(
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: v.shadow.withValues(alpha: 0.34),
                    blurRadius: 40,
                    spreadRadius: 10,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _immersiveStage(
    BuildContext context,
    String videoUrl,
    String posterUrl, [
    String alphaUrl = '',
  ]) {
    final v = context.v;
    // Packed-Alpha 透明视频：真透明人像直接融入动态主题舞台
    if (alphaUrl.isNotEmpty) {
      return Stack(
        fit: StackFit.expand,
        children: [
          _themeStage(context),
          Positioned.fill(
            child: AlphaVideoPlayer(
              alphaUrl,
              key: ValueKey(alphaUrl),
              fit: BoxFit.cover,
              posterUrl: posterUrl.isEmpty ? null : posterUrl,
            ),
          ),
        ],
      );
    }
    Widget core;
    if (videoUrl.isNotEmpty) {
      // key 绑定 URL：切换姿势立刻销毁旧控制器并加载新视频。
      core = CachedVideoPlayer(
        videoUrl,
        key: ValueKey(videoUrl),
        showMuteButton: false,
        fit: BoxFit.cover,
        posterUrl: posterUrl.isEmpty ? null : posterUrl,
      );
    } else if (posterUrl.isNotEmpty) {
      core = RemoteImage(posterUrl, fit: BoxFit.cover, placeholder: Container(color: v.canvas));
    } else {
      core = Container(
        color: v.canvas,
        alignment: Alignment.center,
        child: Icon(Icons.accessibility_new_rounded, size: 120, color: v.muted.withValues(alpha: 0.35)),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: core),
        // 顶部羽化：视频与状态栏/顶部 Tab 胶囊自然融合。
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 130,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [v.bg, v.bg.withValues(alpha: 0.55), v.bg.withValues(alpha: 0)],
                  stops: const [0, 0.45, 1],
                ),
              ),
            ),
          ),
        ),
        // 底部羽化：视频与底部 TabBar 之间不再有生硬切割线。
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 170,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [v.bg, v.bg.withValues(alpha: 0.6), v.bg.withValues(alpha: 0)],
                  stops: const [0, 0.4, 1],
                ),
              ),
            ),
          ),
        ),
        // 深色模式暗室聚光灯：中心完全透明，仅四周轻压，保留人物与服装真实色彩。
        if (v.bg.computeLuminance() < 0.4)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.92,
                    colors: [Colors.transparent, v.bg.withValues(alpha: 0.42)],
                    stops: const [0.58, 1],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _poseRail(
    BuildContext context,
    List<Map<String, dynamic>> poses,
    Map<String, dynamic> current,
    List<Map<String, dynamic>> groups,
    List<Map<String, dynamic>> moods,
  ) {
    final v = context.v;
    final s = context.s;
    final featured = poses.where((e) => boolOf(e['featured_in_quick_bar'])).take(3).toList();
    final quick = featured.isEmpty ? poses.take(3).toList() : featured;
    return Container(
      width: 58,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        // 高对比度深色磨砂胶囊：在亮色白棚视频上依旧 100% 清晰。
        color: const Color(0xB8121218),
        borderRadius: BorderRadius.circular(29),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Text(
            s.t('quickPoses'),
            style: TextStyle(fontSize: 7.5, color: Colors.white.withValues(alpha: 0.72), letterSpacing: 0.6),
          ),
          const SizedBox(height: 6),
          ...quick.map((pose) {
            final active = strOf(pose['id']) == strOf(current['id']);
            return GestureDetector(
              onTap: () => _selectPose(pose),
              child: Container(
                width: 42,
                height: 42,
                margin: const EdgeInsets.only(bottom: 7),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? v.accent : Colors.white.withValues(alpha: 0.10),
                  border: Border.all(color: active ? v.accent : Colors.white.withValues(alpha: 0.18)),
                ),
                alignment: Alignment.center,
                child: Text(
                  strOf(pose['glyph'], strOf(pose['name'], '·').characters.first),
                  style: TextStyle(
                    fontSize: 13,
                    color: active ? v.onAccent : Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          GestureDetector(
            onTap: () => _openPoseDrawer(poses, groups, moods),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.grid_view_rounded, size: 14, color: Colors.white.withValues(alpha: 0.9)),
                  const SizedBox(height: 2),
                  Text(s.t('allPoses'), style: TextStyle(fontSize: 6.5, color: Colors.white.withValues(alpha: 0.75))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPoseDrawer(
    List<Map<String, dynamic>> poses,
    List<Map<String, dynamic>> groups,
    List<Map<String, dynamic>> moods,
  ) async {
    final s = context.s;
    var group = groups.isEmpty ? '' : strOf(groups.first['key']);
    await showVestiaSheet<void>(
      context,
      StatefulBuilder(
        builder: (context, setSheetState) {
          final v = context.v;
          final tier = ref.read(authProvider).tier;
          final filtered = poses.where((pose) => group.isEmpty || strOf(pose['group']) == group).toList();
          return VestiaSheet(
            height: MediaQuery.of(context).size.height * 0.72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(s.t('allPoses'), style: context.txt.titleLarge),
                    const Spacer(),
                    Text('${poseListLength(poses)} · 4 ${s.t('mood')}', style: context.txt.bodySmall),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 32,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: groups.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final item = groups[index];
                      final active = group == strOf(item['key']);
                      return GestureDetector(
                        onTap: () => setSheetState(() => group = strOf(item['key'])),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: active ? v.accentSoft : v.glass,
                            border: Border.all(color: active ? v.accentBorder : v.line),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            strOf(item['name'], '—'),
                            style: TextStyle(fontSize: 10.5, color: active ? v.accent : v.textSoft),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.86,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final pose = filtered[index];
                      final active = strOf(pose['id']) == _poseId;
                      final unlocked = _tierRank(tier) >= _tierRank(strOf(pose['required_tier'], 'free'));
                      return GestureDetector(
                        onTap: () {
                          if (!unlocked) {
                            Navigator.pop(context);
                            _toast(s.t('notAllowed'));
                            return;
                          }
                          setState(() {
                            _poseId = strOf(pose['id']);
                          });
                          Navigator.pop(context);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: active ? v.accentSoft : v.glass,
                            border: Border.all(color: active ? v.accentBorder : v.line),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                strOf(pose['glyph'], '·'),
                                style: TextStyle(fontSize: 18, color: active ? v.accent : v.text),
                              ),
                              const SizedBox(height: 5),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(
                                  strOf(pose['name'], 'Pose'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 8, color: active ? v.accent : v.muted),
                                ),
                              ),
                              if (!unlocked)
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Icon(Icons.lock_outline_rounded, size: 9, color: v.muted),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Text(s.t('mood'), style: context.txt.bodySmall?.copyWith(fontSize: 10.5)),
                const SizedBox(height: 8),
                Row(
                  children: moods.map((mood) {
                    final active = strOf(mood['key']) == _moodKey;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _moodKey = strOf(mood['key']));
                          setSheetState(() {});
                        },
                        child: Container(
                          margin: EdgeInsets.only(right: mood == moods.last ? 0 : 8),
                          height: 36,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: active ? v.accentSoft : v.glass,
                            border: Border.all(color: active ? v.accentBorder : v.line),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            strOf(mood['label'], '—'),
                            style: TextStyle(fontSize: 10.5, color: active ? v.accent : v.textSoft),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  int poseListLength(List<Map<String, dynamic>> poses) => poses.length;

  int _layerOf(Map<String, dynamic> item) {
    final raw = item['wear_layer'] ?? item['layer'];
    final value = intOf(raw);
    return value < 0 ? 0 : (value > 3 ? 3 : value);
  }

  Future<void> _pickFromPanel(Map<String, dynamic> item, bool isMarket) async {
    final failureText = context.s.t('operationFailed');
    final id = isMarket ? strOf(item['collected_garment_id']) : strOf(item['id']);
    if (id.isNotEmpty && _canvasItems.any((e) => e.id == id)) {
      setState(() => _canvasItems.removeWhere((e) => e.id == id));
      return;
    }
    if (isMarket) {
      final data = await ref.read(marketProvider.notifier).collect(strOf(item['id']));
      if (data == null) {
        _toast(failureText);
        return;
      }
      _addCanvasItem({
        'id': strOf(data['garment_id']),
        'name': item['name'],
        'category': item['category'],
        'cutout_url': item['cutout_url'],
        'studio_url': item['studio_url'],
        'layer': item['wear_layer'],
      });
      ref.read(wardrobeProvider.notifier).load(ref.read(authProvider).userId, silent: true);
      return;
    }
    _addCanvasItem(item);
  }

  Widget _canvasPreview(BuildContext context, String avatarUrl) {
    final v = context.v;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return Container(
          color: v.canvas,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _CanvasGridPainter(color: v.muted.withValues(alpha: 0.22)),
                ),
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + 66,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    context.s.t('canvasHint'),
                    style: TextStyle(fontSize: 9, color: v.muted.withValues(alpha: 0.8)),
                  ),
                ),
              ),
              ..._canvasItems.map((item) {
                final width = 128 * item.scale;
                return Positioned(
                  left: size.width * item.dx - width / 2,
                  top: size.height * item.dy - width * 0.6,
                  child: GestureDetector(
                    onScaleStart: (_) {
                      item.baseScale = item.scale;
                      item.baseRotation = item.rotation;
                    },
                    onScaleUpdate: (details) {
                      setState(() {
                        item.dx = (item.dx + details.focalPointDelta.dx / size.width).clamp(0.05, 0.95);
                        item.dy = (item.dy + details.focalPointDelta.dy / size.height).clamp(0.10, 0.80);
                        item.scale = (item.baseScale * details.scale).clamp(0.4, 2.6);
                        item.rotation = item.baseRotation + details.rotation;
                      });
                    },
                    onDoubleTap: () => _openCanvasItemActions(item),
                    child: Transform.rotate(
                      angle: item.rotation,
                      child: Opacity(
                        opacity: item.opacity,
                        child: SizedBox(
                          width: width,
                          child: AspectRatio(
                            aspectRatio: 0.9,
                            child: RemoteImage(
                              item.url,
                              fit: BoxFit.contain,
                              placeholder: Container(color: v.canvas),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
              if (_canvasItems.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 120),
                    child: Text(
                      context.s.t('canvasEmpty'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: v.muted),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// 自由画布背景：仅极淡点阵参考线，彻底移除人形参考图。
class _CanvasGridPainter extends CustomPainter {
  _CanvasGridPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const gap = 26.0;
    for (var x = gap; x < size.width; x += gap) {
      for (var y = gap; y < size.height; y += gap) {
        canvas.drawCircle(Offset(x, y), 0.9, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CanvasGridPainter oldDelegate) => oldDelegate.color != color;
}
