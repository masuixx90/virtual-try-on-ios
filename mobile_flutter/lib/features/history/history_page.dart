import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  List<Map<String, dynamic>> _items = const [];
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
      final api = ref.read(apiProvider);
      final avatars = await api.avatars(ref.read(authProvider).userId);
      final lists = await Future.wait(
        avatars.map((avatar) => api.outfits(avatarId: strOf(avatar['id']))),
      );
      final items = lists.expand((e) => e).toList()
        ..sort((a, b) => strOf(b['created_at']).compareTo(strOf(a['created_at'])));
      setState(() => _items = items);
    } catch (error) {
      setState(() => _error = ApiClient.toException(error).message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> outfit) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.v.surfaceHi,
        content: Text(context.s.t('deleteItemConfirm'), style: context.txt.bodyMedium),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.s.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(context.s.t('delete'))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).deleteOutfit(strOf(outfit['id']));
      setState(() => _items = _items.where((e) => strOf(e['id']) != strOf(outfit['id'])).toList());
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiClient.toException(error).message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final s = context.s;
    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(title: s.t('historyTitle')),
            Expanded(
              child: _loading
                  ? const LoadingView()
                  : _error != null
                      ? ErrorState(message: _error!, onRetry: _load, retryLabel: s.t('retry'))
                      : _items.isEmpty
                          ? EmptyState(
                              message: s.t('noHistory'),
                              icon: Icons.history_rounded,
                              action: VestiaGhostButton(
                                label: s.t('startFitting'),
                                expand: false,
                                onTap: () => context.go('/fitting'),
                              ),
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.66,
                              ),
                              itemCount: _items.length,
                              itemBuilder: (context, index) {
                                final outfit = _items[index];
                                final hasVideo = strOf(outfit['video_url']).isNotEmpty;
                                return GestureDetector(
                                  onTap: () => context.push('/outfit/${strOf(outfit['id'])}'),
                                  onLongPress: () => _delete(outfit),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: v.line),
                                      color: v.surface,
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              RemoteImage(
                                                strOf(outfit['thumb_url'], strOf(outfit['still_url'], strOf(outfit['render_url']))),
                                                placeholder: Container(color: v.canvas),
                                              ),
                                              if (hasVideo)
                                                Positioned(
                                                  right: 8,
                                                  top: 8,
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black.withValues(alpha: 0.45),
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: const Text('5s', style: TextStyle(fontSize: 8, color: Colors.white)),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(9, 8, 9, 10),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${listOfStrings(outfit['garment_ids']).length} ${s.t('items')}',
                                                style: TextStyle(fontSize: 10.5, color: v.text, fontWeight: FontWeight.w500),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                strOf(outfit['created_at']).replaceAll('T', ' ').split('.').first,
                                                style: TextStyle(fontSize: 8.5, color: v.muted),
                                              ),
                                            ],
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
  }
}
