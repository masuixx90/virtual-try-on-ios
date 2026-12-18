import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class PointsLedgerPage extends ConsumerStatefulWidget {
  const PointsLedgerPage({super.key});

  @override
  ConsumerState<PointsLedgerPage> createState() => _PointsLedgerPageState();
}

class _PointsLedgerPageState extends ConsumerState<PointsLedgerPage> {
  String _filter = 'consume';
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
      final data = await ref.read(apiProvider).pointsLedger(filter: _filter);
      setState(() => _data = data);
    } catch (error) {
      setState(() => _error = ApiClient.toException(error).message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _sourceLabel(String key) {
    const map = {
      'tryon_still': 'AI 上身照',
      'video_5s': '5s 视频',
      'checkin': '每日签到',
      'signup_bonus': '注册赠送',
      'order_points': '购买积分',
      'like_milestone': '获赞奖励',
      'reuse_milestone': '复用奖励',
      'referral_inviter': '邀请好友',
      'referral_invitee': '受邀奖励',
      'referral_rebate': '好友消费返点',
      'refund_clawback': '退款扣回',
      'iap_refund_clawback': 'Apple 退款扣回',
      'garment_studio': '单品棚拍',
      'admin_adjust': '管理员调整',
    };
    return map[key] ?? key;
  }

  @override
  Widget build(BuildContext context) {
    final v = context.v;
    final s = context.s;
    final items = listOfMaps(_data?['items']);
    final tabs = [
      (key: 'consume', label: s.t('spend')),
      (key: 'gain', label: s.t('income')),
      (key: 'all', label: s.t('all')),
    ];

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(title: s.t('pointsTitle')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: VestiaCard(
                radius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(Icons.diamond_outlined, size: 19, color: v.accent),
                    const SizedBox(width: 9),
                    Text(s.t('pointsBalance'), style: context.txt.bodySmall?.copyWith(fontSize: 11)),
                    const Spacer(),
                    Text(
                      '${intOf(_data?['balance'])}',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: v.accent),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            SegmentedTabs(
              tabs: tabs,
              value: _filter,
              onChanged: (value) {
                setState(() => _filter = value);
                _load();
              },
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const LoadingView()
                  : _error != null
                      ? ErrorState(message: _error!, onRetry: _load, retryLabel: s.t('retry'))
                      : items.isEmpty
                          ? EmptyState(message: s.t('noRecords'), icon: Icons.receipt_long_outlined)
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
                              itemCount: items.length,
                              separatorBuilder: (_, _) => Padding(
                                padding: const EdgeInsets.only(left: 34),
                                child: Container(height: 1, color: v.line),
                              ),
                              itemBuilder: (context, index) {
                                final item = items[index];
                                final delta = intOf(item['delta']);
                                final positive = delta >= 0;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: positive ? v.accentSoft : v.glass,
                                          border: Border.all(color: positive ? v.accentBorder : v.line),
                                        ),
                                        child: Icon(
                                          positive ? Icons.add_rounded : Icons.remove_rounded,
                                          size: 12,
                                          color: positive ? v.accent : v.muted,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Text(
                                                  _sourceLabel(strOf(item['source_type'])),
                                                  style: context.txt.titleMedium?.copyWith(fontSize: 12),
                                                ),
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                                  decoration: BoxDecoration(
                                                    color: v.glass,
                                                    borderRadius: BorderRadius.circular(4),
                                                  ),
                                                  child: Text(
                                                    positive ? s.t('income') : s.t('spend'),
                                                    style: TextStyle(fontSize: 7.5, color: v.muted),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (strOf(item['remark']).isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Text(
                                                strOf(item['remark']),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: context.txt.bodySmall?.copyWith(fontSize: 9),
                                              ),
                                            ],
                                            const SizedBox(height: 3),
                                            Text(
                                              strOf(item['created_at']).replaceAll('T', ' ').split('.').first,
                                              style: context.txt.bodySmall?.copyWith(fontSize: 8.5),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '${positive ? '+' : ''}$delta',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: positive ? v.accent : v.textSoft,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${s.t('pointsBalance')} ${intOf(item['balance_after'])}',
                                            style: context.txt.bodySmall?.copyWith(fontSize: 8),
                                          ),
                                        ],
                                      ),
                                    ],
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
