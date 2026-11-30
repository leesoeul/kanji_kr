import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_snackbar.dart';
import '../../core/kana.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/study_filter.dart';
import '../../core/theme/app_theme.dart';
import '../../features/study/home_pickers.dart';
import '../../shared/models/kanji.dart';
import '../../shared/models/study_list.dart';
import 'quiz_builder.dart';

/// 목록을 고르면 퀴즈 모드 선택 화면이 나타나고, 사용자가 "시작" 버튼을 눌러 퀴즈를 시작한다.
class QuizPage extends ConsumerStatefulWidget {
  const QuizPage({super.key, this.listId});

  /// `/quiz/:listId`. 없으면 탭의 목록 고르기 화면이다.
  final String? listId;

  @override
  ConsumerState<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends ConsumerState<QuizPage> {
  QuizMode _mode = QuizMode.meaning;

  /// 목록 전체에서 만든 문항. 화면에는 [_setStart]부터 20개씩만 낸다.
  List<QuizQuestion> _allQuestions = const [];

  /// 틀린 문제만 다시 푸는 동안의 문항. 원래 세트 위치는 그대로 둔다.
  List<QuizQuestion>? _retryQuestions;

  /// 오답 보기를 뽑을 목록. 틀린 문제만 다시 풀 때도 쓴다.
  List<Kanji> _pool = const [];
  int _setStart = 0;
  int _index = 0;

  /// 고른 보기. 아직 안 골랐으면 null, "잘 모르겠어요"는 -1.
  int? _picked;
  int _correctCount = 0;
  List<QuizQuestion> _wrongAnswers = const [];
  bool _playing = false;
  bool _showReading = false;

  List<QuizQuestion> get _questions {
    final retry = _retryQuestions;
    if (retry != null) {
      return retry;
    }
    final end = _setStart + kQuizSetSize;
    return _allQuestions.sublist(
      _setStart,
      end < _allQuestions.length ? end : _allQuestions.length,
    );
  }

  void _begin() {
    final catalog = ref.read(catalogControllerProvider).valueOrNull;
    if (catalog == null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final kind = ref.read(studySessionProvider).kind;
    final lists = catalog.dropdownLists(
      userTitle: defaultUserListTitle(l10n, kind),
      favoritesTitle: l10n.favorites,
      kind: kind,
    );
    final listId = resolveListId(widget.listId ?? '', lists);
    final pool = catalog.itemsFor(listId, kind: kind);
    final questions = buildQuiz(items: pool, mode: _mode);
    if (questions.isEmpty) {
      // 카드는 4장 이상이어도 뜻이 겹치면 서로 다른 보기 4개를 못 만든다.
      showAppSnackBar(context, message: l10n.quizEmpty(kQuizChoiceCount));
    }
    setState(() {
      _pool = pool;
      _allQuestions = questions;
      _retryQuestions = null;
      _setStart = 0;
      _startSet();
      _playing = questions.isNotEmpty;
    });
  }

  /// 틀린 문제만 다시 만든다. 오답 보기는 원래 목록에서 뽑는다.
  void _retryWrong() {
    final questions = buildQuiz(
      items: _pool,
      prompts: [for (final wrong in _wrongAnswers) wrong.prompt],
      mode: _mode,
    );
    if (questions.isEmpty) {
      showAppSnackBar(
        context,
        message: AppLocalizations.of(context).quizEmpty(kQuizChoiceCount),
      );
      return;
    }
    setState(() {
      _retryQuestions = questions;
      _startSet();
      _playing = true;
    });
  }

  void _nextSet() {
    setState(() {
      _retryQuestions = null;
      _setStart += kQuizSetSize;
      _startSet();
      _playing = true;
    });
  }

  void _startSet() {
    _index = 0;
    _picked = null;
    _correctCount = 0;
    _wrongAnswers = [];
    _showReading = false;
  }

  /// [choice]가 null이면 "잘 모르겠어요". 이미 답했으면 무시한다.
  void _answer(int? choice) {
    if (_picked != null) {
      return;
    }
    final question = _questions[_index];
    final correct = choice != null && choice == question.correctIndex;
    setState(() {
      _picked = choice ?? -1;
      if (correct) {
        _correctCount += 1;
      } else {
        _wrongAnswers = [..._wrongAnswers, question];
      }
    });
  }

  Widget _choiceRow(QuizQuestion question, int row, bool answered, Tone tone) {
    return Row(
      children: [
        for (final column in [0, 1]) ...[
          if (column == 1) const SizedBox(width: 10),
          Expanded(
            child: _ChoiceCard(
              label: question.choices[row * 2 + column],
              kanji: question.choiceKanji[row * 2 + column],
              tone: tone,
              revealed: answered,
              correct:
                  answered && row * 2 + column == question.correctIndex,
              wrong: answered &&
                  _picked == row * 2 + column &&
                  row * 2 + column != question.correctIndex,
              onTap: () => _answer(row * 2 + column),
            ),
          ),
        ],
      ],
    );
  }

  void _next() {
    if (_index >= _questions.length - 1) {
      setState(() => _playing = false);
      return;
    }
    setState(() {
      _index += 1;
      _picked = null;
      _showReading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(studySessionProvider);
    final asyncCatalog = ref.watch(catalogControllerProvider);
    final playingDeck = widget.listId != null;
    final pageBg = AppTheme.screenBackground(context);

    return PopScope(
      canPop: playingDeck || !session.hasKind,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || playingDeck) {
          return;
        }
        if (session.hasKind) {
          ref.read(studySessionProvider.notifier).clearKind();
          context.go('/');
        }
      },
      child: Scaffold(
        backgroundColor: pageBg,
        appBar: playingDeck
            ? AppBar(
                backgroundColor: pageBg,
                foregroundColor: AppTheme.inkColor(context),
                surfaceTintColor: Colors.transparent,
                title: Text(l10n.quizTitle),
              )
            : null,
        body: asyncCatalog.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('$error')),
          data: (catalog) {
            if (!playingDeck) {
              return HomeBrowseBody(
                catalog: catalog,
                session: session,
                isDark: ref.watch(studyPrefsProvider).isDark,
                openAs: ListOpenTarget.quiz,
                titleOverride: l10n.quizTitle,
              );
            }
            final lists = catalog.dropdownLists(
              userTitle: defaultUserListTitle(l10n, session.kind),
              favoritesTitle: l10n.favorites,
              kind: session.kind,
            );
            final listId = resolveListId(widget.listId!, lists);
            final items = catalog.itemsFor(listId, kind: session.kind);
            return _body(context, l10n, items);
          },
        ),
      ),
    );
  }

  String _guide(AppLocalizations l10n, QuizQuestion question) {
    if (question.mode == QuizMode.meaning) {
      return l10n.quizGuideMeaning;
    }
    return l10n.quizGuideLiteral(
      question.prompt.isWord ? l10n.kindWord : l10n.kindKanji,
    );
  }

  Widget _body(
    BuildContext context,
    AppLocalizations l10n,
    List<Kanji> items,
  ) {
    final word = ref.watch(studySessionProvider).kind == EntryKind.word;
    final tone = AppTheme.tone(context, word: word);
    if (_questions.isNotEmpty && !_playing) {
      final remaining = _allQuestions.length - (_setStart + kQuizSetSize);
      return _ResultView(
        l10n: l10n,
        tone: tone,
        correct: _correctCount,
        total: _questions.length,
        wrongs: _wrongAnswers,
        nextSetCount: remaining <= 0
            ? 0
            : (remaining < kQuizSetSize ? remaining : kQuizSetSize),
        onRetryWrong: _retryWrong,
        onNextSet: _nextSet,
        onBackToList: () => Navigator.of(context).pop(),
      );
    }
    if (!_playing) {
      // 퀴즈 모드 선택 화면
      final canStart = items.length >= kQuizChoiceCount;

      if (!canStart) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.quizEmpty(kQuizChoiceCount),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                height: 1.4,
                color: AppTheme.inkColor(context),
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
              child: Text(
                l10n.quizModeSelect,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 15,
                    ),
              ),
            ),
            _QuizModeCard(
              label: l10n.quizModePickLiteral,
              onTap: () {
                setState(() => _mode = QuizMode.meaning);
                _begin();
              },
            ),
            const SizedBox(height: 10),
            _QuizModeCard(
              label: l10n.quizModePickMeaning,
              onTap: () {
                setState(() => _mode = QuizMode.literal);
                _begin();
              },
            ),
          ],
        ),
      );
    }
    final question = _questions[_index];
    final answered = _picked != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        children: [
          Text(
            l10n.quizProgress(_index + 1, _questions.length),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.inkColor(context),
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            _guide(l10n, question),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.inkColor(context),
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 12),
          Expanded(
            flex: 2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.cardColor(context)
                    : Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: tone.border, width: 2),
              ),
              child: _QuizPrompt(
                kanji: question.prompt,
                mode: question.mode,
                l10n: l10n,
                word: word,
                showReading: _showReading,
                onToggleReading: () {
                  setState(() => _showReading = !_showReading);
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            flex: 3,
            child: Column(
              children: [
                for (final row in [0, 1]) ...[
                  if (row == 1) const SizedBox(height: 10),
                  Expanded(child: _choiceRow(question, row, answered, tone)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: answered
                ? _NextGaugeButton(
                    label: l10n.quizNextArrow,
                    tone: tone,
                    onAdvance: _next,
                  )
                : OutlinedButton(
                    onPressed: () => _answer(null),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tone.accent,
                      side: BorderSide(color: tone.accent, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      l10n.quizDontKnow,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// 퀴즈 모드 한 줄. 목록 카드와 같은 흰 카드에 오른쪽 화살표.
class _QuizModeCard extends StatelessWidget {
  const _QuizModeCard({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppTheme.cardColor(context) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.cardLine(context),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppTheme.chevron),
            ],
          ),
        ),
      ),
    );
  }
}

/// 문제 칸. 훈독·음독(또는 단어 읽기)은 오른쪽 위 힌트를 열었을 때만 보인다.
class _QuizPrompt extends StatelessWidget {
  const _QuizPrompt({
    required this.kanji,
    required this.mode,
    required this.l10n,
    required this.word,
    required this.showReading,
    required this.onToggleReading,
  });

  final Kanji kanji;
  final QuizMode mode;
  final AppLocalizations l10n;
  final bool word;
  final bool showReading;
  final VoidCallback onToggleReading;

  @override
  Widget build(BuildContext context) {
    final main =
        mode == QuizMode.meaning ? kanji.literal : kanji.displayMeaning;
    final readings = _readingLine();

    final tone = AppTheme.tone(context, word: word);
    final glyph = AppTheme.inkColor(context);
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 56),
          child: Column(
            children: [
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  main,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        color: glyph,
                        fontWeight: mode == QuizMode.meaning
                            ? FontWeight.w600
                            : FontWeight.bold,
                        fontSize: mode == QuizMode.meaning ? 72 : 40,
                      ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: showReading && readings.isNotEmpty
                      ? Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Text(
                            readings,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: glyph,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
        if (readings.isNotEmpty)
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              tooltip: l10n.quizHint,
              onPressed: onToggleReading,
              icon: Icon(
                showReading ? Icons.lightbulb : Icons.lightbulb_outline,
                color: tone.icon,
              ),
            ),
          ),
      ],
    );
  }

  String _readingLine() {
    if (kanji.isWord) {
      final reading = kanji.displayReading;
      if (reading.isEmpty) {
        return '';
      }
      return '${l10n.cardReading}: $reading';
    }
    final kun = kanji.kunYomi.map((item) => item.kana).join('・');
    final on =
        kanji.onYomi.map((item) => katakanaToHiragana(item.kana)).join('・');
    return '${l10n.cardKun}: ${kun.isEmpty ? '—' : kun}\n${l10n.cardOn}: ${on.isEmpty ? '—' : on}';
  }
}

/// 2×2 보기 카드. 정답은 초록, 내가 고른 오답은 분홍으로 제자리에서 표시한다.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.label,
    required this.kanji,
    required this.tone,
    required this.revealed,
    required this.correct,
    required this.wrong,
    required this.onTap,
  });

  final String label;
  final Kanji kanji;
  final Tone tone;
  final bool revealed;
  final bool correct;
  final bool wrong;
  final VoidCallback onTap;

  String get _reading => kanji.displayKunOn.trim();

  /// 표제어가 이미 한국어 뜻이면 같은 줄을 또 쓰지 않는다.
  String get _meaning {
    final meaning = kanji.displayMeaning.trim();
    return meaning == label ? '' : meaning;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final idle = isDark ? AppTheme.cardColor(context) : Colors.white;
    final ink = AppTheme.inkColor(context);
    const correctGreen = Color(0xFF2E7D32);
    const wrongRed = Color(0xFFE53935);
    final color = correct
        ? (isDark ? const Color(0xFF1B3A24) : const Color(0xFFE5F6E8))
        : wrong
            ? (isDark ? const Color(0xFF3A1C22) : const Color(0xFFFDE8EC))
            : idle;
    final border = correct
        ? const Color(0xFF43A047)
        : wrong
            ? wrongRed
            : tone.border;
    final mark = correct ? correctGreen : wrongRed;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: correct || wrong ? 2 : 1.5),
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                    ),
                    if (revealed && _reading.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        _reading,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: ink.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                    if (revealed && _meaning.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        _meaning,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: correct || wrong
                              ? mark
                              : (isDark
                                  ? const Color(0xFF9CA3AF)
                                  : const Color(0xFF6B7280)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (correct || wrong)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    correct ? Icons.check_circle : Icons.cancel,
                    size: 20,
                    color: mark,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 답 고른 뒤 나타나는 다음 버튼. 1.2초 동안 색이 차오르면 스스로 넘어간다.
class _NextGaugeButton extends StatefulWidget {
  const _NextGaugeButton({
    required this.label,
    required this.tone,
    required this.onAdvance,
  });

  final String label;
  final Tone tone;
  final VoidCallback onAdvance;

  @override
  State<_NextGaugeButton> createState() => _NextGaugeButtonState();
}

class _NextGaugeButtonState extends State<_NextGaugeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );
  bool _advanced = false;

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(_advance);
  }

  /// 게이지가 다 차거나 버튼을 누르면 한 번만 넘어간다.
  void _advance() {
    if (_advanced || !mounted) {
      return;
    }
    _advanced = true;
    _controller.stop();
    widget.onAdvance();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.tone.accent;
    final track = Color.alphaBlend(
      accent.withValues(alpha: 0.55),
      const Color(0xFF1F2937),
    );
    return Material(
      color: track,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _advance,
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: _controller.value,
                  heightFactor: 1,
                  child: ColoredBox(color: accent),
                ),
              ),
            ),
            Center(
              child: Text(
                widget.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 세트 결과. 점수, 틀린 문제, 다시 풀기와 다음 세트.
class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.l10n,
    required this.tone,
    required this.correct,
    required this.total,
    required this.wrongs,
    required this.nextSetCount,
    required this.onRetryWrong,
    required this.onNextSet,
    required this.onBackToList,
  });

  final AppLocalizations l10n;
  final Tone tone;
  final int correct;
  final int total;
  final List<QuizQuestion> wrongs;
  final int nextSetCount;
  final VoidCallback onRetryWrong;
  final VoidCallback onNextSet;
  final VoidCallback onBackToList;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = AppTheme.inkColor(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        children: [
          Text(
            l10n.quizResult,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(color: ink),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.quizCorrectLabel,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: ink),
          ),
          Text(
            l10n.quizScore(correct, total),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: tone.accent,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 16),
          if (wrongs.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.quizWrongList,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Expanded(
            child: wrongs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 56,
                          color: tone.accent,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.quizAllCorrect,
                          style: TextStyle(
                            color: ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemCount: wrongs.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final kanji = wrongs[index].prompt;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.cardColor(context) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? AppTheme.cardLine(context)
                                : const Color(0xFFE5E7EB),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              kanji.literal,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: ink,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                kanji.displayMeaning,
                                style: TextStyle(
                                  color: isDark
                                      ? const Color(0xFF9CA3AF)
                                      : const Color(0xFF4B5563),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),
          if (wrongs.isNotEmpty)
            _mainButton(l10n.quizRetryWrong(wrongs.length), onRetryWrong),
          if (nextSetCount > 0) ...[
            if (wrongs.isNotEmpty) const SizedBox(height: 10),
            wrongs.isEmpty
                ? _mainButton(l10n.quizNextSet(nextSetCount), onNextSet)
                : _quietButton(
                    isDark,
                    l10n.quizNextSet(nextSetCount),
                    onNextSet,
                  ),
          ],
          if (wrongs.isEmpty && nextSetCount == 0)
            _mainButton(l10n.quizBackToList, onBackToList),
        ],
      ),
    );
  }

  Widget _mainButton(String label, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: tone.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _quietButton(bool isDark, String label, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor:
              isDark ? const Color(0xFF2C3038) : const Color(0xFFF3F4F6),
          foregroundColor:
              isDark ? const Color(0xFFE5E7EB) : const Color(0xFF374151),
          elevation: 0,
          side: BorderSide(
            color: isDark ? const Color(0xFF3A404A) : const Color(0xFFE5E7EB),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
