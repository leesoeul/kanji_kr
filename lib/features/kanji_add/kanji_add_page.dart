import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_snackbar.dart';
import '../../core/kana.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/study_filter.dart';
import '../../core/services/ai_service.dart';
import '../../core/services/dictionary_db_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/models/kanji.dart';
import '../../shared/models/reading.dart';
import '../../shared/models/study_list.dart';
import '../../shared/widgets/list_pick_sheet.dart';

/// `/add`와 `/edit/:id`를 같은 폼으로 처리한다.
///
/// 추가는 한자/단어 세그먼트를 고를 수 있고, 홈에서 동사를 보고 있었으면 단어로 시작한다.
/// 시드 카드는 수정만 되고 삭제(휴지통)는 사용자 추가분만.
class KanjiAddPage extends ConsumerStatefulWidget {
  const KanjiAddPage({
    super.key,
    this.kanjiId,
    this.listId,
    this.initialQuery,
    this.initialKind,
  });

  final String? kanjiId;

  /// 덱 안에서 열었을 때 카드가 들어갈 목록. 없으면 내가 추가.
  final String? listId;

  /// 검색 탭에서 넘어온 검색어. 한글이면 뜻 칸, 아니면 글자 칸에 채운다.
  final String? initialQuery;
  final EntryKind? initialKind;

  @override
  ConsumerState<KanjiAddPage> createState() => _KanjiAddPageState();
}

class _KanjiAddPageState extends ConsumerState<KanjiAddPage> {
  final _formKey = GlobalKey<FormState>();
  final _literal = TextEditingController();
  final _meaning = TextEditingController();
  final _onYomi = TextEditingController();
  final _kunYomi = TextEditingController();
  final _reading = TextEditingController();
  final _exampleJp = TextEditingController();
  final _exampleKo = TextEditingController();
  bool _saving = false;
  bool _prefilled = false;
  bool _kindInited = false;
  EntryKind _kind = EntryKind.kanji;
  int _formNonce = 0;
  Kanji? _original;

  bool get _isEditing => widget.kanjiId != null;

  bool get _isWord => _kind == EntryKind.word;

  @override
  void initState() {
    super.initState();
    // 텍스트 변경 시 AI 아이콘 표시를 위한 리스너
    _literal.addListener(_updateUi);
    _meaning.addListener(_updateUi);
    _reading.addListener(_updateUi);
  }

  void _updateUi() {
    setState(() {});
  }

  @override
  void dispose() {
    _literal.removeListener(_updateUi);
    _meaning.removeListener(_updateUi);
    _reading.removeListener(_updateUi);
    _literal.dispose();
    _meaning.dispose();
    _onYomi.dispose();
    _kunYomi.dispose();
    _reading.dispose();
    _exampleJp.dispose();
    _exampleKo.dispose();
    super.dispose();
  }

  /// 수정 진입 시 기존 카드를 폼에 채운다. 음독은 히라가나로 보여 준다.
  void _prefill(Kanji kanji) {
    _original = kanji;
    _kind = kanji.kind == EntryKind.word ? EntryKind.word : EntryKind.kanji;
    _literal.text = kanji.literal;
    _meaning.text = kanji.koreanMeaning.isNotEmpty
        ? kanji.koreanMeaning
        : kanji.meaningsKo.join(', ');
    _onYomi.text =
        kanji.onYomi.map((item) => katakanaToHiragana(item.kana)).join('、');
    _kunYomi.text = kanji.kunYomi.map((item) => item.kana).join('、');
    _reading.text = kanji.reading;
    if (kanji.examples.isNotEmpty) {
      _exampleJp.text = kanji.examples.first.jp;
      _exampleKo.text = kanji.examples.first.ko;
    }
    _prefilled = true;
    _kindInited = true;
  }

  /// 추가 화면에서 홈이 동사면 단어 폼으로 시작한다.
  void _initKind() {
    if (_kindInited || _isEditing) {
      return;
    }
    final session = ref.read(studySessionProvider);
    final kind = widget.initialKind ?? session.kind;
    if (kind == EntryKind.word) {
      _kind = EntryKind.word;
    }
    final query = widget.initialQuery?.trim() ?? '';
    if (query.isNotEmpty) {
      final target =
          RegExp(r'[가-힣ㄱ-ㅎㅏ-ㅣ]').hasMatch(query) ? _meaning : _literal;
      target.text = query;
    }
    _kindInited = true;
  }

  Widget? _aiButton(AppLocalizations l10n, TextEditingController controller) {
    if (controller.text.trim().isEmpty) {
      return null;
    }
    return IconButton(
      tooltip: l10n.aiAutocomplete,
      color: _isWord ? AppTheme.wordAccent : AppTheme.kanjiAccent,
      onPressed: () => _openAiSuggestions(l10n, controller.text),
      icon: const Icon(Icons.auto_awesome, size: 20),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catalog = ref.watch(catalogControllerProvider).valueOrNull;
    if (_isEditing && !_prefilled && catalog != null) {
      final existing = catalog.byId(widget.kanjiId!);
      if (existing != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _prefilled) {
            return;
          }
          setState(() => _prefill(existing));
        });
      }
    }
    if (!_isEditing && !_kindInited && catalog != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _kindInited) {
          return;
        }
        setState(_initKind);
      });
    }

    if (_isEditing && catalog == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_isEditing && _original == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_isWord ? l10n.editWord : l10n.editKanji),
        ),
        body: const Center(child: Text('—')),
      );
    }

    final point = _isWord ? AppTheme.wordAccent : AppTheme.kanjiAccent;
    final pageBg = AppTheme.screenBackground(context);
    final page = Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: pageBg,
        title: Text(
          _isEditing
              ? (_isWord ? l10n.editWord : l10n.editKanji)
              : (_isWord ? l10n.addWord : l10n.addKanji),
        ),
        actions: [
          // 초기화 버튼 (추가 모드에서만 표시)
          if (!_isEditing)
            IconButton(
              tooltip: l10n.resetForm,
              onPressed: () => _resetForm(l10n),
              icon: const Icon(Icons.refresh),
            ),
          // 시드 한자는 삭제 불가. 사용자 추가분만 휴지통.
          if (_isEditing && _original?.isUserAdded == true)
            IconButton(
              tooltip: l10n.delete,
              onPressed: () => _delete(l10n),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        // 저장으로 경고가 뜬 뒤에는 입력·AI 채움이 바로 다시 검사되게 한다.
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: ListView(
          key: ValueKey(_formNonce),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          children: [
            if (!_isEditing &&
                (widget.initialKind == null || widget.initialQuery != null)) ...[
              _KindSwitch(
                kind: _kind,
                accent: point,
                kanjiLabel: l10n.kindKanji,
                wordLabel: l10n.kindWord,
                onChanged: (next) {
                  if (next == _kind) {
                    return;
                  }
                  setState(() {
                    _kind = next;
                    _formNonce++;
                  });
                },
              ),
              const SizedBox(height: 16),
            ],
            _LabeledField(
              key: ValueKey('literal-$_kind'),
              label: _isWord ? l10n.surfaceLabel : l10n.literalLabel,
              requiredMark: l10n.requiredFieldMark,
              accent: point,
              controller: _literal,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600),
              maxLength: 12,
              suffix: _aiButton(l10n, _literal),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n.requiredField;
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            _LabeledField(
              key: const ValueKey('meaning'),
              label: l10n.koreanMeaning,
              requiredMark: l10n.requiredFieldMark,
              accent: point,
              controller: _meaning,
              hint: _isWord ? l10n.meaningHintWord : l10n.meaningHint,
              maxLength: 18,
              suffix: _aiButton(l10n, _meaning),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n.requiredField;
                }
                return null;
              },
            ),
            if (_isWord) ...[
              const SizedBox(height: 12),
              _LabeledField(
                key: const ValueKey('reading'),
                label: l10n.readingLabel,
                requiredMark: l10n.requiredFieldMark,
                accent: point,
                controller: _reading,
                hint: l10n.readingHint,
                maxLength: 18,
                suffix: _aiButton(l10n, _reading),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.requiredField;
                  }
                  return null;
                },
              ),
            ] else ...[
              const SizedBox(height: 12),
              _LabeledField(
                key: const ValueKey('on'),
                label: l10n.onYomi,
                accent: point,
                controller: _onYomi,
                hint: l10n.onYomiHint,
                maxLength: 18,
              ),
              const SizedBox(height: 12),
              _LabeledField(
                key: const ValueKey('kun'),
                label: l10n.kunYomi,
                accent: point,
                controller: _kunYomi,
                hint: l10n.kunYomiHint,
                maxLength: 18,
              ),
            ],
            const SizedBox(height: 12),
            _LabeledField(
              key: const ValueKey('example-jp'),
              label: l10n.exampleJp,
              accent: point,
              controller: _exampleJp,
              maxLength: 28,
            ),
            const SizedBox(height: 12),
            _LabeledField(
              key: const ValueKey('example-ko'),
              label: l10n.exampleKo,
              accent: point,
              controller: _exampleKo,
              maxLength: 36,
            ),
          ],
        ),
      ),
      bottomNavigationBar: ColoredBox(
        color: pageBg,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _saving ? null : () => _save(l10n),
                style: FilledButton.styleFrom(
                  backgroundColor: point,
                  foregroundColor: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(l10n.save),
              ),
            ),
          ),
        ),
      ),
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaces = isDark ? const Color(0xFF1E1E20) : Colors.white;
    final line = isDark ? const Color(0xFF2E2E32) : null;
    final scheme = Theme.of(context).colorScheme.copyWith(
      primary: point,
      secondary: point,
      surfaceTint: Colors.transparent,
      outline: line,
      outlineVariant: line,
      surfaceContainerLowest: isDark || _isWord ? surfaces : null,
      surfaceContainerLow: isDark || _isWord ? surfaces : null,
      surfaceContainer: isDark || _isWord ? surfaces : null,
      surfaceContainerHigh: isDark || _isWord ? surfaces : null,
      surfaceContainerHighest: isDark || _isWord ? surfaces : null,
    );
    return Theme(
      data: Theme.of(context).copyWith(
        hoverColor: isDark ? Colors.transparent : null,
        cardColor: isDark || _isWord ? surfaces : null,
        colorScheme: scheme,
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: point,
          selectionColor: point.withValues(alpha: 0.28),
          selectionHandleColor: point,
        ),
      ),
      child: page,
    );
  }

  Future<void> _save(AppLocalizations l10n) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    // 목록 상세에서 열었으면 그 목록에 바로 넣는다. 그 외에는 바텀시트로 고른다.
    (String, String)? target;
    if (!_isEditing) {
      final presetId = widget.listId;
      target = presetId != null && presetId.isNotEmpty
          ? (presetId, _titleForList(presetId, l10n))
          : await showListPickSheet(
              context,
              ref,
              kind: _kind,
              literal: _literal.text.trim(),
            );
      if (target == null || !mounted) {
        return;
      }
    }
    setState(() => _saving = true);
    final literal = _literal.text.trim();
    final meaning = _meaning.text.trim();
    final exampleJp = _exampleJp.text.trim();
    final exampleKo = _exampleKo.text.trim();
    final examples = exampleJp.isEmpty && exampleKo.isEmpty
        ? const <KanjiExample>[]
        : [
            KanjiExample(
              jp: exampleJp,
              // 폼에 kana 칸이 없어서, 수정 시 기존 값을 유지한다.
              kana: _original?.examples.isNotEmpty == true
                  ? _original!.examples.first.kana
                  : '',
              ko: exampleKo,
            ),
          ];
    final readingsOn =
        _isWord ? const <Reading>[] : _parseReadings(_onYomi.text);
    final readingsKun =
        _isWord ? const <Reading>[] : _parseReadings(_kunYomi.text);
    final reading = _isWord ? _reading.text.trim() : '';
    final Kanji kanji;
    if (_isEditing && _original != null) {
      kanji = _original!.copyWith(
        literal: literal,
        koreanMeaning: meaning,
        meaningsKo: [meaning],
        onYomi: readingsOn,
        kunYomi: readingsKun,
        examples: examples,
        kind: _kind,
        reading: reading,
      );
    } else {
      final listId = target!.$1;
      kanji = Kanji(
        // 내가 추가는 기존 id 규칙을 그대로 쓴다. 다른 목록은 목록 id를 넣어 같은 글자도 따로 둔다.
        id: listId == ListIds.user
            ? Kanji.userIdFor(literal, kind: _kind)
            : '${_isWord ? 'user_word' : 'user_kanji'}_${listId}_$literal',
        literal: literal,
        jlpt: 'USER',
        strokeCount: 0,
        koreanMeaning: meaning,
        meaningsKo: [meaning],
        onYomi: readingsOn,
        kunYomi: readingsKun,
        examples: examples,
        kind: _kind,
        listId: listId,
        reading: reading,
        isUserAdded: true,
      );
    }
    final notifier = ref.read(catalogControllerProvider.notifier);
    final error = _isEditing
        ? await notifier.updateKanji(kanji)
        : await notifier.addUserKanji(kanji);
    if (error == null && !_isEditing && target?.$1 == ListIds.favorites) {
      await notifier.toggleFavorite(kanji.id);
    }
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (error != null) {
      showAppSnackBar(context, message: l10n.alreadyExists);
      return;
    }
    showAppSnackBar(
      context,
      message: target == null ? l10n.saved : l10n.addedToList(target.$2),
    );
    context.pop();
  }

  /// 목록 상세에서 넘어온 id의 표시 이름. 없으면 id를 그대로 쓴다.
  String _titleForList(String id, AppLocalizations l10n) {
    final catalog = ref.read(catalogControllerProvider).valueOrNull;
    if (catalog == null) {
      return id;
    }
    for (final deck in catalog.userDecks) {
      if (deck.id == id) {
        return deck.title;
      }
    }
    final language = Localizations.localeOf(context).languageCode;
    final lists = catalog.dropdownLists(
      userTitle: defaultUserListTitle(l10n, _kind),
      favoritesTitle: l10n.favorites,
      kind: _kind,
    );
    return catalog.listById(id, dropdown: lists)?.titleFor(language) ?? id;
  }

  /// 폼의 모든 입력 사항을 초기화한다.
  Future<void> _resetForm(AppLocalizations l10n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        final accent = _isWord ? AppTheme.wordAccent : AppTheme.kanjiAccent;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E2025) : Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Text(l10n.resetForm),
          content: Text(l10n.resetFormConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF6B7280),
              ),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: Text(l10n.resetForm),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() {
      _literal.clear();
      _meaning.clear();
      _onYomi.clear();
      _kunYomi.clear();
      _reading.clear();
      _exampleJp.clear();
      _exampleKo.clear();
    });
    // 비운 칸을 다시 필수로 경고하지 않는다.
    _formKey.currentState?.clearError();
  }

  Future<void> _delete(AppLocalizations l10n) async {
    final original = _original;
    if (original == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        final accent = _isWord ? AppTheme.wordAccent : AppTheme.kanjiAccent;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E2025) : Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Text(l10n.delete),
          content: Text(l10n.deleteKanjiConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF6B7280),
              ),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: Text(l10n.delete),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await ref
        .read(catalogControllerProvider.notifier)
        .deleteUserKanji(original.id);
    if (mounted) {
      context.pop();
    }
  }

  /// `,` `、` `/` 공백으로 여러 읽기를 받는다.
  List<Reading> _parseReadings(String raw) {
    return raw
        .split(RegExp(r'[,、/\s]+'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .map((kana) => Reading(kana: kana))
        .toList();
  }

  /// AI 자동완성 다이얼로그를 연다. 누른 칸의 글만 보낸다.
  Future<void> _openAiSuggestions(AppLocalizations l10n, String source) async {
    // 키보드 닫기
    FocusScope.of(context).unfocus();

    final inputText = source.trim();

    if (inputText.isEmpty) {
      showAppSnackBar(context, message: '입력된 텍스트가 없습니다');
      return;
    }

    // 로딩 표시
    final accent = AppTheme.tone(context, word: _isWord).accent;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final base = Theme.of(dialogContext);
        return Theme(
          data: base.copyWith(
            cardColor: Colors.white,
            colorScheme: base.colorScheme.copyWith(
              surfaceTint: Colors.transparent,
              surfaceContainerLowest: Colors.white,
              surfaceContainerLow: Colors.white,
              surfaceContainer: Colors.white,
              surfaceContainerHigh: Colors.white,
            ),
          ),
          child: Center(
            child: Material(
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: accent),
                    const SizedBox(height: 16),
                    Text(
                      l10n.aiLoadingSuggestions,
                      style: const TextStyle(color: AppTheme.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    List<Kanji> suggestions;

    try {
      // 실제 AI API 호출
      final aiService = AiService();
      suggestions = await aiService.getSuggestions(
        text: inputText,
        kind: _kind,
      );
    } catch (e) {
      debugPrint('AI API 호출 실패: $e');
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
      if (!mounted) {
        return;
      }
      final retry = await showDialog<bool>(
        context: context,
        builder: (context) => _AiConnectionDialog(l10n: l10n, word: _isWord),
      );
      if (retry == true && mounted) {
        await _openAiSuggestions(l10n, source);
      }
      return;
    }

    suggestions = await _overlayDictionary(suggestions);
    if (!_isWord) {
      suggestions = suggestions.where(_isSingleKanji).toList();
    }

    if (!mounted) {
      return;
    }

    // 로딩 다이얼로그 닫기
    Navigator.of(context).pop();

    if (suggestions.isEmpty) {
      showAppSnackBar(context, message: '추천된 한자가 없습니다');
      return;
    }

    // AI 추천 카드 다이얼로그 열기
    if (!mounted) {
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) => _AiSuggestionsDialog(
        suggestions: suggestions,
        onSelectSuggestion: (suggestion) => _fillFormWithSuggestion(suggestion),
        l10n: l10n,
        word: _isWord,
      ),
    );
  }

  /// 한자 추천은 한 글자만 남긴다. 空腹 같은 단어는 뺀다.
  bool _isSingleKanji(Kanji suggestion) {
    final runes = suggestion.literal.trim().runes.toList();
    if (runes.length != 1) {
      return false;
    }
    final code = runes.first;
    return (code >= 0x3400 && code <= 0x4DBF) ||
        (code >= 0x4E00 && code <= 0x9FFF) ||
        (code >= 0xF900 && code <= 0xFAFF);
  }

  /// 사전에 있는 글자는 뜻·읽기·획수를 사전 값으로 바꾼다. 예문은 그대로 둔다.
  Future<List<Kanji>> _overlayDictionary(List<Kanji> suggestions) async {
    final DictionaryDbService db;
    try {
      db = await ref.read(dictionaryDbProvider.future);
    } catch (e) {
      debugPrint('사전 DB를 열지 못해 추천 원문을 사용: $e');
      return suggestions;
    }
    final merged = <Kanji>[];
    for (final suggestion in suggestions) {
      final entry = await db.entryForLiteral(suggestion.literal, suggestion.kind);
      merged.add(entry?.overlaySuggestion(suggestion) ?? suggestion);
    }
    return merged;
  }

  /// 선택한 추천 카드로 폼을 채운다.
  void _fillFormWithSuggestion(Kanji suggestion) {
    setState(() {
      _literal.text = suggestion.literal;
      _meaning.text = _withoutPosLabel(suggestion.koreanMeaning);

      if (_isWord) {
        _reading.text = suggestion.reading;
      } else {
        _onYomi.text = suggestion.onYomi.map((r) => r.kana).join('、');
        _kunYomi.text = suggestion.kunYomi.map((r) => r.kana).join('、');
      }

      if (suggestion.examples.isNotEmpty) {
        _exampleJp.text = suggestion.examples.first.jp;
        _exampleKo.text = suggestion.examples.first.ko;
      }
    });

    // 비어 있어서 떠 있던 필수 경고를 채운 값으로 바로 다시 판정한다.
    _formKey.currentState?.validate();

    // 다이얼로그 닫기
    Navigator.of(context).pop();
  }
}

/// 한자/단어 전환. 회색 트랙 위에 흰 탭만 떠 있다.
class _KindSwitch extends StatelessWidget {
  const _KindSwitch({
    required this.kind,
    required this.accent,
    required this.kanjiLabel,
    required this.wordLabel,
    required this.onChanged,
  });

  final EntryKind kind;
  final Color accent;
  final String kanjiLabel;
  final String wordLabel;
  final ValueChanged<EntryKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2025) : const Color(0xFFE5E7EB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final entry in [EntryKind.kanji, EntryKind.word])
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(entry),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: kind == entry
                        ? (isDark
                            ? (entry == EntryKind.word
                                ? const Color(0xFF1A3830)
                                : const Color(0xFF3A2229))
                            : Colors.white)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: kind == entry && !isDark
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    entry == EntryKind.kanji ? kanjiLabel : wordLabel,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight:
                          kind == entry ? FontWeight.w700 : FontWeight.w500,
                      color: kind == entry
                          ? (isDark
                              ? (entry == EntryKind.word
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFFF472B6))
                              : accent)
                          : (isDark
                              ? const Color(0xFF9CA3AF)
                              : const Color(0xFF6B7280)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 라벨 아래 흰 박스 입력칸.
class _LabeledField extends StatelessWidget {
  const _LabeledField({
    super.key,
    required this.label,
    required this.accent,
    required this.controller,
    this.requiredMark,
    this.hint,
    this.maxLength,
    this.suffix,
    this.validator,
    this.textAlign = TextAlign.start,
    this.style,
  });

  final String label;
  final Color accent;
  final TextEditingController controller;
  final String? requiredMark;
  final String? hint;
  final int? maxLength;
  final Widget? suffix;
  final String? Function(String?)? validator;
  final TextAlign textAlign;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = isDark ? const Color(0xFF1E1E20) : Colors.white;
    final idleBorder = isDark ? const Color(0xFF2E2E32) : AppTheme.hairline;
    OutlineInputBorder box(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : const Color(0xFF374151),
            ),
            children: [
              if (requiredMark != null)
                TextSpan(
                  text: ' $requiredMark',
                  style: TextStyle(color: accent),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          cursorColor: accent,
          textAlign: textAlign,
          style: (style ?? const TextStyle()).copyWith(
            color: isDark ? const Color(0xFFF3F4F6) : style?.color,
          ),
          maxLength: maxLength,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            filled: true,
            fillColor: fill,
            hoverColor: Colors.transparent,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            suffixIcon: suffix,
            border: box(idleBorder),
            enabledBorder: box(idleBorder),
            focusedBorder: box(accent, 1.5),
            errorBorder: box(const Color(0xFFE11D48)),
            focusedErrorBorder: box(const Color(0xFFE11D48), 1.5),
          ),
        ),
      ],
    );
  }
}

/// 추천 요청이 네트워크에서 실패했을 때. 다시 시도하면 같은 입력으로 재요청한다.
class _AiConnectionDialog extends StatelessWidget {
  const _AiConnectionDialog({required this.l10n, required this.word});

  final AppLocalizations l10n;
  final bool word;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = word ? AppTheme.wordAccent : AppTheme.kanjiAccent;
    return Dialog(
      backgroundColor: isDark ? const Color(0xFF1E2025) : Colors.white,
      surfaceTintColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              color: Color(0xFF9CA3AF),
              size: 40,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.aiConnectionTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isDark ? const Color(0xFFF3F4F6) : AppTheme.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.aiConnectionError,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  l10n.aiRetry,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// AI 추천 카드 다이얼로그 - 플래시카드 스타일로 3개 보여주기
class _AiSuggestionsDialog extends StatefulWidget {
  const _AiSuggestionsDialog({
    required this.suggestions,
    required this.onSelectSuggestion,
    required this.l10n,
    required this.word,
  });

  final List<Kanji> suggestions;
  final Function(Kanji) onSelectSuggestion;
  final AppLocalizations l10n;
  final bool word;

  @override
  State<_AiSuggestionsDialog> createState() => _AiSuggestionsDialogState();
}

class _AiSuggestionsDialogState extends State<_AiSuggestionsDialog> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.word ? AppTheme.wordAccent : AppTheme.kanjiAccent;
    final ink = AppTheme.inkColor(context);
    return Dialog(
      backgroundColor: AppTheme.screenBackground(context),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 헤더
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, color: accent),
                  const SizedBox(width: 8),
                  Text(
                    widget.l10n.aiSuggestions,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, color: ink),
                  ),
                ],
              ),
            ),
            // 카드 페이지뷰
            Expanded(
              child: PageView.builder(
                // 웹 기본값은 마우스 드래그를 막는다.
                scrollBehavior: const MaterialScrollBehavior().copyWith(
                  dragDevices: PointerDeviceKind.values.toSet(),
                ),
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                itemCount: widget.suggestions.length,
                itemBuilder: (context, index) {
                  final kanji = widget.suggestions[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _SuggestionCard(
                      kanji: kanji,
                      l10n: widget.l10n,
                    ),
                  );
                },
              ),
            ),
            // 페이지 인디케이터 (점)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.suggestions.length,
                  // 점 자체는 작아서 누르는 영역을 넓게 둔다.
                  (index) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _pageController.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _currentIndex == index
                              ? accent
                              : const Color(0xFFD1D5DB),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // [이 내용으로 채우기] 버튼
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    widget
                        .onSelectSuggestion(widget.suggestions[_currentIndex]);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    widget.l10n.fillWithThis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 추천 카드 - 플래시카드와 유사한 스타일
class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.kanji,
    required this.l10n,
  });

  final Kanji kanji;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: isDark ? AppTheme.cardColor(context) : const Color(0xFFF4F5F7),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppTheme.cardLine(context),
            ),
          ),
          child: Container(
            height: 135,
            width: double.infinity,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                kanji.literal,
                maxLines: 1,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: AppTheme.inkColor(context),
                      fontWeight: FontWeight.w500,
                      fontSize: kanji.isWord ? 56 : 72,
                    ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Flexible(
          child: SingleChildScrollView(
            child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Theme.of(context).colorScheme.surfaceContainerHighest
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 뜻
                _InfoRow(
                  label: l10n.koreanMeaning,
                  value: _withoutPosLabel(kanji.koreanMeaning),
                  highlight: true,
                ),
                const SizedBox(height: 8),
                // 읽기 (단어) 또는 음독/훈독 (한자)
                if (kanji.isWord)
                  _InfoRow(
                    label: l10n.readingLabel,
                    value: kanji.reading,
                  )
                else ...[
                  _InfoRow(
                    label: l10n.onYomi,
                    value: kanji.onYomi.take(3).map((r) => r.kana).join('、'),
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    label: l10n.kunYomi,
                    value: kanji.kunYomi.take(3).map((r) => r.kana).join('、'),
                  ),
                ],
                // 예문
                if (kanji.examples.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    l10n.examples,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    kanji.examples.first.jp,
                    style: const TextStyle(fontSize: 14),
                  ),
                  Text(
                    kanji.examples.first.ko,
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ],
            ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 뜻에 붙은 품사 표기만 뺀다. `명사:`는 맨 앞, `(명사)`는 어디 있든.
String _withoutPosLabel(String value) {
  const pos = r'명사|동사|형용사|형용동사|부사|감탄사|대명사|수사|관형사|연체사|'
      r'접속사|조사|조동사|접두사|접미사|조수사';
  final stripped = value
      .replaceFirst(RegExp('^\\s*(?:$pos)\\s*[:：]\\s*'), '')
      .replaceAll(RegExp('[(（]\\s*(?:$pos)\\s*[)）]'), '');
  return stripped.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
}

/// 정보 행 (레이블: 값)
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            '$label:',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color:
                      Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '—' : value,
            style: TextStyle(
              fontSize: highlight ? 18 : 15,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
              color: highlight ? AppTheme.inkColor(context) : null,
            ),
          ),
        ),
      ],
    );
  }
}
