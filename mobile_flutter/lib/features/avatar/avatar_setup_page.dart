import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class AvatarSetupPage extends ConsumerStatefulWidget {
  const AvatarSetupPage({super.key});

  @override
  ConsumerState<AvatarSetupPage> createState() => _AvatarSetupPageState();
}

class _AvatarSetupPageState extends ConsumerState<AvatarSetupPage> {
  final _picker = ImagePicker();
  final List<File?> _files = [null, null];
  bool _busy = false;
  double _progress = 0;
  Map<String, dynamic>? _avatar;
  String? _error;

  Future<void> _pick(int index) async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (file == null) return;
    setState(() => _files[index] = File(file.path));
  }

  Future<void> _create() async {
    final s = context.s;
    final fullbody = _files[0];
    final portrait = _files[1];
    if (fullbody == null || portrait == null) {
      _toast(s.t('upload'));
      return;
    }
    setState(() {
      _busy = true;
      _progress = 0;
      _error = null;
    });
    try {
      final result = await ref.read(apiProvider).uploadAvatarPair(
            fullbody: fullbody,
            portrait: portrait,
            userId: ref.read(authProvider).userId,
          );
      final avatarId = strOf(result['id']);
      setState(() {
        _avatar = result;
        _progress = 10;
      });
      for (var i = 0; i < 200; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 2000));
        final list = await ref.read(apiProvider).avatars(ref.read(authProvider).userId);
        final current = list.where((e) => strOf(e['id']) == avatarId).toList();
        if (current.isEmpty) continue;
        final avatar = current.first;
        final status = strOf(avatar['status']);
        if (!mounted) return;
        setState(() {
          _avatar = avatar;
          _progress = intOf(avatar['progress'], _progress.toInt()).toDouble();
        });
        if (status == 'succeeded' || status == 'ready') {
          setState(() => _progress = 100);
          ref.invalidate(avatarsProvider);
          _toast(s.t('twinReady'));
          return;
        }
        if (status == 'failed') {
          throw ApiException(strOf(avatar['error_message'], s.t('operationFailed')));
        }
      }
      throw ApiException(s.t('operationFailed'));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = ApiClient.toException(error).message);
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
    final avatar = _avatar;
    final ready = avatar != null && ['succeeded', 'ready'].contains(strOf(avatar['status']));
    final labels = [s.t('avatarFullbodySlot'), s.t('avatarPortraitSlot')];
    final hints = [s.t('avatarFullbodyHint'), s.t('avatarPortraitHint')];

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(title: s.t('avatarTitle')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: v.accentSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: v.accentBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, size: 16, color: v.accent),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            s.t('avatarWearTip'),
                            style: context.txt.bodySmall?.copyWith(
                              height: 1.7,
                              fontSize: 11,
                              color: v.textSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (ready)
                    VestiaCard(
                      radius: 18,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          AspectRatio(
                            aspectRatio: 3 / 4,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: RemoteImage(
                                strOf(avatar['portrait_url'], strOf(avatar['fullbody_url'])),
                                fit: BoxFit.cover,
                                placeholder: Container(color: v.canvas),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: VestiaGhostButton(
                                  label: s.t('retry'),
                                  onTap: () {
                                    setState(() {
                                      _avatar = null;
                                      _progress = 0;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: VestiaPrimaryButton(
                                  label: s.t('done'),
                                  onTap: () => context.go('/fitting'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else ...[
                    Row(
                      children: List.generate(2, (index) {
                        final file = _files[index];
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: index == 1 ? 0 : 10),
                            child: GestureDetector(
                              onTap: _busy ? null : () => _pick(index),
                              child: AspectRatio(
                                aspectRatio: 0.72,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    color: v.surface,
                                    border: Border.all(color: file == null ? v.line : v.accentBorder),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: file == null
                                      ? Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.add_a_photo_outlined, size: 20, color: v.muted),
                                            const SizedBox(height: 7),
                                            Text(labels[index], style: TextStyle(fontSize: 10, color: v.muted)),
                                            const SizedBox(height: 3),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 8),
                                              child: Text(
                                                hints[index],
                                                textAlign: TextAlign.center,
                                                maxLines: 2,
                                                style: TextStyle(fontSize: 8, color: v.muted),
                                              ),
                                            ),
                                          ],
                                        )
                                      : Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            Image.file(file, fit: BoxFit.cover),
                                            Positioned(
                                              left: 0,
                                              right: 0,
                                              bottom: 0,
                                              child: Container(
                                                color: Colors.black.withValues(alpha: 0.45),
                                                padding: const EdgeInsets.symmetric(vertical: 4),
                                                child: Text(
                                                  labels[index],
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(fontSize: 9, color: Colors.white),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    if (_busy) ...[
                      const SizedBox(height: 22),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: _progress <= 0 ? null : (_progress / 100).clamp(0, 1),
                          minHeight: 4,
                          backgroundColor: v.progressTrack,
                          color: v.accent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${s.t('generating')} ${_progress.toInt()}%',
                        style: context.txt.bodySmall?.copyWith(fontSize: 10),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(_error!, style: TextStyle(fontSize: 11, color: const Color(0xFFC2605F))),
                    ],
                    const SizedBox(height: 24),
                    VestiaPrimaryButton(
                      label: s.t('createTwin'),
                      loading: _busy,
                      onTap: _create,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'SMPL-X · 55 joints · Beta shape fitting',
                      textAlign: TextAlign.center,
                      style: context.txt.bodySmall?.copyWith(fontSize: 9, letterSpacing: 0.6),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
