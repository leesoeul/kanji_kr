import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ja'),
    Locale('ko')
  ];

  /// No description provided for @appTitle.
  ///
  /// In ko, this message translates to:
  /// **'하루 탄고'**
  String get appTitle;

  /// No description provided for @homeTitle.
  ///
  /// In ko, this message translates to:
  /// **'카드 학습'**
  String get homeTitle;

  /// No description provided for @homeLead.
  ///
  /// In ko, this message translates to:
  /// **'오늘 학습할 모드를 선택해 주세요.'**
  String get homeLead;

  /// No description provided for @homeHeadline.
  ///
  /// In ko, this message translates to:
  /// **'나만의 일본어 단어장'**
  String get homeHeadline;

  /// No description provided for @kindKanjiBlurb.
  ///
  /// In ko, this message translates to:
  /// **'음독·훈독과 예문 학습'**
  String get kindKanjiBlurb;

  /// No description provided for @kindWordBlurb.
  ///
  /// In ko, this message translates to:
  /// **'필수 동사와 표현 학습'**
  String get kindWordBlurb;

  /// No description provided for @todayReview.
  ///
  /// In ko, this message translates to:
  /// **'오늘 복습'**
  String get todayReview;

  /// No description provided for @reviewCount.
  ///
  /// In ko, this message translates to:
  /// **'{count}장'**
  String reviewCount(int count);

  /// No description provided for @continueLearning.
  ///
  /// In ko, this message translates to:
  /// **'이어서 학습'**
  String get continueLearning;

  /// No description provided for @noReviews.
  ///
  /// In ko, this message translates to:
  /// **'오늘 복습할 카드가 없습니다'**
  String get noReviews;

  /// No description provided for @onYomi.
  ///
  /// In ko, this message translates to:
  /// **'음읽기'**
  String get onYomi;

  /// No description provided for @kunYomi.
  ///
  /// In ko, this message translates to:
  /// **'훈읽기'**
  String get kunYomi;

  /// No description provided for @koreanMeaning.
  ///
  /// In ko, this message translates to:
  /// **'한국어 뜻'**
  String get koreanMeaning;

  /// No description provided for @examples.
  ///
  /// In ko, this message translates to:
  /// **'예문'**
  String get examples;

  /// No description provided for @kanjiList.
  ///
  /// In ko, this message translates to:
  /// **'목록'**
  String get kanjiList;

  /// No description provided for @deckKanji.
  ///
  /// In ko, this message translates to:
  /// **'한자장'**
  String get deckKanji;

  /// No description provided for @deckWord.
  ///
  /// In ko, this message translates to:
  /// **'단어장'**
  String get deckWord;

  /// No description provided for @settings.
  ///
  /// In ko, this message translates to:
  /// **'설정'**
  String get settings;

  /// No description provided for @quizComingSoon.
  ///
  /// In ko, this message translates to:
  /// **'퀴즈는 곧 제공됩니다'**
  String get quizComingSoon;

  /// No description provided for @quizTitle.
  ///
  /// In ko, this message translates to:
  /// **'퀴즈'**
  String get quizTitle;

  /// No description provided for @listUser.
  ///
  /// In ko, this message translates to:
  /// **'추가한 {kind}'**
  String listUser(String kind);

  /// No description provided for @shuffle.
  ///
  /// In ko, this message translates to:
  /// **'랜덤'**
  String get shuffle;

  /// No description provided for @shuffled.
  ///
  /// In ko, this message translates to:
  /// **'순서를 섞었습니다'**
  String get shuffled;

  /// No description provided for @kindKanji.
  ///
  /// In ko, this message translates to:
  /// **'한자'**
  String get kindKanji;

  /// No description provided for @kindWord.
  ///
  /// In ko, this message translates to:
  /// **'단어'**
  String get kindWord;

  /// No description provided for @pickKindTitle.
  ///
  /// In ko, this message translates to:
  /// **'한자 / 단어'**
  String get pickKindTitle;

  /// No description provided for @pickListTitle.
  ///
  /// In ko, this message translates to:
  /// **'{kind} 목록을 고르세요'**
  String pickListTitle(String kind);

  /// No description provided for @pickPracticeList.
  ///
  /// In ko, this message translates to:
  /// **'학습할 {kind} 목록을 고르세요'**
  String pickPracticeList(String kind);

  /// No description provided for @pickManageList.
  ///
  /// In ko, this message translates to:
  /// **'{kind}를 한눈에 보고 관리하세요'**
  String pickManageList(String kind);

  /// No description provided for @practiceLabel.
  ///
  /// In ko, this message translates to:
  /// **'연습'**
  String get practiceLabel;

  /// No description provided for @emptyPracticeList.
  ///
  /// In ko, this message translates to:
  /// **'아직 등록된 단어가 없습니다'**
  String get emptyPracticeList;

  /// No description provided for @readingLabel.
  ///
  /// In ko, this message translates to:
  /// **'읽기'**
  String get readingLabel;

  /// No description provided for @readingHint.
  ///
  /// In ko, this message translates to:
  /// **'예: やまのぼり'**
  String get readingHint;

  /// No description provided for @surfaceLabel.
  ///
  /// In ko, this message translates to:
  /// **'표기'**
  String get surfaceLabel;

  /// No description provided for @quizStart.
  ///
  /// In ko, this message translates to:
  /// **'시작'**
  String get quizStart;

  /// No description provided for @quizNext.
  ///
  /// In ko, this message translates to:
  /// **'다음'**
  String get quizNext;

  /// No description provided for @quizSeeResult.
  ///
  /// In ko, this message translates to:
  /// **'결과 보기'**
  String get quizSeeResult;

  /// No description provided for @quizHint.
  ///
  /// In ko, this message translates to:
  /// **'힌트'**
  String get quizHint;

  /// No description provided for @quizResult.
  ///
  /// In ko, this message translates to:
  /// **'결과'**
  String get quizResult;

  /// No description provided for @quizScore.
  ///
  /// In ko, this message translates to:
  /// **'{correct} / {total}'**
  String quizScore(int correct, int total);

  /// No description provided for @quizRetry.
  ///
  /// In ko, this message translates to:
  /// **'다시 풀기'**
  String get quizRetry;

  /// No description provided for @quizDontKnow.
  ///
  /// In ko, this message translates to:
  /// **'잘 모르겠어요'**
  String get quizDontKnow;

  /// No description provided for @quizNextArrow.
  ///
  /// In ko, this message translates to:
  /// **'다음 >'**
  String get quizNextArrow;

  /// No description provided for @quizCorrectLabel.
  ///
  /// In ko, this message translates to:
  /// **'맞힌 개수'**
  String get quizCorrectLabel;

  /// No description provided for @quizWrongList.
  ///
  /// In ko, this message translates to:
  /// **'틀린 문제'**
  String get quizWrongList;

  /// No description provided for @quizAllCorrect.
  ///
  /// In ko, this message translates to:
  /// **'모든 문제를 맞혔어요!'**
  String get quizAllCorrect;

  /// No description provided for @quizRetryWrong.
  ///
  /// In ko, this message translates to:
  /// **'틀린 문제만 다시 풀기 ({count}문제)'**
  String quizRetryWrong(int count);

  /// No description provided for @quizBackToList.
  ///
  /// In ko, this message translates to:
  /// **'목록으로 돌아가기'**
  String get quizBackToList;

  /// No description provided for @quizNextSet.
  ///
  /// In ko, this message translates to:
  /// **'다음 퀴즈로 넘어가기 (다음 {count}문제)'**
  String quizNextSet(int count);

  /// No description provided for @quizCorrect.
  ///
  /// In ko, this message translates to:
  /// **'정답'**
  String get quizCorrect;

  /// No description provided for @quizWrong.
  ///
  /// In ko, this message translates to:
  /// **'오답'**
  String get quizWrong;

  /// No description provided for @quizEmpty.
  ///
  /// In ko, this message translates to:
  /// **'퀴즈를 풀려면 목록에 카드가 {count}장 이상 있어야 해요'**
  String quizEmpty(int count);

  /// No description provided for @quizPickMeaning.
  ///
  /// In ko, this message translates to:
  /// **'뜻을 고르세요'**
  String get quizPickMeaning;

  /// No description provided for @quizPickLiteral.
  ///
  /// In ko, this message translates to:
  /// **'글자를 고르세요'**
  String get quizPickLiteral;

  /// No description provided for @quizGuideMeaning.
  ///
  /// In ko, this message translates to:
  /// **'알맞은 뜻을 고르세요'**
  String get quizGuideMeaning;

  /// No description provided for @quizGuideLiteral.
  ///
  /// In ko, this message translates to:
  /// **'알맞은 {kind}를 고르세요'**
  String quizGuideLiteral(String kind);

  /// No description provided for @quizModeMeaning.
  ///
  /// In ko, this message translates to:
  /// **'뜻'**
  String get quizModeMeaning;

  /// No description provided for @quizModeLiteral.
  ///
  /// In ko, this message translates to:
  /// **'글자'**
  String get quizModeLiteral;

  /// No description provided for @quizModeSelect.
  ///
  /// In ko, this message translates to:
  /// **'퀴즈 모드를 선택하세요'**
  String get quizModeSelect;

  /// No description provided for @quizModePickMeaning.
  ///
  /// In ko, this message translates to:
  /// **'뜻 보고 글자 맞히기'**
  String get quizModePickMeaning;

  /// No description provided for @quizModePickLiteral.
  ///
  /// In ko, this message translates to:
  /// **'글자 보고 뜻 맞히기'**
  String get quizModePickLiteral;

  /// No description provided for @quizProgress.
  ///
  /// In ko, this message translates to:
  /// **'{current} / {total}'**
  String quizProgress(int current, int total);

  /// No description provided for @addItem.
  ///
  /// In ko, this message translates to:
  /// **'추가'**
  String get addItem;

  /// No description provided for @addWord.
  ///
  /// In ko, this message translates to:
  /// **'단어 추가'**
  String get addWord;

  /// No description provided for @addList.
  ///
  /// In ko, this message translates to:
  /// **'목록 추가'**
  String get addList;

  /// No description provided for @addDeckKanji.
  ///
  /// In ko, this message translates to:
  /// **'한자장 추가'**
  String get addDeckKanji;

  /// No description provided for @addDeckWord.
  ///
  /// In ko, this message translates to:
  /// **'단어장 추가'**
  String get addDeckWord;

  /// No description provided for @newList.
  ///
  /// In ko, this message translates to:
  /// **'새 목록 만들기'**
  String get newList;

  /// No description provided for @newDeckKanji.
  ///
  /// In ko, this message translates to:
  /// **'새 한자장 만들기'**
  String get newDeckKanji;

  /// No description provided for @newDeckWord.
  ///
  /// In ko, this message translates to:
  /// **'새 단어장 만들기'**
  String get newDeckWord;

  /// No description provided for @duplicateDeckKanji.
  ///
  /// In ko, this message translates to:
  /// **'이미 같은 이름의 한자장이 있습니다.'**
  String get duplicateDeckKanji;

  /// No description provided for @duplicateDeckWord.
  ///
  /// In ko, this message translates to:
  /// **'이미 같은 이름의 단어장이 있습니다.'**
  String get duplicateDeckWord;

  /// No description provided for @listNameHint.
  ///
  /// In ko, this message translates to:
  /// **'목록 이름을 입력해주세요.'**
  String get listNameHint;

  /// No description provided for @createListAction.
  ///
  /// In ko, this message translates to:
  /// **'만들기'**
  String get createListAction;

  /// No description provided for @renameList.
  ///
  /// In ko, this message translates to:
  /// **'이름 변경'**
  String get renameList;

  /// No description provided for @deleteList.
  ///
  /// In ko, this message translates to:
  /// **'목록 삭제'**
  String get deleteList;

  /// No description provided for @listNameLabel.
  ///
  /// In ko, this message translates to:
  /// **'목록 이름'**
  String get listNameLabel;

  /// No description provided for @deleteListTitle.
  ///
  /// In ko, this message translates to:
  /// **'\'{name}\' 목록을 삭제할까요?'**
  String deleteListTitle(String name);

  /// No description provided for @deleteListBody.
  ///
  /// In ko, this message translates to:
  /// **'목록 안의 {kind} {count}개도 함께 삭제됩니다.'**
  String deleteListBody(String kind, int count);

  /// No description provided for @emptyList.
  ///
  /// In ko, this message translates to:
  /// **'이 목록이 비어 있습니다'**
  String get emptyList;

  /// No description provided for @emptyFavorites.
  ///
  /// In ko, this message translates to:
  /// **'즐겨찾은 {kind}가 없습니다'**
  String emptyFavorites(String kind);

  /// No description provided for @cardReading.
  ///
  /// In ko, this message translates to:
  /// **'읽기'**
  String get cardReading;

  /// No description provided for @jlptLevel.
  ///
  /// In ko, this message translates to:
  /// **'JLPT {level}'**
  String jlptLevel(String level);

  /// No description provided for @strokeCountLabel.
  ///
  /// In ko, this message translates to:
  /// **'획수 {count}'**
  String strokeCountLabel(int count);

  /// No description provided for @uiLanguage.
  ///
  /// In ko, this message translates to:
  /// **'UI 언어'**
  String get uiLanguage;

  /// No description provided for @learningLevel.
  ///
  /// In ko, this message translates to:
  /// **'학습 레벨'**
  String get learningLevel;

  /// No description provided for @favorites.
  ///
  /// In ko, this message translates to:
  /// **'즐겨찾기'**
  String get favorites;

  /// No description provided for @noFavorites.
  ///
  /// In ko, this message translates to:
  /// **'즐겨찾은 한자가 없습니다'**
  String get noFavorites;

  /// No description provided for @favoriteCount.
  ///
  /// In ko, this message translates to:
  /// **'{count}자'**
  String favoriteCount(int count);

  /// No description provided for @addKanji.
  ///
  /// In ko, this message translates to:
  /// **'한자 추가'**
  String get addKanji;

  /// No description provided for @editKanji.
  ///
  /// In ko, this message translates to:
  /// **'한자 수정'**
  String get editKanji;

  /// No description provided for @editWord.
  ///
  /// In ko, this message translates to:
  /// **'단어 수정'**
  String get editWord;

  /// No description provided for @literalLabel.
  ///
  /// In ko, this message translates to:
  /// **'한자'**
  String get literalLabel;

  /// No description provided for @meaningHint.
  ///
  /// In ko, this message translates to:
  /// **'예: 산'**
  String get meaningHint;

  /// No description provided for @meaningHintWord.
  ///
  /// In ko, this message translates to:
  /// **'예: 등산'**
  String get meaningHintWord;

  /// No description provided for @onYomiHint.
  ///
  /// In ko, this message translates to:
  /// **'예: さん'**
  String get onYomiHint;

  /// No description provided for @kunYomiHint.
  ///
  /// In ko, this message translates to:
  /// **'예: やま'**
  String get kunYomiHint;

  /// No description provided for @exampleJp.
  ///
  /// In ko, this message translates to:
  /// **'예문 (일본어)'**
  String get exampleJp;

  /// No description provided for @exampleKo.
  ///
  /// In ko, this message translates to:
  /// **'예문 (한국어)'**
  String get exampleKo;

  /// No description provided for @save.
  ///
  /// In ko, this message translates to:
  /// **'저장'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In ko, this message translates to:
  /// **'삭제'**
  String get delete;

  /// No description provided for @cancel.
  ///
  /// In ko, this message translates to:
  /// **'취소'**
  String get cancel;

  /// No description provided for @deleteKanjiConfirm.
  ///
  /// In ko, this message translates to:
  /// **'이 항목을 삭제할까요?'**
  String get deleteKanjiConfirm;

  /// No description provided for @alreadyExists.
  ///
  /// In ko, this message translates to:
  /// **'이미 있는 항목입니다'**
  String get alreadyExists;

  /// No description provided for @requiredField.
  ///
  /// In ko, this message translates to:
  /// **'필수 항목입니다'**
  String get requiredField;

  /// No description provided for @userKanji.
  ///
  /// In ko, this message translates to:
  /// **'내 한자'**
  String get userKanji;

  /// No description provided for @bookmarkAdd.
  ///
  /// In ko, this message translates to:
  /// **'즐겨찾기'**
  String get bookmarkAdd;

  /// No description provided for @bookmarkRemove.
  ///
  /// In ko, this message translates to:
  /// **'즐겨찾기 해제'**
  String get bookmarkRemove;

  /// No description provided for @added.
  ///
  /// In ko, this message translates to:
  /// **'추가했습니다'**
  String get added;

  /// No description provided for @saved.
  ///
  /// In ko, this message translates to:
  /// **'저장했습니다'**
  String get saved;

  /// No description provided for @showAnswer.
  ///
  /// In ko, this message translates to:
  /// **'정답'**
  String get showAnswer;

  /// No description provided for @showAnswerLocked.
  ///
  /// In ko, this message translates to:
  /// **'정답 고정'**
  String get showAnswerLocked;

  /// No description provided for @cardKun.
  ///
  /// In ko, this message translates to:
  /// **'훈독'**
  String get cardKun;

  /// No description provided for @cardOn.
  ///
  /// In ko, this message translates to:
  /// **'음독'**
  String get cardOn;

  /// No description provided for @searchKanji.
  ///
  /// In ko, this message translates to:
  /// **'검색'**
  String get searchKanji;

  /// No description provided for @searchHint.
  ///
  /// In ko, this message translates to:
  /// **'한자, 단어, 뜻, 읽기'**
  String get searchHint;

  /// No description provided for @noSearchResults.
  ///
  /// In ko, this message translates to:
  /// **'검색 결과가 없습니다'**
  String get noSearchResults;

  /// No description provided for @alwaysShowOn.
  ///
  /// In ko, this message translates to:
  /// **'이제부터 정답을 보여줍니다'**
  String get alwaysShowOn;

  /// No description provided for @alwaysShowOff.
  ///
  /// In ko, this message translates to:
  /// **'이제부터 정답을 숨깁니다'**
  String get alwaysShowOff;

  /// No description provided for @doubleTapHint.
  ///
  /// In ko, this message translates to:
  /// **'💡 \"정답\"를 두 번 탭하면 정답이 항상 표시됩니다.'**
  String get doubleTapHint;

  /// No description provided for @aiAutocomplete.
  ///
  /// In ko, this message translates to:
  /// **'AI 자동완성'**
  String get aiAutocomplete;

  /// No description provided for @aiSuggestions.
  ///
  /// In ko, this message translates to:
  /// **'AI 추천'**
  String get aiSuggestions;

  /// No description provided for @aiLoadingSuggestions.
  ///
  /// In ko, this message translates to:
  /// **'AI가 추천 중...'**
  String get aiLoadingSuggestions;

  /// No description provided for @aiConnectionTitle.
  ///
  /// In ko, this message translates to:
  /// **'인터넷 연결이 필요해요'**
  String get aiConnectionTitle;

  /// No description provided for @aiConnectionError.
  ///
  /// In ko, this message translates to:
  /// **'AI 기능은 인터넷에 연결된 상태에서만 사용할 수 있어요.\nWi-Fi 또는 데이터 연결을 확인한 뒤 다시 시도해 주세요.'**
  String get aiConnectionError;

  /// No description provided for @aiRetry.
  ///
  /// In ko, this message translates to:
  /// **'다시 시도'**
  String get aiRetry;

  /// No description provided for @fillWithThis.
  ///
  /// In ko, this message translates to:
  /// **'이 내용으로 채우기'**
  String get fillWithThis;

  /// No description provided for @requiredFieldMark.
  ///
  /// In ko, this message translates to:
  /// **'*'**
  String get requiredFieldMark;

  /// No description provided for @resetForm.
  ///
  /// In ko, this message translates to:
  /// **'초기화'**
  String get resetForm;

  /// No description provided for @resetFormConfirm.
  ///
  /// In ko, this message translates to:
  /// **'입력한 내용을 모두 지울까요?'**
  String get resetFormConfirm;

  /// No description provided for @searchTab.
  ///
  /// In ko, this message translates to:
  /// **'검색'**
  String get searchTab;

  /// No description provided for @dictionaryHint.
  ///
  /// In ko, this message translates to:
  /// **'한자, 히라가나, 로마자, 한국어 뜻'**
  String get dictionaryHint;

  /// No description provided for @filterAll.
  ///
  /// In ko, this message translates to:
  /// **'전체'**
  String get filterAll;

  /// No description provided for @filterKanji.
  ///
  /// In ko, this message translates to:
  /// **'한자'**
  String get filterKanji;

  /// No description provided for @filterWord.
  ///
  /// In ko, this message translates to:
  /// **'단어'**
  String get filterWord;

  /// No description provided for @addToMyList.
  ///
  /// In ko, this message translates to:
  /// **'추가'**
  String get addToMyList;

  /// No description provided for @pickTargetList.
  ///
  /// In ko, this message translates to:
  /// **'어느 목록에 넣을까요?'**
  String get pickTargetList;

  /// No description provided for @pickTargetKanji.
  ///
  /// In ko, this message translates to:
  /// **'어느 한자장에 넣을까요?'**
  String get pickTargetKanji;

  /// No description provided for @pickTargetWord.
  ///
  /// In ko, this message translates to:
  /// **'어느 단어장에 넣을까요?'**
  String get pickTargetWord;

  /// No description provided for @addedToList.
  ///
  /// In ko, this message translates to:
  /// **'\'{name}\'에 추가했어요'**
  String addedToList(String name);

  /// No description provided for @addedKindToList.
  ///
  /// In ko, this message translates to:
  /// **'\'{name}\'에 {kind}를 추가했어요'**
  String addedKindToList(String name, String kind);

  /// No description provided for @snackbarGo.
  ///
  /// In ko, this message translates to:
  /// **'이동'**
  String get snackbarGo;

  /// No description provided for @aiFindAndAdd.
  ///
  /// In ko, this message translates to:
  /// **'원하는 단어가 없나요? AI로 찾아서 추가하기'**
  String get aiFindAndAdd;

  /// No description provided for @dictionaryEmptyQuery.
  ///
  /// In ko, this message translates to:
  /// **'찾고 싶은 한자나 단어를 입력해 보세요'**
  String get dictionaryEmptyQuery;

  /// No description provided for @dictionaryEmptyQueryKind.
  ///
  /// In ko, this message translates to:
  /// **'찾고 싶은 {kind}를 입력해 보세요'**
  String dictionaryEmptyQueryKind(String kind);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ja', 'ko'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
