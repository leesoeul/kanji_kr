// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => '漢字学習';

  @override
  String get homeTitle => 'カード学習';

  @override
  String get homeLead => '今日学ぶモードを選んでください。';

  @override
  String get homeHeadline => '自分だけの日本語単語帳';

  @override
  String get kindKanjiBlurb => '音読み・訓読みと例文';

  @override
  String get kindWordBlurb => '必須の語彙と表現';

  @override
  String get todayReview => '今日の復習';

  @override
  String reviewCount(int count) {
    return '$count枚';
  }

  @override
  String get continueLearning => '続きから学ぶ';

  @override
  String get noReviews => '今日復習するカードはありません';

  @override
  String get onYomi => '音読み';

  @override
  String get kunYomi => '訓読み';

  @override
  String get koreanMeaning => '韓国語の意味';

  @override
  String get examples => '例文';

  @override
  String get kanjiList => '一覧';

  @override
  String get deckKanji => '漢字帳';

  @override
  String get deckWord => '単語帳';

  @override
  String get settings => '設定';

  @override
  String get quizComingSoon => 'クイズは近日公開です';

  @override
  String get quizTitle => 'クイズ';

  @override
  String listUser(String kind) {
    return '追加した$kind';
  }

  @override
  String get shuffle => 'ランダム';

  @override
  String get shuffled => '順番を混ぜました';

  @override
  String get kindKanji => '漢字';

  @override
  String get kindWord => '単語';

  @override
  String get pickKindTitle => '漢字 / 単語';

  @override
  String pickListTitle(String kind) {
    return '$kindの一覧を選んでください';
  }

  @override
  String pickPracticeList(String kind) {
    return '学ぶ$kindの一覧を選んでください';
  }

  @override
  String pickManageList(String kind) {
    return '$kindを一覧で管理できます';
  }

  @override
  String get practiceLabel => '練習';

  @override
  String get emptyPracticeList => 'まだ登録された単語がありません';

  @override
  String get readingLabel => '読み';

  @override
  String get readingHint => '例: やまのぼり';

  @override
  String get surfaceLabel => '表記';

  @override
  String get quizStart => '開始';

  @override
  String get quizNext => '次へ';

  @override
  String get quizSeeResult => '結果を見る';

  @override
  String get quizHint => 'ヒント';

  @override
  String get quizResult => '結果';

  @override
  String quizScore(int correct, int total) {
    return '$correct / $total';
  }

  @override
  String get quizRetry => 'もう一度';

  @override
  String get quizDontKnow => 'わからない';

  @override
  String get quizNextArrow => '次へ >';

  @override
  String get quizCorrectLabel => '正解数';

  @override
  String get quizWrongList => '間違えた問題';

  @override
  String get quizAllCorrect => 'すべての問題に正解しました！';

  @override
  String quizRetryWrong(int count) {
    return '間違えた問題だけやり直す（$count問）';
  }

  @override
  String get quizBackToList => '一覧に戻る';

  @override
  String quizNextSet(int count) {
    return '次のクイズへ（次の$count問）';
  }

  @override
  String get quizCorrect => '正解';

  @override
  String get quizWrong => '不正解';

  @override
  String quizEmpty(int count) {
    return 'クイズには$count枚以上のカードが必要です';
  }

  @override
  String get quizPickMeaning => '意味を選んでください';

  @override
  String get quizPickLiteral => '表記を選んでください';

  @override
  String get quizGuideMeaning => '合う意味を選んでください';

  @override
  String quizGuideLiteral(String kind) {
    return '合う$kindを選んでください';
  }

  @override
  String get quizModeMeaning => '意味';

  @override
  String get quizModeLiteral => '表記';

  @override
  String get quizModeSelect => 'クイズモードを選択してください';

  @override
  String get quizModePickMeaning => '意味を見て文字を当てる';

  @override
  String get quizModePickLiteral => '文字を見て意味を当てる';

  @override
  String quizProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get addItem => '追加';

  @override
  String get addWord => '単語を追加';

  @override
  String get addList => '一覧を追加';

  @override
  String get addDeckKanji => '漢字帳を追加';

  @override
  String get addDeckWord => '単語帳を追加';

  @override
  String get newList => '新しい一覧を作る';

  @override
  String get newDeckKanji => '新しい漢字帳を作る';

  @override
  String get newDeckWord => '新しい単語帳を作る';

  @override
  String get duplicateDeckKanji => 'すでに同じ名前の漢字帳があります。';

  @override
  String get duplicateDeckWord => 'すでに同じ名前の単語帳があります。';

  @override
  String get listNameHint => '一覧の名前を入力してください。';

  @override
  String get createListAction => '作る';

  @override
  String get renameList => '名前を変更';

  @override
  String get deleteList => '一覧を削除';

  @override
  String get listNameLabel => '一覧の名前';

  @override
  String deleteListTitle(String name) {
    return '「$name」を削除しますか？';
  }

  @override
  String deleteListBody(String kind, int count) {
    return '一覧の中の$kind$count個も削除されます。';
  }

  @override
  String get emptyList => 'この一覧は空です';

  @override
  String emptyFavorites(String kind) {
    return 'お気に入りの$kindがありません';
  }

  @override
  String get cardReading => '読み';

  @override
  String jlptLevel(String level) {
    return 'JLPT $level';
  }

  @override
  String strokeCountLabel(int count) {
    return '画数 $count';
  }

  @override
  String get uiLanguage => 'UI言語';

  @override
  String get learningLevel => '学習レベル';

  @override
  String get favorites => 'お気に入り';

  @override
  String get noFavorites => 'お気に入りの漢字はありません';

  @override
  String favoriteCount(int count) {
    return '$count字';
  }

  @override
  String get addKanji => '漢字を追加';

  @override
  String get editKanji => '漢字を編集';

  @override
  String get editWord => '単語を編集';

  @override
  String get literalLabel => '漢字';

  @override
  String get meaningHint => '例: 山';

  @override
  String get meaningHintWord => '例: 登山';

  @override
  String get onYomiHint => '例: さん';

  @override
  String get kunYomiHint => '例: やま';

  @override
  String get exampleJp => '例文（日本語）';

  @override
  String get exampleKo => '例文（韓国語）';

  @override
  String get save => '保存';

  @override
  String get delete => '削除';

  @override
  String get cancel => 'キャンセル';

  @override
  String get deleteKanjiConfirm => 'この項目を削除しますか？';

  @override
  String get alreadyExists => 'すでに登録されている項目です';

  @override
  String get requiredField => '必須項目です';

  @override
  String get userKanji => 'マイ漢字';

  @override
  String get bookmarkAdd => 'お気に入り';

  @override
  String get bookmarkRemove => 'お気に入り解除';

  @override
  String get added => '追加しました';

  @override
  String get saved => '保存しました';

  @override
  String get showAnswer => '答え';

  @override
  String get showAnswerLocked => '答えを固定';

  @override
  String get cardKun => '訓読み';

  @override
  String get cardOn => '音読み';

  @override
  String get searchKanji => '検索';

  @override
  String get searchHint => '漢字・単語・意味・読み';

  @override
  String get noSearchResults => '検索結果がありません';

  @override
  String get alwaysShowOn => 'これから答えを表示します';

  @override
  String get alwaysShowOff => 'これから答えを隠します';

  @override
  String get doubleTapHint => '💡 答えボタンをダブルタップすると、答えが常に表示されます';

  @override
  String get aiAutocomplete => 'AI自動補完';

  @override
  String get aiSuggestions => 'AI推薦';

  @override
  String get aiLoadingSuggestions => 'AIが推薦中...';

  @override
  String get aiConnectionTitle => 'インターネット接続が必要です';

  @override
  String get aiConnectionError =>
      'AI機能はインターネットに接続しているときだけ使えます。\nWi-Fiまたはモバイルデータを確認して、もう一度お試しください。';

  @override
  String get aiRetry => '再試行';

  @override
  String get fillWithThis => 'この内容で埋める';

  @override
  String get requiredFieldMark => '*';

  @override
  String get resetForm => 'リセット';

  @override
  String get resetFormConfirm => '入力した内容をすべて削除しますか？';

  @override
  String get searchTab => '検索';

  @override
  String get dictionaryHint => '漢字・ひらがな・ローマ字・韓国語の意味';

  @override
  String get filterAll => 'すべて';

  @override
  String get filterKanji => '漢字';

  @override
  String get filterWord => '単語';

  @override
  String get addToMyList => '追加';

  @override
  String get pickTargetList => 'どの一覧に入れますか？';

  @override
  String get pickTargetKanji => 'どの漢字帳に入れますか？';

  @override
  String get pickTargetWord => 'どの単語帳に入れますか？';

  @override
  String addedToList(String name) {
    return '「$name」に追加しました';
  }

  @override
  String addedKindToList(String name, String kind) {
    return '「$name」に$kindを追加しました';
  }

  @override
  String get snackbarGo => '移動';

  @override
  String get aiFindAndAdd => '見つかりませんか？AIで探して追加する';

  @override
  String get dictionaryEmptyQuery => '探したい漢字か単語を入力してください';

  @override
  String dictionaryEmptyQueryKind(String kind) {
    return '探したい$kindを入力してください';
  }
}
