import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/models/kanji.dart';
import '../../shared/models/study_list.dart';

/// 카탈로그 전체에서 찾아 `/kanji/:id`로 연다. 정답은 펼친 채로 보여 준다.
Future<void> openGlobalKanjiSearch(BuildContext context, WidgetRef ref) async {
  final catalog = ref.read(catalogControllerProvider).valueOrNull;
  if (catalog == null || !context.mounted) {
    return;
  }
  final selected = await showKanjiSearchSheet(
    context: context,
    kanjis: catalog.kanjis,
    l10n: AppLocalizations.of(context),
    kind: ref.read(studySessionProvider).kind,
  );
  if (selected == null || !context.mounted) {
    return;
  }
  context.push('/kanji/${Uri.encodeComponent(selected.id)}?reveal=1');
}

/// 헤더 오른쪽에 고정하는 글로벌 검색 버튼.
class KanjiSearchButton extends ConsumerWidget {
  const KanjiSearchButton({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(catalogControllerProvider).hasValue;
    final iconColor = color ??
        (Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : const Color(0xFF1F2937));
    return IconButton(
      tooltip: AppLocalizations.of(context).searchKanji,
      onPressed: ready ? () => openGlobalKanjiSearch(context, ref) : null,
      icon: Icon(Icons.search, color: iconColor),
    );
  }
}

/// 한자·뜻·읽기로 카드를 찾는다. 고른 카드를 시트가 닫히며 돌려준다.
Future<Kanji?> showKanjiSearchSheet({
  required BuildContext context,
  required List<Kanji> kanjis,
  required AppLocalizations l10n,
  EntryKind? kind,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<Kanji>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: isDark ? AppTheme.cardColor(context) : Colors.white,
    elevation: 0,
    builder: (context) {
      return _KanjiSearchSheet(kanjis: kanjis, l10n: l10n, kind: kind);
    },
  );
}

/// 현재 덱을 쿼리로 거른다. 빈 검색은 전체. 탭하면 시트를 pop하며 그 카드를 돌려준다.
class _KanjiSearchSheet extends StatefulWidget {
  const _KanjiSearchSheet({
    required this.kanjis,
    required this.l10n,
    this.kind,
  });

  final List<Kanji> kanjis;
  final AppLocalizations l10n;
  final EntryKind? kind;

  @override
  State<_KanjiSearchSheet> createState() => _KanjiSearchSheetState();
}

class _KanjiSearchSheetState extends State<_KanjiSearchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final kind = widget.kind;
    final word = kind == EntryKind.word;
    final pool = switch (kind) {
      EntryKind.word => widget.kanjis.where((item) => item.isWord),
      EntryKind.kanji => widget.kanjis.where((item) => !item.isWord),
      EntryKind.mixed || null => widget.kanjis,
    };
    final results = pool
        .where((kanji) => kanji.matchesQuery(_query))
        .toList(growable: false);
    final accent = word ? AppTheme.wordAccent : AppTheme.kanjiAccent;
    final ink = isDark ? Colors.white : AppTheme.ink;
    final muted = isDark ? Colors.white70 : const Color(0xFF6B7280);
    final body = Theme.of(context).textTheme.bodyLarge?.copyWith(color: ink);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              autofocus: true,
              cursorColor: accent,
              style: body?.copyWith(
                color: isDark ? const Color(0xFFF3F4F6) : AppTheme.ink,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: isDark
                    ? Theme.of(context).colorScheme.surface
                    : AppTheme.pageBg,
                prefixIcon: const Icon(Icons.search, color: AppTheme.chevron),
                hintText: widget.l10n.searchHint,
                hintStyle: body?.copyWith(color: muted),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.hairline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.hairline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accent, width: 1.5),
                ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Text(
                      widget.l10n.noSearchResults,
                      style: body?.copyWith(color: muted),
                    ),
                  )
                : ListView.separated(
                    itemCount: results.length,
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      thickness: 1,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFFF3F4F6),
                    ),
                    itemBuilder: (context, index) {
                      final kanji = results[index];
                      return ListTile(
                        leading: Text(
                          kanji.literal,
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(color: ink),
                        ),
                        title: Text(
                          kanji.displayMeaning,
                          style: body?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          kanji.isWord
                              ? kanji.displayReading
                              : (kanji.displayKunOn.isEmpty
                                  ? kanji.koreanMeaning
                                  : kanji.displayKunOn),
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: muted),
                        ),
                        onTap: () => Navigator.pop(context, kanji),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
