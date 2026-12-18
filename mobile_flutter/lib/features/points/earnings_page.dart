import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class EarningsPage extends ConsumerStatefulWidget {
  const EarningsPage({super.key});

  @override
  ConsumerState<EarningsPage> createState() => _EarningsPageState();
}

class _EarningsPageState extends ConsumerState<EarningsPage> {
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
      final data = await ref.read(apiProvider).earnings();
      setState(() => _data = data);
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
    final data = _data;
    final summary = mapOf(data?['summary']);
    final shareStats = mapOf(data?['share_stats']);
    final invited = listOfMaps(data?['invited_users']);
    final likeMilestones = listOfMaps(data?['like_milestones']);
    final reuseMilestones = listOfMaps(data?['reuse_milestones']);
    final recent = listOfMaps(data?['recent_earnings']);

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(title: s.t('earningsTitle')),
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
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(22),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [v.accent.withValues(alpha: 0.28), v.surface],
                                    ),
                                    border: Border.all(color: v.accentBorder),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(s.t('pointsBalance'), style: TextStyle(fontSize: 10.5, color: v.textSoft)),
                                      const SizedBox(height: 8),
                                      Text(
                                        '${intOf(data['points_balance'])}',
                                        style: TextStyle(fontSize: 36, fontWeight: FontWeight.w300, color: v.text, letterSpacing: 1),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${s.t('totalEarned')}: ${intOf(summary['total_earned'])}',
                                        style: TextStyle(fontSize: 10, color: v.accent),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                VestiaCard(
                                  radius: 16,
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(s.t('inviteCode'), style: context.txt.bodySmall?.copyWith(fontSize: 9.5)),
                                            const SizedBox(height: 5),
                                            Text(
                                              strOf(data['invite_code'], '—'),
                                              style: TextStyle(fontSize: 20, letterSpacing: 4, fontWeight: FontWeight.w600, color: v.accent),
                                            ),
                                          ],
                                        ),
                                      ),
                                      VestiaGhostButton(
                                        label: s.t('copy'),
                                        icon: Icons.copy_rounded,
                                        expand: false,
                                        onTap: () async {
                                          await Clipboard.setData(ClipboardData(text: strOf(data['invite_code'])));
                                          _toast(s.t('copy'));
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    _summary(context, '${intOf(summary['share_earned'])}', s.t('shareEarnings')),
                                    const SizedBox(width: 10),
                                    _summary(context, '${intOf(summary['invite_earned']) + intOf(summary['rebate_earned'])}', s.t('inviteEarnings')),
                                    const SizedBox(width: 10),
                                    _summary(context, '${intOf(summary['invite_count'])}', s.t('inviteRecords')),
                                  ],
                                ),
                                const SizedBox(height: 22),
                                Text(s.t('likesLadder'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                                const SizedBox(height: 10),
                                ...likeMilestones.map((item) {
                                  final achieved = boolOf(item['achieved']);
                                  return _ladderRow(
                                    context,
                                    title: strOf(item['name']),
                                    detail: '${intOf(item['likes'])} ${s.t('likes')}',
                                    points: intOf(item['points']),
                                    achieved: achieved,
                                    current: intOf(shareStats['total_likes']),
                                    target: intOf(item['likes']),
                                  );
                                }),
                                const SizedBox(height: 18),
                                Text(s.t('reuseLadder'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                                const SizedBox(height: 10),
                                ...reuseMilestones.map((item) {
                                  final achieved = boolOf(item['achieved']);
                                  return _ladderRow(
                                    context,
                                    title: strOf(item['name']),
                                    detail: '${intOf(item['reuses'])} reuse',
                                    points: intOf(item['points']),
                                    achieved: achieved,
                                    current: intOf(shareStats['reuse_count']),
                                    target: intOf(item['reuses']),
                                  );
                                }),
                                const SizedBox(height: 22),
                                Text(s.t('inviteRecords'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                                const SizedBox(height: 8),
                                if (invited.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 18),
                                    child: Text(s.t('noRecords'), style: context.txt.bodySmall),
                                  )
                                else
                                  ...invited.map((item) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 9),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 32,
                                            height: 32,
                                            decoration: BoxDecoration(shape: BoxShape.circle, color: v.glass),
                                            clipBehavior: Clip.antiAlias,
                                            child: RemoteImage(
                                              strOf(item['avatar_url']),
                                              placeholder: Icon(Icons.person_outline_rounded, size: 15, color: v.muted),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(strOf(item['nickname']), style: context.txt.titleMedium?.copyWith(fontSize: 11.5)),
                                                const SizedBox(height: 2),
                                                Text(
                                                  strOf(item['status_text']),
                                                  style: context.txt.bodySmall?.copyWith(fontSize: 8.5),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            '+${intOf(item['rebate_points'])}',
                                            style: TextStyle(fontSize: 12, color: v.accent),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                const SizedBox(height: 22),
                                Text(s.t('earningsDetail'), style: context.txt.titleMedium?.copyWith(fontSize: 14)),
                                const SizedBox(height: 8),
                                if (recent.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 18),
                                    child: Text(s.t('noRecords'), style: context.txt.bodySmall),
                                  )
                                else
                                  ...recent.map((item) {
                                    final delta = intOf(item['delta']);
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 9),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  strOf(item['remark'], strOf(item['source_type'])),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: context.txt.bodyMedium?.copyWith(fontSize: 11.5, color: v.text),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  strOf(item['created_at']).replaceAll('T', ' ').split('.').first,
                                                  style: context.txt.bodySmall?.copyWith(fontSize: 8.5),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            '${delta >= 0 ? '+' : ''}$delta',
                                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: delta >= 0 ? v.accent : v.textSoft),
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

  Widget _summary(BuildContext context, String value, String label) {
    final v = context.v;
    return Expanded(
      child: VestiaCard(
        radius: 14,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: v.text)),
            const SizedBox(height: 4),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 8.5, color: v.muted)),
          ],
        ),
      ),
    );
  }

  Widget _ladderRow(
    BuildContext context, {
    required String title,
    required String detail,
    required int points,
    required bool achieved,
    required int current,
    required int target,
  }) {
    final v = context.v;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: achieved ? v.accentSoft : v.glass,
              border: Border.all(color: achieved ? v.accentBorder : v.line),
            ),
            child: Icon(
              achieved ? Icons.check_rounded : Icons.lock_outline_rounded,
              size: 12,
              color: achieved ? v.accent : v.muted,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: context.txt.titleMedium?.copyWith(fontSize: 11.5)),
                    const Spacer(),
                    Text('+$points', style: TextStyle(fontSize: 10.5, color: achieved ? v.accent : v.muted)),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: target <= 0 ? 1 : (current / target).clamp(0.0, 1.0),
                          minHeight: 3,
                          backgroundColor: v.progressTrack,
                          color: v.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(detail, style: context.txt.bodySmall?.copyWith(fontSize: 8.5)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
