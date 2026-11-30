import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/study_filter.dart';
import '../../core/theme/app_theme.dart';
import '../../features/study/home_pickers.dart';
import '../../shared/models/kanji.dart';
import '../../shared/models/study_list.dart';

/// 시드+사용자 카드 목록 탭.
///
/// 덱이 없으면 홈과 같은 2단 피커. 있으면 타일 리스트.
/// 뒤로가기는 목록 고르기로 돌아간다. 타일을 누르면 `/kanji/:id`.
/// FAB는 `/add`.
class KanjiListPage extends ConsumerWidget {
  const KanjiListPage({super.key, this.listId, this.kind});

  /// `/deck/:listId`. 없으면 탭의 목록 고르기 화면이다.
  final String? listId;

  /// 검색에서 열 때 넘기는 목록 종류. 없으면 전역 학습 모드를 쓴다.
  final EntryKind? kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(studySessionProvider);
    final asyncCatalog = ref.watch(catalogControllerProvider);

    return asyncCatalog.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        body: Center(child: Text('$error')),
      ),
      data: (catalog) {
        if (listId == null) {
          return Scaffold(
            backgroundColor: AppTheme.screenBackground(context),
            body: HomeBrowseBody(
              catalog: catalog,
              session: session,
              isDark: ref.watch(studyPrefsProvider).isDark,
              openAs: ListOpenTarget.deck,
              titleOverride: session.kind == EntryKind.word
                  ? l10n.deckWord
                  : l10n.deckKanji,
            ),
            // 한자/단어를 고르는 첫 화면에서는 숨긴다. 목록 단계부터 보인다.
            floatingActionButtonAnimator:
                FloatingActionButtonAnimator.noAnimation,
            floatingActionButton: session.kind == null
                ? null
                : _AddEntryButton(
                    label: session.kind == EntryKind.word
                        ? l10n.addWord
                        : l10n.addKanji,
                    word: session.kind == EntryKind.word,
                    onPressed: () => context.push(
                      '/add?kind=${session.kind!.jsonName}',
                    ),
                  ),
          );
        }
        final deckKind = kind ?? session.kind;
        final lists = catalog.dropdownLists(
          userTitle: defaultUserListTitle(l10n, deckKind),
          favoritesTitle: l10n.favorites,
          kind: deckKind,
        );
        final resolvedId = resolveListId(listId!, lists);
        final currentList = catalog.listById(resolvedId, dropdown: lists);
        final language = Localizations.localeOf(context).languageCode;
        final listTitle = currentList?.titleFor(language) ?? l10n.kanjiList;
        final items = catalog.itemsFor(resolvedId, kind: deckKind);

        return Scaffold(
            backgroundColor: AppTheme.screenBackground(context),
            appBar: AppBar(
              backgroundColor: AppTheme.screenBackground(context),
              title: Text(listTitle),
            ),
            floatingActionButtonAnimator:
                FloatingActionButtonAnimator.noAnimation,
            floatingActionButton: canEditList(resolvedId)
                ? _AddEntryButton(
                    label: deckKind == EntryKind.word
                        ? l10n.addWord
                        : l10n.addKanji,
                    word: deckKind == EntryKind.word,
                    onPressed: () {
                      final addKind = deckKind ?? EntryKind.kanji;
                      context.push(
                        '/add?list=${Uri.encodeComponent(resolvedId)}&kind=${addKind.jsonName}',
                      );
                    },
                  )
                : null,
            body: _DeckListBody(
              listId: resolvedId,
              kind: deckKind,
              items: items,
              isFavorite: catalog.isFavorite,
              onToggleFavorite: (id) => ref
                  .read(catalogControllerProvider.notifier)
                  .toggleFavorite(id),
            ),
        );
      },
    );
  }
}

/// 덱 헤더 아래 검색창. 이 덱 카드만 [Kanji.matchesQuery]로 거른다.
class _DeckListBody extends StatefulWidget {
  const _DeckListBody({
    required this.listId,
    required this.kind,
    required this.items,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  final String listId;
  final EntryKind? kind;
  final List<Kanji> items;
  final bool Function(String id) isFavorite;
  final ValueChanged<String> onToggleFavorite;

  @override
  State<_DeckListBody> createState() => _DeckListBodyState();
}

class _DeckListBodyState extends State<_DeckListBody> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = widget.items
        .where((kanji) => kanji.matchesQuery(_query.text))
        .toList(growable: false);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _query,
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFFF3F4F6)
                  : AppTheme.ink,
            ),
            cursorColor: widget.kind == EntryKind.word
                ? AppTheme.wordAccent
                : AppTheme.kanjiAccent,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search, color: AppTheme.chevron),
              hintText: l10n.searchHint,
              isDense: true,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.hairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: widget.kind == EntryKind.word
                      ? AppTheme.wordAccent
                      : AppTheme.kanjiAccent,
                  width: 1.5,
                ),
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? Center(
                  child: Text(
                    widget.items.isEmpty
                        ? emptyListMessage(
                            l10n,
                            listId: widget.listId,
                            kind: widget.kind,
                          )
                        : l10n.noSearchResults,
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: shown.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final kanji = shown[index];
                    final reading = kanji.isWord
                        ? kanji.displayReading
                        : kanji.displayKunOn;
                    return _DeckRow(
                      kanji: kanji,
                      reading: reading,
                      meaning: kanji.displayMeaning,
                      isFavorite: widget.isFavorite(kanji.id),
                      onTap: () => context.push(
                        '/kanji/${kanji.id}?list=${Uri.encodeComponent(widget.listId)}',
                      ),
                      onEdit: () => context.push('/edit/${kanji.id}'),
                      onToggleFavorite: () =>
                          widget.onToggleFavorite(kanji.id),
                      editTooltip: kanji.isWord ? l10n.editWord : l10n.editKanji,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// 첫 줄은 일본어와 히라가나, 둘째 줄은 한국어 뜻.
class _DeckRow extends StatelessWidget {
  const _DeckRow({
    required this.kanji,
    required this.reading,
    required this.meaning,
    required this.isFavorite,
    required this.onTap,
    required this.onEdit,
    required this.onToggleFavorite,
    required this.editTooltip,
  });

  final Kanji kanji;
  final String reading;
  final String meaning;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onToggleFavorite;
  final String editTooltip;

  @override
  Widget build(BuildContext context) {
    final quiet = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45);
    final showReading = reading.isNotEmpty && reading != kanji.literal;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        Text(
                          kanji.literal,
                          style: const TextStyle(
                            fontSize: 22,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (showReading) ...[
                          const SizedBox(width: 8),
                          Text(
                            reading,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.2,
                              fontWeight: FontWeight.w400,
                              color: quiet,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meaning,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: editTooltip,
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              onPressed: onToggleFavorite,
              icon: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 목록 탭의 추가 버튼. 그림자는 얕고, 형태는 낮은 알약이다.
class _AddEntryButton extends StatelessWidget {
  const _AddEntryButton({
    required this.label,
    required this.word,
    required this.onPressed,
  });

  final String label;
  final bool word;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = word ? AppTheme.wordAccent : AppTheme.kanjiAccent;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: color,
        shape: const StadiumBorder(),
        shadows: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: color,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: SizedBox(
              height: 44,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add, size: 18, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
