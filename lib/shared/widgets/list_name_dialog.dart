import 'package:characters/characters.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/study_filter.dart';
import '../../core/theme/app_theme.dart';

/// 목록 이름을 묻는다. 비우거나 닫으면 null.
/// [word]면 만들기 버튼은 민트, 아니면 더스티 로즈.
/// [takenNames]와 같으면 저장하지 않고 [duplicateMessage]를 입력창 아래에 보여 준다.
Future<String?> askListName(
  BuildContext context, {
  required String title,
  required bool word,
  String initial = '',
  List<String> takenNames = const [],
  String duplicateMessage = '',
}) async {
  final name = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: false,
    elevation: 0,
    clipBehavior: Clip.antiAlias,
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? AppTheme.darkCard
        : Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _ListNameSheet(
      title: title,
      initial: initial,
      word: word,
      takenNames: takenNames,
      duplicateMessage: duplicateMessage,
    ),
  );
  final trimmed = name?.trim() ?? '';
  if (trimmed.isEmpty) {
    return null;
  }
  return trimmed;
}

/// 컨트롤러는 시트가 사라질 때 버린다. 닫히는 애니메이션 중에 dispose하면 에러가 난다.
class _ListNameSheet extends StatefulWidget {
  const _ListNameSheet({
    required this.title,
    required this.initial,
    required this.word,
    required this.takenNames,
    required this.duplicateMessage,
  });

  final String title;
  final String initial;
  final bool word;
  final List<String> takenNames;
  final String duplicateMessage;

  @override
  State<_ListNameSheet> createState() => _ListNameSheetState();
}

class _ListNameSheetState extends State<_ListNameSheet> {
  static const _maxNameLength = 20;

  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );
  var _duplicate = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    if (!mounted) {
      return;
    }
    final stillTaken = _isTaken(_controller.text);
    setState(() {
      if (!stillTaken) {
        _duplicate = false;
      }
    });
  }

  bool _isTaken(String raw) {
    final key = raw.trim();
    if (key.isEmpty) {
      return false;
    }
    return widget.takenNames.any((name) => isSameDeckName(name, key));
  }

  void _submit() {
    final value = _controller.text;
    if (_isTaken(value)) {
      setState(() => _duplicate = true);
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.word ? AppTheme.wordAccent : AppTheme.kanjiAccent;
    final creating = widget.initial.trim().isEmpty;
    final line = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: isDark ? AppTheme.darkLine : AppTheme.hairline,
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D5DB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppTheme.ink,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.listNameLabel,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                autofocus: false,
                maxLength: _maxNameLength,
                cursorColor: accent,
                style: TextStyle(
                  color: isDark ? const Color(0xFFF3F4F6) : AppTheme.ink,
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: l10n.listNameHint,
                  hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                  filled: true,
                  fillColor: isDark ? AppTheme.darkBg : AppTheme.pageBg,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  counterText: '${_controller.text.characters.length}/$_maxNameLength',
                  counterStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF9CA3AF),
                  ),
                  border: line,
                  enabledBorder: line,
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: accent, width: 1.5),
                  ),
                ),
              ),
              if (_duplicate) ...[
                const SizedBox(height: 8),
                Text(
                  widget.duplicateMessage,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFFDC2626),
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _submit,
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
                  child: Text(creating ? l10n.createListAction : l10n.save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
