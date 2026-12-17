import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_snackbar.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/study_filter.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/models/study_list.dart';
import '../../shared/widgets/list_name_dialog.dart';
import 'kanji_search_sheet.dart';

/// 목록을 고른 뒤 여는 페이지. 탭 안에 쌓지 않고 push한다.
enum ListOpenTarget { study, deck, quiz }

/// 홈·목록·퀴즈에서 한자/동사 → 목록 순으로 고른다. 고르기 전에는 카드를 열지 않는다.
///
/// 한자/동사는 앱 전역 ([studySessionProvider]).
/// 목록을 고르면 [openAs]에 따라 카드·리스트·퀴즈 페이지를 push한다.
/// [titleOverride]가 있으면 상단에 간단한 타이틀 헤더를 표시한다.
class HomeBrowseBody extends ConsumerWidget {
  const HomeBrowseBody({
    super.key,
    required this.catalog,
    required this.session,
    this.openAs = ListOpenTarget.study,
    this.titleOverride,
  });

  final CatalogState catalog;
  final StudySession session;

  /// 목록 선택 시 열 페이지.
  final ListOpenTarget openAs;

  /// 상단에 표시할 타이틀 (예: "홈", "목록", "퀴즈")
  final String? titleOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!session.hasKind) {
      return const SafeArea(child: _KindStep());
    }
    return SafeArea(
      child: _ListStep(
        catalog: catalog,
        kind: session.kind!,
        openAs: openAs,
        titleOverride: titleOverride,
      ),
    );
  }
}

/// 한자 / 동사 두 장. 고르면 kind만 저장하고 목록 단계로 간다.
class _KindStep extends ConsumerWidget {
  const _KindStep();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/icon/brand_mark.png',
                height: 18,
                filterQuality: FilterQuality.medium,
              ),
              const SizedBox(width: 6),
              Text(
                l10n.appTitle,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF6B7280),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.homeHeadline,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: isDark ? const Color(0xFFF3F4F6) : AppTheme.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.homeLead,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: isDark
                  ? const Color(0xFF9CA3AF)
                  : const Color(0xFF6B7280),
            ),
          ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _KindCard(
                    title: l10n.kindKanji,
                    subtitle: l10n.kindKanjiBlurb,
                    onTap: () => _selectKind(ref, EntryKind.kanji),
                  ),
                  const SizedBox(height: 12),
                  _KindCard(
                    title: l10n.kindWord,
                    subtitle: l10n.kindWordBlurb,
                    word: true,
                    onTap: () => _selectKind(ref, EntryKind.word),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _selectKind(WidgetRef ref, EntryKind kind) {
    // 한자/동사는 앱 전역. 퀴즈만 따로 고르지 않는다.
    ref.read(studySessionProvider.notifier).selectKind(kind);
  }
}

/// 선택한 kind의 시드·내가 추가·즐겨찾기 목록. 장 수를 같이 보여 준다.
class _ListStep extends ConsumerWidget {
  const _ListStep({
    required this.catalog,
    required this.kind,
    required this.openAs,
    this.titleOverride,
  });

  final CatalogState catalog;
  final EntryKind kind;
  final ListOpenTarget openAs;
  final String? titleOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final kindLabel = kind == EntryKind.word ? l10n.kindWord : l10n.kindKanji;
    final subtitle = switch (openAs) {
      ListOpenTarget.study => l10n.pickPracticeList(kindLabel),
      ListOpenTarget.deck => l10n.pickManageList(kindLabel),
      ListOpenTarget.quiz => l10n.pickListTitle(kindLabel),
    };
    final practice = openAs == ListOpenTarget.study;
    final lists = catalog.dropdownLists(
      userTitle: defaultUserListTitle(l10n, kind),
      favoritesTitle: l10n.favorites,
      kind: kind,
    );

    return Column(
      children: [
        _BrowseHeader(
          title: titleOverride ??
              (kind == EntryKind.word ? l10n.kindWord : l10n.kindKanji),
          onBack: () async {
            await ref.read(studySessionProvider.notifier).clearKind();
            if (context.mounted) {
              context.go('/');
            }
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 16, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    softWrap: false,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontSize: 15,
                        ),
                  ),
                ),
              ),
              if (openAs == ListOpenTarget.deck)
                TextButton.icon(
                    onPressed: () => _createList(context, ref),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.inkColor(context),
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(
                      kind == EntryKind.word
                          ? l10n.addDeckWord
                          : l10n.addDeckKanji,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              openAs == ListOpenTarget.deck ? 96 : 24,
            ),
            itemCount: lists.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final list = lists[index];
              final count = catalog.itemsFor(list.id, kind: kind).length;
              final editable =
                  openAs == ListOpenTarget.deck && canEditList(list.id);
              return _ListCard(
                title: list.titleFor(language),
                count: count,
                word: kind == EntryKind.word,
                onTap: () {
                  if (practice && count == 0) {
                    showAppSnackBar(context, message: l10n.emptyPracticeList);
                    return;
                  }
                  final id = Uri.encodeComponent(list.id);
                  final path = switch (openAs) {
                    ListOpenTarget.study => '/study/$id',
                    ListOpenTarget.deck => '/deck/$id',
                    ListOpenTarget.quiz => '/quiz/$id',
                  };
                  context.push(path);
                },
                onRename: editable
                    ? () => _renameList(context, ref, list)
                    : null,
                onDelete: editable
                    ? () => _deleteList(context, ref, list, kind == EntryKind.word)
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 뒤로가기(있으면) + 제목 + 다크 토글.
class _BrowseHeader extends ConsumerWidget {
  const _BrowseHeader({
    required this.title,
    required this.onBack,
  });

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 12, 8),
      child: Row(
        children: [
          if (onBack != null)
            IconButton(
              onPressed: onBack,
              icon: Icon(Icons.home_outlined, color: AppTheme.inkColor(context)),
            )
          else
            const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.inkColor(context),
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          KanjiSearchButton(color: AppTheme.inkColor(context)),
          IconButton(
            onPressed: () => ref.read(studyPrefsProvider.notifier).toggleDark(
                  currentlyDark:
                      Theme.of(context).brightness == Brightness.dark,
                ),
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.dark_mode_outlined
                  : Icons.wb_sunny_outlined,
              color: AppTheme.inkColor(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _KindCard extends StatelessWidget {
  const _KindCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.word = false,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool word;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const radius = BorderRadius.all(Radius.circular(20));
    final border = isDark
        ? const Color(0xFF2E323B)
        : (word ? const Color(0xFFB7DFD3) : const Color(0xFFF3C6D3));
    final badge = isDark
        ? (word ? const Color(0xFF1A3830) : const Color(0xFF3A2229))
        : (word ? AppTheme.wordSoft : AppTheme.kanjiSoft);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                ),
              ],
      ),
      child: Material(
        color: isDark ? const Color(0xFF1E2025) : Colors.white,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            height: 100,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badge,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: word
                      ? const Icon(
                          Icons.menu_book_outlined,
                          color: AppTheme.wordAccent,
                          size: 24,
                        )
                      : const Text(
                          '漢',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.kanjiAccent,
                          ),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? const Color(0xFFF3F4F6)
                              : AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF9CA3AF),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ListCard extends StatelessWidget {
  const _ListCard({
    required this.title,
    required this.count,
    required this.word,
    required this.onTap,
    this.onRename,
    this.onDelete,
  });

  final String title;
  final int count;
  final bool word;
  final VoidCallback onTap;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = AppTheme.modeColors(context, word: word);
    return Material(
      color: isDark ? AppTheme.cardColor(context) : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppTheme.cardLine(context),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Text(
                l10n.reviewCount(count),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: 32,
                height: 32,
                child: onRename != null && onDelete != null
                    ? IconButton(
                        tooltip: l10n.renameList,
                        style: IconButton.styleFrom(
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          minimumSize: const Size(32, 32),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _showListActions(
                          context,
                          title: title,
                          onRename: onRename!,
                          onDelete: onDelete!,
                        ),
                        icon: const Icon(Icons.more_horiz, color: AppTheme.chevron),
                      )
                    : const Center(
                        child: Icon(Icons.chevron_right, color: AppTheme.chevron),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

List<String> _takenNames(
  WidgetRef ref,
  AppLocalizations l10n,
  EntryKind kind, {
  String? excludeId,
}) {
  final catalog = ref.read(catalogControllerProvider).valueOrNull;
  if (catalog == null) {
    return const [];
  }
  return takenDeckNames(
    kind: kind,
    userTitle: defaultUserListTitle(l10n, kind),
    favoritesTitle: l10n.favorites,
    builtin: catalog.builtinLists,
    userDecks: catalog.userDecks,
    userListTitle: catalog.userListTitle,
    excludeId: excludeId,
  );
}

Future<void> _createList(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final kind = ref.read(studySessionProvider).kind;
  if (kind == null) {
    return;
  }
  final name = await askListName(
    context,
    title: kind == EntryKind.word ? l10n.newDeckWord : l10n.newDeckKanji,
    word: kind == EntryKind.word,
    takenNames: _takenNames(ref, l10n, kind),
    duplicateMessage: kind == EntryKind.word
        ? l10n.duplicateDeckWord
        : l10n.duplicateDeckKanji,
  );
  if (name == null) {
    return;
  }
  await ref.read(catalogControllerProvider.notifier).createUserDeck(kind, name);
}

Future<void> _renameList(
  BuildContext context,
  WidgetRef ref,
  StudyList list,
) async {
  final l10n = AppLocalizations.of(context);
  final word = list.kind == EntryKind.word;
  final name = await askListName(
    context,
    title: l10n.renameList,
    word: word,
    initial: list.titleFor(Localizations.localeOf(context).languageCode),
    takenNames: _takenNames(ref, l10n, list.kind, excludeId: list.id),
    duplicateMessage: word ? l10n.duplicateDeckWord : l10n.duplicateDeckKanji,
  );
  if (name == null) {
    return;
  }
  await ref.read(catalogControllerProvider.notifier).renameUserList(list.id, name);
}

Future<void> _showListActions(
  BuildContext context, {
  required String title,
  required VoidCallback onRename,
  required VoidCallback onDelete,
}) {
  final l10n = AppLocalizations.of(context);
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final ink = isDark ? Colors.white : const Color(0xFF1F2937);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: false,
    backgroundColor: isDark ? const Color(0xFF1E2025) : Colors.white,
    elevation: 0,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(sheetContext),
                      borderRadius: BorderRadius.circular(12),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.close,
                          size: 20,
                          color: Color(0xFF9CA3AF),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    _ListActionCard(
                      icon: Icons.edit_outlined,
                      label: l10n.renameList,
                      color: ink,
                      background: isDark
                          ? const Color(0xFF2A2D33)
                          : const Color(0xFFF4F5F7),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        onRename();
                      },
                    ),
                    const SizedBox(height: 10),
                    _ListActionCard(
                      icon: Icons.delete_outline,
                      label: l10n.deleteList,
                      color: const Color(0xFFDC2626),
                      background: isDark
                          ? const Color(0xFF3A2224)
                          : const Color(0xFFFEF2F2),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        onDelete();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ListActionCard extends StatelessWidget {
  const _ListActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          height: 50,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 14),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _deleteList(
  BuildContext context,
  WidgetRef ref,
  StudyList list,
  bool word,
) async {
  final controller = ref.read(catalogControllerProvider.notifier);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => _DeleteListDialog(
      name: list.titleFor(Localizations.localeOf(context).languageCode),
      count: controller.userCardCount(list.id),
      word: word,
    ),
  );
  if (confirmed != true) {
    return;
  }
  await controller.deleteUserList(list.id);
}

/// 한 줄을 넘치면 글자를 줄여 칸 안에 맞춘다.
class _ShrinkText extends StatelessWidget {
  const _ShrinkText(this.text, {required this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(text, maxLines: 1, style: style),
    );
  }
}

/// 목록과 안의 단어를 함께 지울지 묻는다. 삭제면 true.
class _DeleteListDialog extends StatelessWidget {
  const _DeleteListDialog({
    required this.name,
    required this.count,
    required this.word,
  });

  final String name;
  final int count;
  final bool word;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = word ? AppTheme.wordAccent : AppTheme.kanjiAccent;
    final titleStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white : AppTheme.ink,
        );
    return Dialog(
      backgroundColor: isDark ? const Color(0xFF1E2025) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ShrinkText(l10n.deleteListTitle(name), style: titleStyle),
            if (count > 0) ...[
              const SizedBox(height: 8),
              Text(
                l10n.deleteListBody(
                  word ? l10n.kindWord : l10n.kindKanji,
                  count,
                ),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.delete),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF6B7280),
                padding: EdgeInsets.zero,
                minimumSize: const Size.fromHeight(36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
          ],
        ),
      ),
    );
  }
}

