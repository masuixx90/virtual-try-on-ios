import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class GrowthPage extends ConsumerStatefulWidget {
  const GrowthPage({super.key});

  @override
  ConsumerState<GrowthPage> createState() => _GrowthPageState();
}

class _GrowthPageState extends ConsumerState<GrowthPage> {
  Map<String, dynamic>? _data;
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
      final data = await ref.read(apiProvider).growth();
      setState(() => _data = data);
      await ref.read(authProvider.notifier).refresh();
    } catch (error) {
      setState(() => _error = ApiClient.toException(error).message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _equipTitle(String? id) async {
    try {
      await ref.read(apiProvider).equipTitle(id);
      await _load();
    } catch (error) {
      _toast(ApiClient.toException(error).message);
    }
  }

  Future<void> _equipLevel(int level) async {
    try {
      await ref.read(apiProvider).equipLevel(level);
      await _load();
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
    final data = _data;
    final levels = listOfMaps(data?['levels']);
    final titles = listOfMaps(data?['titles']);
    final progress = listOfMaps(data?['progress']);

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(title: s.t('growthTitle')),
            Expanded(
              child: _loading
                  ? const LoadingView()
                  : _error != null
                      ? ErrorState(message: _error!, onRetry: _load, retryLabel: s.t('retry'))
                      : data == null
                          ? const SizedBox.shrink()
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                              children: [
                                VestiaCard(
                                  radius: 20,
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Image.asset(
                                            badgeAssetForLevel(intOf(data['display_level'], intOf(data['level'], 1))),
                                            width: 64,
                                            height: 64,
                                            fit: BoxFit.contain,
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Lv.${intOf(data['level'])} ${strOf(data['level_name'], '')}',
                                                  style: context.txt.titleLarge?.copyWith(fontSize: 18),
                                                ),
                                                const SizedBox(height: 5),
                                                Text(
                                                  '${s.t('pointsBalance')} ${intOf(data['points_balance'])}',
                                                  style: TextStyle(fontSize: 11, color: v.accent),
                                                ),
                                              ],
                                            ),
                                          ),
                                          TierPill(strOf(data['plan_tier'], 'free')),
                                        ],
                                      ),
                                      if (intOf(data['next_level']) > 0) ...[
                                        const SizedBox(height: 18),
                                        Row(
                                          children: [
                                            Text(
                                              '${s.t('nextLevel')} · ${strOf(data['next_level_name'], '')}',
                                              style: context.txt.bodySmall?.copyWith(fontSize: 10),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(3),
                                          child: LinearProgressIndicator(
                                            value: (progress.isEmpty ? 0.0 : intOf(progress.first['percent']) / 100).clamp(0.0, 1.0),
                                            minHeight: 5,
                                            backgroundColor: v.progressTrack,
                                            color: v.accent,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                if (progress.isNotEmpty) ...[
                                  Text(s.t('tasks'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                                  const SizedBox(height: 10),
                                  ...progress.map((item) {
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 82,
                                            child: Text(
                                              strOf(item['label'], '—'),
                                              style: context.txt.bodySmall?.copyWith(fontSize: 10.5),
                                            ),
                                          ),
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius: BorderRadius.circular(3),
                                              child: LinearProgressIndicator(
                                                value: (intOf(item['percent']) / 100).clamp(0.0, 1.0),
                                                minHeight: 4,
                                                backgroundColor: v.progressTrack,
                                                color: v.accent,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 9),
                                          SizedBox(
                                            width: 62,
                                            child: Text(
                                              '${intOf(item['value'])}/${intOf(item['target'])}',
                                              textAlign: TextAlign.right,
                                              style: context.txt.bodySmall?.copyWith(fontSize: 9),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                                const SizedBox(height: 18),
                                Text(s.t('level'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 92,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: levels.length,
                                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                                    itemBuilder: (context, index) {
                                      final level = levels[index];
                                      final unlocked = boolOf(level['unlocked']);
                                      final displayed = boolOf(level['displayed']);
                                      return GestureDetector(
                                        onTap: unlocked ? () => _equipLevel(intOf(level['level'])) : null,
                                        child: Container(
                                          width: 76,
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(14),
                                            color: displayed ? v.accentSoft : v.glass,
                                            border: Border.all(color: displayed ? v.accentBorder : v.line),
                                          ),
                                          child: Column(
                                            children: [
                                              Opacity(
                                                opacity: unlocked ? 1 : 0.28,
                                                child: Image.asset(
                                                  badgeAssetForLevel(intOf(level['level'])),
                                                  width: 30,
                                                  height: 30,
                                                  fit: BoxFit.contain,
                                                ),
                                              ),
                                              const SizedBox(height: 7),
                                              Text(
                                                strOf(level['name'], 'Lv${level['level']}'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 9, color: displayed ? v.accent : v.textSoft),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Text(s.t('titles'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                                    const Spacer(),
                                    if (strOf(data['display_title_id']).isNotEmpty)
                                      GestureDetector(
                                        onTap: () => _equipTitle(null),
                                        child: Text(
                                          s.t('unequip'),
                                          style: context.txt.bodySmall?.copyWith(fontSize: 10, color: v.muted),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 4,
                                    mainAxisSpacing: 9,
                                    crossAxisSpacing: 9,
                                    childAspectRatio: 0.86,
                                  ),
                                  itemCount: titles.length,
                                  itemBuilder: (context, index) {
                                    final title = titles[index];
                                    final unlocked = boolOf(title['unlocked']);
                                    final equipped = boolOf(title['equipped']);
                                    return GestureDetector(
                                      onTap: unlocked
                                          ? () => _equipTitle(equipped ? null : strOf(title['id']))
                                          : null,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          color: equipped ? v.accentSoft : v.glass,
                                          border: Border.all(color: equipped ? v.accentBorder : v.line),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Opacity(
                                              opacity: unlocked ? 1 : 0.25,
                                              child: Image.asset(
                                                badgeAssetForTitle(strOf(title['id'])),
                                                width: 28,
                                                height: 28,
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              strOf(title['name'], '—'),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: 8.5, color: equipped ? v.accent : v.textSoft),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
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
