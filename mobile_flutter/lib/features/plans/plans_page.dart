import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config.dart';
import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class PlansPage extends ConsumerStatefulWidget {
  const PlansPage({super.key});

  @override
  ConsumerState<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends ConsumerState<PlansPage> {
  bool _busy = false;

  Future<void> _subscribe(Map<String, dynamic> sku) async {
    final s = context.s;
    if (!AppConfig.isAppleIap) {
      setState(() => _busy = true);
      try {
        final order = await ref.read(apiProvider).createOrder(strOf(sku['code']));
        final orderNo = strOf(mapOf(order['order'])['order_no'], strOf(order['order_no']));
        if (orderNo.isNotEmpty) {
          await ref.read(apiProvider).mockPay(orderNo);
        }
        await ref.read(authProvider.notifier).refresh();
        _toast(s.t('subscribe'));
      } catch (error) {
        _toast(ApiClient.toException(error).message);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }
    _toast(s.t('iapNote'));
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
    final boot = ref.watch(bootstrapProvider).valueOrNull ?? const {};
    final plans = listOfMaps(boot['plans']);
    final auth = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(title: s.t('plansTitle')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                children: [
                  VestiaCard(
                    radius: 18,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.card_membership_outlined, size: 20, color: v.accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.t('currentPlan'), style: context.txt.bodySmall?.copyWith(fontSize: 9.5)),
                              const SizedBox(height: 4),
                              Text(auth.tier.toUpperCase(), style: context.txt.titleMedium),
                            ],
                          ),
                        ),
                        TierPill(auth.tier),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...plans.map((sku) {
                    final highlight = strOf(sku['grant_tier']).toLowerCase() == 'pro';
                    final benefits = listOfStrings(sku['benefits']);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: highlight ? v.accentSoft : v.glass,
                          border: Border.all(color: highlight ? v.accentBorder : v.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    strOf(sku['name'], 'PLAN'),
                                    style: context.txt.titleLarge?.copyWith(fontSize: 16),
                                  ),
                                ),
                                if (strOf(sku['badge_text']).isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: v.accent,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      strOf(sku['badge_text']),
                                      style: TextStyle(fontSize: 8.5, color: v.onAccent, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  money(intOf(sku['price_fen'])),
                                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: v.accent),
                                ),
                                const SizedBox(width: 6),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    '/ ${intOf(sku['duration_days'])}d',
                                    style: context.txt.bodySmall?.copyWith(fontSize: 10),
                                  ),
                                ),
                              ],
                            ),
                            if (intOf(sku['points_granted']) > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                '+${intOf(sku['points_granted'])} ${s.t('points')}',
                                style: context.txt.bodySmall?.copyWith(fontSize: 10, color: v.accent),
                              ),
                            ],
                            if (benefits.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              ...benefits.take(4).map((benefit) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Icon(Icons.check_rounded, size: 13, color: v.accent),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        child: Text(
                                          benefit,
                                          style: context.txt.bodySmall?.copyWith(fontSize: 10.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                            const SizedBox(height: 12),
                            VestiaPrimaryButton(
                              label: s.t('subscribe'),
                              loading: _busy,
                              onTap: () => _subscribe(sku),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  VestiaGhostButton(
                    label: s.t('restorePurchase'),
                    onTap: () => _toast(AppConfig.isAppleIap ? s.t('restorePurchase') : s.t('mockPayNote')),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    AppConfig.isAppleIap ? s.t('iapNote') : s.t('mockPayNote'),
                    textAlign: TextAlign.center,
                    style: context.txt.bodySmall?.copyWith(fontSize: 9.5),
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
