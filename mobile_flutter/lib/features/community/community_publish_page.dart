import 'dart:convert';
import 'dart:typed_data';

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

class CommunityPublishPage extends ConsumerStatefulWidget {
  const CommunityPublishPage({super.key, this.initialType = 'look'});
  final String initialType;

  @override
  ConsumerState<CommunityPublishPage> createState() => _CommunityPublishPageState();
}

class _CommunityPublishPageState extends ConsumerState<CommunityPublishPage> {
  final _caption = TextEditingController();
  final _picker = ImagePicker();
  List<Map<String, dynamic>> _outfits = const [];
  Map<String, dynamic>? _selected;
  late String _type;
  bool _allowReuse = true;
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  Uint8List? _canvasBytes;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _load();
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final avatars = await ref.read(apiProvider).avatars(ref.read(authProvider).userId);
      final avatarId = avatars.isEmpty ? '' : strOf(avatars.first['id']);
      final outfits = await ref.read(apiProvider).outfits(avatarId: avatarId);
      setState(() {
        _outfits = outfits;
        _selected = outfits.isEmpty ? null : outfits.first;
        _loading = false;
      });
    } catch (error) {
      setState(() {
        _error = ApiClient.toException(error).message;
        _loading = false;
      });
    }
  }

  Future<void> _pickCanvasCover() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 78);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() => _canvasBytes = bytes);
  }

  Future<void> _submit() async {
    final s = context.s;
    if (_type == 'look' && _selected == null) {
      _toast(s.t('selectLook'));
      return;
    }
    if (_type == 'video' && _selected == null) {
      _toast(s.t('selectLook'));
      return;
    }
    if (_type == 'style_request' && _caption.text.trim().isEmpty) {
      _toast(s.t('captionHint'));
      return;
    }
    setState(() => _submitting = true);
    try {
      String cover = '';
      if (_canvasBytes != null) {
        cover = 'data:image/png;base64,${base64Encode(_canvasBytes!)}';
      } else if (_selected != null) {
        cover = strOf(_selected!['still_url'], strOf(_selected!['render_url']));
      }
      final data = await ref.read(apiProvider).createPost({
        'post_type': _type,
        'look_id': _selected == null ? null : strOf(_selected!['id']),
        'caption': _caption.text.trim(),
        'allow_reuse': _allowReuse,
        if (cover.isNotEmpty) 'cover_url': cover,
      });
      ref.invalidate(communityProvider);
      if (!mounted) return;
      _toast(strOf(data['message'], s.t('postOk')));
      context.pop();
    } catch (error) {
      _toast(ApiClient.toException(error).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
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
    final s = context.s;
    final v = context.v;
    final types = [
      (key: 'look', label: s.t('postTypeLook')),
      (key: 'video', label: s.t('postTypeVideo')),
      (key: 'canvas', label: s.t('postTypeCanvas')),
      (key: 'style_request', label: s.t('postTypeStyle')),
    ];

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(title: s.t('publish')),
            Expanded(
              child: _loading
                  ? const LoadingView()
                  : _error != null
                      ? ErrorState(message: _error!, onRetry: _load, retryLabel: s.t('retry'))
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.t('selectLook'), style: context.txt.bodySmall?.copyWith(fontSize: 10.5)),
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 132,
                                child: _outfits.isEmpty
                                    ? Container(
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: v.line),
                                        ),
                                        child: Text(s.t('noHistory'), style: context.txt.bodySmall),
                                      )
                                    : ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: _outfits.length,
                                        separatorBuilder: (_, _) => const SizedBox(width: 9),
                                        itemBuilder: (context, index) {
                                          final outfit = _outfits[index];
                                          final active = _selected != null && strOf(_selected!['id']) == strOf(outfit['id']);
                                          return GestureDetector(
                                            onTap: () => setState(() => _selected = outfit),
                                            child: Container(
                                              width: 96,
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: active ? v.accent : v.line, width: active ? 1.6 : 1),
                                              ),
                                              clipBehavior: Clip.antiAlias,
                                              child: RemoteImage(
                                                strOf(outfit['still_url'], strOf(outfit['render_url'])),
                                                placeholder: Container(color: v.canvas),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                              ),
                              const SizedBox(height: 18),
                              Text(s.t('publish'), style: context.txt.bodySmall?.copyWith(fontSize: 10.5)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: types.map((item) {
                                  final disabled = item.key == 'video' &&
                                      (_selected == null || strOf(_selected!['video_url']).isEmpty);
                                  final active = _type == item.key;
                                  return GestureDetector(
                                    onTap: disabled ? null : () => setState(() => _type = item.key),
                                    child: Container(
                                      height: 32,
                                      padding: const EdgeInsets.symmetric(horizontal: 13),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(9),
                                        color: active ? v.accentSoft : v.glass,
                                        border: Border.all(color: active ? v.accentBorder : v.line),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        item.label,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: disabled
                                              ? v.muted.withValues(alpha: 0.5)
                                              : active
                                                  ? v.accent
                                                  : v.textSoft,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              if (_type == 'canvas') ...[
                                const SizedBox(height: 16),
                                GestureDetector(
                                  onTap: _pickCanvasCover,
                                  child: Container(
                                    height: 150,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      color: v.canvas,
                                      border: Border.all(color: v.line),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: _canvasBytes != null
                                        ? Image.memory(_canvasBytes!, fit: BoxFit.cover)
                                        : Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.add_photo_alternate_outlined, size: 24, color: v.muted),
                                                const SizedBox(height: 8),
                                                Text(s.t('upload'), style: context.txt.bodySmall),
                                              ],
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 18),
                              TextField(
                                controller: _caption,
                                maxLines: 4,
                                maxLength: 120,
                                decoration: InputDecoration(hintText: s.t('captionHint')),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.t('allowReuse'),
                                      style: context.txt.bodyMedium?.copyWith(fontSize: 12.5),
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: _allowReuse,
                                    activeThumbColor: v.accent,
                                    onChanged: (value) => setState(() => _allowReuse = value),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              VestiaPrimaryButton(
                                label: s.t('publish'),
                                loading: _submitting,
                                onTap: _submit,
                              ),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
