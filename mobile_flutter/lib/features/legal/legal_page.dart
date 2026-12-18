import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_localizations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/json_utils.dart';
import '../../shared/widgets.dart';
import '../../state/providers.dart';

class LegalPage extends ConsumerWidget {
  const LegalPage({super.key, required this.type});
  final String type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = context.v;
    final s = context.s;
    final bootstrap = ref.watch(bootstrapProvider);
    final titleKey = type == 'terms' ? 'terms' : type == 'privacy' ? 'privacy' : 'portrait';

    return Scaffold(
      backgroundColor: v.bg,
      body: SafeArea(
        child: Column(
          children: [
            VestiaTopBar(
              title: s.t(titleKey),
              subtitle: s.t('appName'),
            ),
            Expanded(
              child: bootstrap.when(
                loading: () => const LoadingView(),
                error: (error, _) => ErrorState(
                  message: ApiClient.toException(error).message,
                  onRetry: () => ref.invalidate(bootstrapProvider),
                  retryLabel: s.t('retry'),
                ),
                data: (boot) {
                  final docs = listOfMaps(boot['legal_documents']);
                  final doc = docs.firstWhere(
                    (item) => strOf(item['doc_type']) == type,
                    orElse: () => <String, dynamic>{},
                  );
                  final content = strOf(doc['content_md']);
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strOf(doc['title'], s.t(titleKey)),
                          style: context.txt.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text('v${strOf(doc['version'], '1.0')}', style: context.txt.bodySmall),
                        const SizedBox(height: 18),
                        Container(height: 1, color: v.line),
                        const SizedBox(height: 18),
                        SelectableText(
                          content.isEmpty ? '—' : _plain(content),
                          style: context.txt.bodyMedium?.copyWith(fontSize: 13, height: 1.85, color: v.textSoft),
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

  String _plain(String markdown) {
    return markdown
        .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
        .replaceAll('**', '')
        .replaceAll('`', '')
        .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '· ');
  }
}
