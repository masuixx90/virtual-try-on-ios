import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class WardrobePage extends ConsumerStatefulWidget {
  const WardrobePage({super.key});

  @override
  ConsumerState<WardrobePage> createState() => _WardrobePageState();
}

class _WardrobePageState extends ConsumerState<WardrobePage> {
  static bool _clipboardHandled = false;
  Timer? _poll;
  final _picker = ImagePicker();
  String _tab = 'mine';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final query = GoRouterState.of(context).uri.queryParameters['tab'];
      if (query == 'market' && _tab != 'market') {
        setState(() => _tab = 'market');
        ref.read(marketProvider.notifier).load();
      }
      final auth = ref.read(authProvider);
      ref.read(wardrobeProvider.notifier).load(auth.userId);
      _checkClipboard();
      _poll = Timer.periodic(const Duration(seconds: 4), (_) {
        final state = ref.read(wardrobeProvider);
        final hasProcessing = state.items.any((item) {
          final status = strOf(item['status']);
          return status != 'ready' && status != 'succeeded' && status != 'failed';
        });
        if (hasProcessing) {
          ref.read(wardrobeProvider.notifier).load(auth.userId, silent: true);
        }
      });
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _checkClipboard() async {
    if (_clipboardHandled) return;
    _clipboardHandled = true;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      final match = RegExp(r'https?://[^\s]+').firstMatch(text);
      if (match == null || !mounted) return;
      final url = match.group(0)!;
      final s = context.s;
      await showVestiaSheet<void>(
        context,
        VestiaSheet(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.content_paste_search_rounded, size: 20, color: context.v.accent),
                  const SizedBox(width: 8),
                  Expanded(child: Text(s.t('clipboardFound'), style: context.txt.titleMedium?.copyWith(fontSize: 14))),
                ],
              ),
              const SizedBox(height: 12),
              Text(url, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.txt.bodySmall?.copyWith(fontSize: 10.5)),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: VestiaGhostButton(
                      label: s.t('cancel'),
                      onTap: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: VestiaPrimaryButton(
                      label: s.t('importNow'),
                      onTap: () {
                        Navigator.pop(context);
                        _importUrl(url);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } catch (_) {}
  }

  String get _categoryLabel => context.s.t('category');

  Future<void> _openAddSheet() async {
    var category = 'auto';
    var layer = 1;
    final categories = <({String value, String label})>[
      (value: 'auto', label: context.s.t('categoryAuto')),
      (value: '上装', label: 'Top'),
      (value: '下装', label: 'Bottom'),
      (value: '外套', label: 'Outerwear'),
      (value: '连衣裙', label: 'Dress'),
      (value: '鞋', label: 'Shoes'),
      (value: '包', label: 'Bag'),
      (value: '配饰', label: 'Accessory'),
    ];
    await showVestiaSheet<void>(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final v = context.v;
          final s = context.s;
          return VestiaSheet(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('addItem'), style: context.txt.titleLarge),
                const SizedBox(height: 4),
                Text(
                  s.t('quotaFree'),
                  style: context.txt.bodySmall?.copyWith(color: v.accent, fontSize: 10.5),
                ),
                const SizedBox(height: 16),
                Text('$_categoryLabel · ${s.t('layer')}', style: context.txt.bodySmall?.copyWith(fontSize: 10.5)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((item) {
                    final active = category == item.value;
                    return GestureDetector(
                      onTap: () => setSheetState(() => category = item.value),
                      child: Container(
                        height: 30,
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: active ? v.accentSoft : v.glass,
                          border: Border.all(color: active ? v.accentBorder : v.line),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          item.label,
                          style: TextStyle(fontSize: 11.5, height: 1, color: active ? v.accent : v.textSoft),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [0, 1, 2, 3].map((value) {
                    final active = layer == value;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setSheetState(() => layer = value),
                        child: Container(
                          height: 28,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: active ? v.accentSoft : v.glass,
                            border: Border.all(color: active ? v.accentBorder : v.line),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'L$value',
                            style: TextStyle(fontSize: 11, color: active ? v.accent : v.textSoft),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                _addRow(
                  icon: Icons.photo_library_outlined,
                  title: s.t('bulkUpload'),
                  subtitle: s.t('uploadPhoto'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickAndUpload(category: category, layer: layer, multiple: true);
                  },
                ),
                const SizedBox(height: 10),
                _addRow(
                  icon: Icons.link_rounded,
                  title: s.t('importLink'),
                  subtitle: s.t('importHint'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showImportDialog();
                  },
                ),
                const SizedBox(height: 6),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _addRow({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    final v = context.v;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: v.glass,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: v.line),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: v.accentSoft, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 17, color: v.accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.txt.titleMedium?.copyWith(fontSize: 12.5)),
                  const SizedBox(height: 3),
                  Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.txt.bodySmall?.copyWith(fontSize: 9.5, height: 1.4)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 17, color: v.muted),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUpload({required String category, required int layer, bool multiple = true}) async {
    final auth = ref.read(authProvider);
    final files = multiple
        ? await _picker.pickMultiImage(imageQuality: 92)
        : await _picker.pickImage(source: ImageSource.gallery, imageQuality: 92);
    final list = (files is List<XFile> ? files : [files]).whereType<XFile>().map((e) => File(e.path)).toList();
    if (list.isEmpty) return;
    try {
      await ref.read(wardrobeProvider.notifier).upload(
            userId: auth.userId,
            files: list,
            category: category,
            layer: layer,
          );
      if (mounted) _toast(context.s.t('processing'));
    } catch (error) {
      if (mounted) _toast(ApiClient.toException(error).message);
    }
  }

  Future<void> _showImportDialog({String? prefill}) async {
    final controller = TextEditingController(text: prefill ?? '');
    final s = context.s;
    await showVestiaSheet<void>(
      context,
      VestiaSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.t('importTitle'), style: context.txt.titleLarge),
            const SizedBox(height: 8),
            Text(s.t('importHint'), style: context.txt.bodySmall?.copyWith(height: 1.5)),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              maxLines: 2,
              minLines: 1,
              decoration: const InputDecoration(hintText: 'https://'),
            ),
            const SizedBox(height: 16),
            VestiaPrimaryButton(
              label: s.t('importNow'),
              onTap: () {
                final url = controller.text.trim();
                Navigator.pop(context);
                _importUrl(url);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _importUrl(String url) async {
    if (!url.startsWith('http')) {
      _toast(context.s.t('importHint'));
      return;
    }
    final auth = ref.read(authProvider);
    try {
      await ref.read(wardrobeProvider.notifier).importUrl(userId: auth.userId, url: url);
      if (mounted) _toast(context.s.t('processing'));
    } catch (error) {
      if (mounted) _toast(ApiClient.toException(error).message);
    }
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// 单品长按操作：分享到衣柜市场 / 删除。
  Future<void> _itemActions(Map<String, dynamic> item) async {
    final s = context.s;
    await showVestiaSheet<void>(
      context,
      VestiaSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.storefront_outlined, size: 20, color: context.v.accent),
              title: Text(s.t('shareToMarket'), style: context.txt.bodyMedium?.copyWith(color: context.v.text)),
              onTap: () async {
                Navigator.pop(context);
                final data = await ref.read(wardrobeProvider.notifier).share(strOf(item['id']));
                if (data == null) {
                  _toast(s.t('operationFailed'));
                } else {
                  _toast(s.t('shareSubmitted'));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, size: 20, color: Color(0xFFC2605F)),
              title: Text(s.t('delete'), style: context.txt.bodyMedium?.copyWith(color: const Color(0xFFC2605F))),
              onTap: () async {
                Navigator.pop(context);
                await _confirmDelete(item);
              },
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Map<String, dynamic> item) async {
    final id = strOf(item['id']);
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
    if (ok == true) {
      await ref.read(wardrobeProvider.notifier).remove(ref.read(authProvider).userId, id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final s = context.s;
    final state = ref.watch(wardrobeProvider);
    final auth = ref.watch(authProvider);
    final categories = ['全部', '上装', '下装', '外套', '连衣裙', '鞋', '包', '配饰'];
    final categoryLabels = {
      '全部': s.t('all'),
      '上装': 'Top',
      '下装': 'Bottom',
      '外套': 'Outerwear',
      '连衣裙': 'Dress',
      '鞋': 'Shoes',
      '包': 'Bag',
      '配饰': 'Accessory',
    };
    final items = state.filter == '全部'
        ? state.items
        : state.items.where((item) => strOf(item['category']) == state.filter).toList();

    return Scaffold(
      backgroundColor: v.bg,
      floatingActionButton: _tab == 'mine'
          ? FloatingActionButton(
              onPressed: _openAddSheet,
              backgroundColor: v.accent,
              foregroundColor: v.onAccent,
              elevation: 0,
              child: const Icon(Icons.add_rounded, size: 24),
            )
          : null,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: v.accent,
          onRefresh: () => _tab == 'mine'
              ? ref.read(wardrobeProvider.notifier).load(auth.userId)
              : ref.read(marketProvider.notifier).load(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.t('wardrobeTitle'), style: context.txt.headlineMedium?.copyWith(fontSize: 24)),
                            const SizedBox(height: 5),
                            Text(
                              '${state.items.length} ${s.t('items')} · ${s.t('quotaFree')}',
                              style: context.txt.bodySmall?.copyWith(fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                      PointsPill(intOf(auth.growth?['points_balance'])),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: SegmentedTabs(
                    tabs: [
                      (key: 'mine', label: s.t('marketTabMine')),
                      (key: 'market', label: s.t('marketTabMarket')),
                    ],
                    value: _tab,
                    padding: EdgeInsets.zero,
                    onChanged: (value) {
                      setState(() => _tab = value);
                      if (value == 'market') ref.read(marketProvider.notifier).load();
                    },
                  ),
                ),
              ),
              if (_tab == 'market')
                ..._marketSlivers(s)
              else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: SizedBox(
                    height: 46,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final value = categories[index];
                        final active = state.filter == value;
                        return GestureDetector(
                          onTap: () => ref.read(wardrobeProvider.notifier).setFilter(value),
                          child: Container(
                            height: 30,
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: active ? v.accentSoft : v.glass,
                              border: Border.all(color: active ? v.accentBorder : v.line),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              categoryLabels[value] ?? value,
                              style: TextStyle(fontSize: 11.5, height: 1, color: active ? v.accent : v.textSoft),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              if (state.loading && state.items.isEmpty)
                const SliverFillRemaining(hasScrollBody: false, child: LoadingView())
              else if (state.error != null && state.items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorState(
                    message: state.error!,
                    onRetry: () => ref.read(wardrobeProvider.notifier).load(auth.userId),
                    retryLabel: s.t('retry'),
                  ),
                )
              else if (items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.checkroom_outlined,
                    message: s.t('emptyWardrobe'),
                    action: VestiaGhostButton(
                      label: s.t('addItem'),
                      onTap: _openAddSheet,
                      expand: false,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.72,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _itemCard(items[index]),
                      childCount: items.length,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- 衣柜市场

  List<Widget> _marketSlivers(AppStrings s) {
    final v = context.v;
    final market = ref.watch(marketProvider);
    final items = market.items;
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: TextField(
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: s.t('marketSearch'),
              prefixIcon: Icon(Icons.search_rounded, size: 18, color: v.muted),
            ),
            onSubmitted: (value) => ref.read(marketProvider.notifier).load(keyword: value.trim()),
          ),
        ),
      ),
      if (market.loading && items.isEmpty)
        const SliverFillRemaining(hasScrollBody: false, child: LoadingView())
      else if (items.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.storefront_outlined,
            message: s.t('marketEmpty'),
            action: VestiaGhostButton(
              label: s.t('retry'),
              onTap: () => ref.read(marketProvider.notifier).load(),
              expand: false,
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.66,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => _marketCard(items[index]),
              childCount: items.length,
            ),
          ),
        ),
    ];
  }

  Widget _marketCard(Map<String, dynamic> item) {
    final v = context.v;
    final s = context.s;
    final collected = boolOf(item['in_wardrobe']);
    final marketId = strOf(item['id']);
    return GestureDetector(
      onTap: () async {
        final data = await ref.read(marketProvider.notifier).collect(marketId);
        if (data == null) {
          _toast(s.t('operationFailed'));
          return;
        }
        final garmentId = strOf(data['garment_id']);
        ref.read(fittingSeedProvider.notifier).update((value) => {...value, garmentId});
        ref.read(wardrobeProvider.notifier).load(ref.read(authProvider).userId, silent: true);
        if (mounted) context.go('/fitting');
      },
      child: Container(
        decoration: BoxDecoration(
          color: v.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: v.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: v.canvas,
                    child: RemoteImage(
                      strOf(item['thumb_url'], strOf(item['cutout_url'], strOf(item['studio_url']))),
                      fit: BoxFit.contain,
                      placeholder: Icon(Icons.checkroom_outlined, size: 22, color: v.muted),
                    ),
                  ),
                  Positioned(
                    left: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: v.bg.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        strOf(item['source_type']) == 'official' ? s.t('marketOfficial') : s.t('marketUserShared'),
                        style: TextStyle(fontSize: 8, color: v.textSoft),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 7, 8, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strOf(item['name'], 'Item'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: v.text, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'L${intOf(item['wear_layer'])} ${strOf(item['category'])}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 9, color: v.muted),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: collected ? v.glass : v.accentSoft,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: collected ? v.line : v.accentBorder),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        collected ? s.t('marketInWardrobe') : '+ ${s.t('collectToWardrobe')}',
                        style: TextStyle(fontSize: 8.5, color: collected ? v.muted : v.accent),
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

  Widget _itemCard(Map<String, dynamic> item) {
    final v = context.v;
    final status = strOf(item['status'], 'ready');
    final processing = status != 'ready' && status != 'succeeded' && status != 'failed';
    final failed = status == 'failed';
    return GestureDetector(
      onTap: processing
          ? null
          : () {
              ref.read(fittingSeedProvider.notifier).update((value) => {...value, strOf(item['id'])});
              context.go('/fitting');
            },
      onLongPress: processing ? null : () => _itemActions(item),
      child: Container(
        decoration: BoxDecoration(
          color: v.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: v.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: v.canvas,
                    child: RemoteImage(
                      strOf(item['thumb_url'], strOf(item['cutout_url'], strOf(item['studio_url'], strOf(item['raw_url'])))),
                      fit: BoxFit.contain,
                      placeholder: Icon(Icons.checkroom_outlined, size: 22, color: v.muted),
                    ),
                  ),
                  if (processing)
                    Positioned.fill(
                      child: Container(
                        color: Colors.black.withValues(alpha: 0.35),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 1.4, color: v.accent),
                            ),
                            const SizedBox(height: 6),
                            Text(context.s.t('processing'), style: const TextStyle(fontSize: 8.5, color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  if (failed)
                    Positioned.fill(
                      child: Container(
                        color: Colors.black.withValues(alpha: 0.45),
                        alignment: Alignment.center,
                        child: Text(context.s.t('failed'), style: const TextStyle(fontSize: 9, color: Color(0xFFE58C8C))),
                      ),
                    ),
                  Positioned(
                    left: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: v.bg.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text('L${intOf(item['layer'])}', style: TextStyle(fontSize: 8, color: v.textSoft)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 7, 8, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strOf(item['name'], strOf(item['category'], 'Item')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: v.text, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          strOf(item['category'], '—'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 9, color: v.muted),
                        ),
                      ),
                      if (strOf(item['source_type']) == 'url_import')
                        Icon(Icons.link_rounded, size: 10, color: v.accent),
                    ],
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
