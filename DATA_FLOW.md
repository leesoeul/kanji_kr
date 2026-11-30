# 하루 탄고 데이터 플로우

앱이 카드를 어디서 읽고, 무엇을 메모리에만 두며, 무엇을 기기에 남기는지 정리한 문서다. 구현 기준은 `lib/`, `backend/`, `scripts/build_dictionary_db.py`, `assets/data/`.

한 줄로 보면 이렇다.

- 학습 카드의 원본은 번들 JSON이다. 켜질 때마다 다시 읽는다.
- 사용자가 바꾼 것만 `UserStore` JSON 한 덩어리에 남긴다.
- 검색용 사전은 읽기 전용 SQLite(`dictionary.db`)다. 카탈로그 DB와 별개다.
- 카드 위치, 정답 고정, 퀴즈 점수, 오답 목록은 화면 상태다. 앱을 끄면 사라진다.
- 사용자가 JSON 파일을 가져오거나 내보내는 기능은 없다.

## 1. 계층

```mermaid
flowchart TB
  subgraph ui [UI]
    Shell["AppShell<br/>GoRouter StatefulShellRoute"]
    Study["StudyPage"]
    Deck["KanjiListPage"]
    Quiz["QuizPage"]
    Search["SearchPage"]
    Add["KanjiAddPage"]
  end

  subgraph state [State]
    Catalog["catalogControllerProvider<br/>CatalogState"]
    Session["studySessionProvider<br/>StudySession"]
    QuizSess["quizSessionProvider<br/>StudySession"]
    Prefs["studyPrefsProvider<br/>StudyPrefs"]
    DictP["dictionaryDbProvider"]
  end

  subgraph domain [Repository / Service]
    Repo["KanjiRepository"]
    Filter["study_filter.dart<br/>itemsForList, composeListsForKind"]
    QuizBuild["quiz_builder.dart<br/>buildQuiz"]
    Dict["DictionaryDbService"]
    Ai["AiService"]
  end

  subgraph store [Storage / Asset]
    Mem["AppDatabase<br/>세션 Map"]
    User["UserStore<br/>kanji_kr_user_v1"]
    Seed["assets/data/lists.json<br/>kanji/*.json, word/*.json"]
    Sqlite["assets/db/dictionary.db<br/>entries, entries_fts"]
    Api["POST /api/suggestions<br/>kanji-kr.onrender.com"]
  end

  Shell --> Study
  Shell --> Deck
  Shell --> Quiz
  Shell --> Search
  Study --> Catalog
  Study --> Session
  Deck --> Catalog
  Quiz --> Catalog
  Quiz --> QuizSess
  Quiz --> QuizBuild
  Search --> DictP
  Search --> Catalog
  Add --> Catalog
  Add --> Ai
  Add --> DictP

  Catalog --> Repo
  Catalog --> Filter
  Session --> User
  Prefs --> User
  Repo --> Mem
  Repo --> User
  Repo --> Seed
  DictP --> Dict
  Dict --> Sqlite
  Ai --> Api
```

| 계층 | 역할 | 대표 타입 |
| --- | --- | --- |
| UI | 탭 셸과 화면. 카탈로그를 watch하고, 쓰기는 Notifier 메서드만 호출한다. | `StudyPage`, `KanjiListPage`, `QuizPage`, `SearchPage`, `KanjiAddPage` |
| State | 화면이 구독하는 스냅샷. 쓰기 뒤 `_reload`로 `CatalogState`를 다시 만든다. | `CatalogController`, `StudySessionNotifier`, `StudyPrefsNotifier`, `QuizSessionNotifier` |
| Repository / Service | 시드와 사용자 데이터를 합치고, 목록 필터와 퀴즈 문항을 만든다. 사전·AI는 카탈로그 밖에 있다. | `KanjiRepository`, `DictionaryDbService`, `AiService` |
| Storage / Asset | 시드는 읽기 전용 에셋. 사용자 상태는 JSON 하나. 사전은 SQLite. | `AppDatabase`, `UserStore`, `dictionary.db` |

`AppDatabase`는 이름과 달리 SQLite가 아니다. 프로세스가 살아있는 동안 `Map<String, Kanji>`와 `Set<String>`만 들고 있다.

## 2. 화면과 라우트

하단 4탭은 `StatefulShellRoute.indexedStack`이다. 탭을 바꿔도 각 브랜치 상태가 유지된다. 카드 학습, 덱 상세, 퀴즈 플레이, 추가/수정은 셸 밖이라 하단 바를 덮는다.

| 경로 | 화면 | 읽는 상태 |
| --- | --- | --- |
| `/` | `StudyPage` | `studySessionProvider`, `catalogControllerProvider` |
| `/list` | `KanjiListPage` | 위와 같음. 덱 고르기 |
| `/quiz` | `QuizPage` | `quizSessionProvider`는 종류만 맞추고, 목록은 라우트로 연다 |
| `/search` | `SearchPage` | `dictionaryDbProvider`, 추가 시 `catalogControllerProvider` |
| `/study/:listId` | `StudyPage(listId)` | `itemsFor(listId)` |
| `/deck/:listId?kind=` | `KanjiListPage` | 같은 필터. `kind` 쿼리로 한자/단어를 고정 |
| `/quiz/:listId` | `QuizPage(listId)` | `buildQuiz` |
| `/kanji/:id?list=&reveal=` | `StudyPage(initialId)` | 해당 카드로 점프. `reveal=1`이면 정답을 연다 |
| `/add?list=&q=&kind=` | `KanjiAddPage` | 새 사용자 카드 |
| `/edit/:id` | `KanjiAddPage(kanjiId)` | 기존 카드 수정. 시드 카드도 수정분이 사용자 JSON에 덮인다 |
| `/settings` | `SettingsPage` | 데이터 쓰기 없음. 탭에도 없다 |

종류(`EntryKind`)를 고르기 전에는 `AppShell`이 하단 바를 숨긴다. `studySessionProvider.hasKind`가 조건이다.

## 3. 상태가 퍼지는 방식

```mermaid
flowchart LR
  UI["화면 watch"] --> Catalog["catalogControllerProvider"]
  UI --> Session["studySessionProvider"]
  UI --> Prefs["studyPrefsProvider"]
  Catalog --> Snap["CatalogState"]
  Snap --> Kanjis["kanjis"]
  Snap --> Fav["favoriteIds"]
  Snap --> Lists["builtinLists + userDecks"]
  Session --> Kind["kind, listId, shuffleNonce"]
  Prefs --> Dark["isDark"]
```

| Provider | 클래스 | 생명 | 디스크 |
| --- | --- | --- | --- |
| `userStoreProvider` | `UserStore` | `main`에서 override. 없으면 `StateError` | 읽기/쓰기 주체 |
| `appDatabaseProvider` | `AppDatabase` | `main`에서 만든 인스턴스를 override | 없음. 프로세스 메모리 |
| `kanjiRepositoryProvider` | `KanjiRepository` | `main`에서 `ensureReady()` 후 override | 시드 로드와 `_persist` |
| `catalogControllerProvider` | `CatalogController` | 시드가 준비됐으면 첫 `build`가 동기 스냅샷 | 간접. Notifier가 store를 patch |
| `studyPrefsProvider` | `StudyPrefsNotifier` | 시작 시 `isDark`만 복원 | `isDark` |
| `studySessionProvider` | `StudySessionNotifier` | 시작 시 `selectedKind`만 복원. 목록은 비운다 | `selectedKind`, `selectedListId` |
| `quizSessionProvider` | `QuizSessionNotifier` | 메모리. 홈 종류를 바꿀 때 같이 바뀐다 | 없음 |
| `dictionaryDbProvider` | `FutureProvider` | 첫 검색/추가 때 DB를 연다 | 사전 파일 복사만. 사용자 행은 안 씀 |
| `routerProvider` | `GoRouter` | 앱 수명 | 없음 |

화면은 `KanjiRepository`를 직접 watch하지 않는다. `CatalogState`가 카드, 즐겨찾기, 목록 메타를 한 번에 준다. 쓰기(`addUserKanji`, `toggleFavorite`, `createUserDeck` 등)가 끝나면 `_reload()`가 `repo.all()`과 `UserStore.load()`로 스냅샷을 다시 만든다.

## 4. 시나리오

### 4.1 앱 기동과 내장 덱

`main`은 첫 프레임보다 먼저 저장소를 열고 시드를 읽는다. 그 사이 웹은 `index.html` 스플래시가 남아 있고, 홈은 로딩 인디케이터 없이 종류 선택으로 시작한다.

```mermaid
sequenceDiagram
  participant Main as main
  participant Store as UserStore
  participant Repo as KanjiRepository
  participant Asset as lists.json and deck JSON
  participant DB as AppDatabase
  participant Cat as CatalogController

  Main->>Store: UserStore.create()
  Note over Store: 웹 localStorage 또는<br/>kanji_kr_user.json
  Main->>Repo: ensureReady()
  Repo->>Asset: lists.json
  loop 덱 6개
    Repo->>Asset: list.asset
    Asset-->>Repo: Kanji 배열
    Repo->>DB: upsertKanji
  end
  Repo->>Store: load()
  alt seedRevision이 kSeedRevision보다 낮음
    Repo->>DB: isUserAdded 카드만 upsert
    Repo->>Store: patch userKanjis, seedRevision
  else 개정 일치
    Repo->>DB: userKanjis 전부 upsert
  end
  Repo->>DB: setFavorites
  Main->>Cat: ProviderScope override 후 runApp
  Cat->>Repo: loadedKanjis()
  Cat->>Store: load()
  Cat-->>Cat: CatalogState
```

내장 덱은 `assets/data/lists.json`이 가리킨다.

| id | kind | 제목 | asset |
| --- | --- | --- | --- |
| `kanji_beg` | `kanji` | 초급 한자 | `assets/data/kanji/beg.json` |
| `kanji_mid` | `kanji` | 중급 한자 | `assets/data/kanji/mid.json` |
| `kanji_adv` | `kanji` | 고급 한자 | `assets/data/kanji/adv.json` |
| `verb_beg` | `word` | 초급 동사 | `assets/data/word/verb_beg.json` |
| `verb_mid` | `word` | 중급 동사 | `assets/data/word/verb_mid.json` |
| `verb_adv` | `word` | 고급 동사 | `assets/data/word/verb_adv.json` |

`n5_word`, `n5_kanji`는 번들에 남아 있어도 `_removedListIds`로 목록에서 뺀다.

시드 개정은 `kSeedRevision`(현재 2)이다. 로컬 `seedRevision`이 더 낮으면, 시드를 고쳐 저장해 둔 사본은 버리고 직접 추가한 카드(`isUserAdded`)만 남긴다. 그 다음 번들 JSON이 다시 기준이 된다.

화면에 보이는 줄은 시드 그대로가 아니다. `composeListsForKind`가 종류별로 이렇게 잇는다.

1. 그 `kind`의 시드 덱
2. `userDecks` 중 같은 종류 (`id`는 `user_<timestamp>`)
3. 가상 목록 `user` ("추가한 한자/단어"). `userListHidden`이면 숨김
4. 가상 목록 `favorites`

### 4.2 카드 학습

학습 위치와 정답 표시는 `StudyPage`의 `State`다. `_index`, `_showCurrentAnswer`, `_alwaysShow`, 페이지 컨트롤러. `shuffleNonce`만 `StudySession`에 있고, 이것도 디스크에 안 쓴다.

```mermaid
sequenceDiagram
  participant Home as HomeBrowseBody
  participant Sess as StudySessionNotifier
  participant Store as UserStore
  participant Page as StudyPage
  participant Cat as CatalogState

  Home->>Sess: selectKind
  Sess->>Store: patch selectedKind, selectedListId 빈 값
  Sess->>Sess: QuizSessionNotifier.selectKind
  Home->>Page: push /study/:listId
  Page->>Cat: itemsFor(listId, kind)
  Cat-->>Page: withShuffle(cards, shuffleNonce)
  Note over Page: _index, 정답 표시는 State
  Page->>Cat: toggleFavorite
  Cat->>Store: favoriteIds, userKanjis
```

저장되는 것

- 종류 선택: `selectedKind` (`kanji` / `word`)
- 목록 선택: `selectList`가 `selectedListId`를 쓰기는 한다. 다시 켜면 `StudySession.build`가 종류만 복원하고 목록은 비운다. 카드는 라우트로만 연다.
- 즐겨찾기: `favoriteIds`
- 다크 모드: `isDark`

저장되지 않는 것

- 지금 보고 있는 카드 인덱스
- 셔플 순서(`shuffleNonce`. 같은 세션 안에서는 `Random(nonce)`로 유지)
- 정답 항상 표시(`_alwaysShow`). `UserData.alwaysShowAnswer` 필드는 JSON에 남아 있지만 `StudyPrefs`는 더 이상 읽지도 쓰지도 않는다. 학습 화면을 나가면 꺼진다.

### 4.3 퀴즈와 오답

문항 생성은 순수 함수 `buildQuiz`다. 진행 숫자와 오답 목록은 `_QuizPageState` 필드다. Provider에 넣지 않고, `UserStore`에도 쓰지 않는다.

```mermaid
sequenceDiagram
  participant Quiz as QuizPage
  participant Cat as CatalogState
  participant Build as buildQuiz

  Quiz->>Cat: itemsFor(listId, kind)
  Cat-->>Quiz: pool
  Quiz->>Build: items, QuizMode
  Build-->>Quiz: QuizQuestion 배열
  Note over Quiz: 20개씩 _setStart
  Quiz->>Quiz: _answer
  alt 정답
    Quiz->>Quiz: _correctCount += 1
  else 오답 또는 잘 모르겠어요
    Quiz->>Quiz: _wrongAnswers에 문항 추가
  end
  Quiz->>Build: prompts = 틀린 카드만
  Note over Quiz: 화면을 닫으면 점수와 오답이 사라진다
```

규칙

- 보기는 정답 1개 + 오답 3개. 목록이 4장 미만이거나, 같은 뜻이라 서로 다른 보기 4개를 못 만들면 그 문항은 빠진다.
- 한 세트는 `kQuizSetSize` 20문항. 남으면 다음 세트.
- 모드 `QuizMode.meaning`은 뜻을, `QuizMode.literal`은 글자를 보기로 낸다.
- 오답 다시 풀기는 틀린 `prompt`만 문제로 내고, 오답 보기는 원래 `pool`에서 다시 뽑는다.
- `quizSessionProvider`는 퀴즈 탭의 종류만 기억한다. 목록 id와 점수는 기억하지 않는다.

### 4.4 검색, 커스텀 목록, 카드 추가와 삭제

검색은 카탈로그를 훑지 않는다. `DictionaryDbService.search`가 `entries` / `entries_fts`를 본다. 시드 카드(`source == seed`)만 `/kanji/:id`로 학습 화면에 들어갈 수 있다. 외부 사전 행은 상세 시트에서 목록에 복사한다.

```mermaid
sequenceDiagram
  participant Search as SearchPage
  participant Dict as DictionaryDbService
  participant Sheet as list_pick_sheet
  participant Cat as CatalogController
  participant Repo as KanjiRepository
  participant DB as AppDatabase
  participant Store as UserStore

  Search->>Dict: search(query, filter)
  Dict-->>Search: DictionaryEntry 목록
  Search->>Sheet: showListPickSheet
  Sheet-->>Search: listId, title
  Search->>Cat: addUserKanji(entry.toKanji(listId))
  Cat->>Repo: addUserKanji
  Repo->>DB: containsLiteral, upsertKanji
  Repo->>Store: patch favoriteIds, userKanjis
  Cat->>Cat: _reload
```

목록 만들기, 이름 수정, 삭제는 `HomeBrowseBody`와 `list_pick_sheet`가 `CatalogController`를 호출한다.

| 동작 | 메서드 | 저장 |
| --- | --- | --- |
| 새 한자장/단어장 | `createUserDeck` | `userDecks`에 `UserDeck`. id는 `user_<epoch ms>` |
| 이름 수정 | `renameUserList` | `user`면 `userListTitle`, 그 외는 해당 `UserDeck.title` |
| 목록 삭제 | `deleteUserList` | 그 목록의 `isUserAdded` 카드 삭제. `user` 목록은 숨기고 이름을 비운다. 시드 덱은 `canEditList`가 거절 |
| 카드 추가 | `addUserKanji` | 같은 목록·종류·글자면 `alreadyExists`. id가 이미 있어도 거절 |
| 카드 수정 | `updateKanji` | 시드 카드여도 `_persistedIds`에 넣어 사용자 JSON이 시드를 덮는다 |
| 카드 삭제 | `deleteUserKanji` | `isUserAdded`만. 시드 원본은 안 지운다 |
| 즐겨찾기에서 추가 | `addUserKanji` 후 `toggleFavorite` | 대상이 `favorites`일 때만 |

같은 글자를 다른 목록에 넣는 것은 이동이 아니다. id에 `listId`가 들어가서(`user_kanji_<listId>_<literal>` 또는 `user_word_<listId>_<literal>`) 목록마다 별도 카드가 된다. `user` 목록만 `Kanji.userIdFor` 규칙을 쓴다(`user_<literal>`, `user_word_<literal>`). 수정 화면은 `listId`를 바꾸지 않는다. 한 장의 소속을 옮기는 API는 없다.

이름 중복은 `takenDeckNames`가 막는다. 비교는 trim + `toLowerCase`이고, 수정 중인 id는 `excludeId`로 뺀다. 이 검사는 다이얼로그에만 있고 `createUserDeck` 자체는 중복을 다시 보지 않는다.

### 4.5 사전 DB와 AI

사용자 JSON을 파일로 가져오거나 내보내는 화면은 없다. JSON이 오가는 곳은 세 갈래다.

1. 앱이 번들 시드를 `Kanji.fromJson`으로 읽는다.
2. `UserStore`가 `UserData.toJson` / `fromJson`으로 자기 상태를 쓴다.
3. 추가 화면이 AI HTTP JSON을 `Kanji.fromJson`으로 받는다.

사전 DB는 빌드 산출물이다. `scripts/build_dictionary_db.py`가 시드 JSON, KANJIDIC2, libhangul `hanja.txt`, 위키낱말사전 추출본을 합쳐 `assets/db/dictionary.db`를 만든다. 앱은 읽기 전용으로 연다. 기기 복사본의 `user_version`이 `kDictionaryDbVersion`(4)보다 낮으면 에셋에서 다시 덮어쓴다. 웹은 파일을 쓸 수 없어 sqlite wasm이 IndexedDB에 같은 바이트를 둔다.

```mermaid
sequenceDiagram
  participant Form as KanjiAddPage
  participant Ai as AiService
  participant API as FastAPI /api/suggestions
  participant LLM as OpenAI
  participant Dict as DictionaryDbService

  Form->>Ai: getSuggestions(text, kind)
  Ai->>API: text, entry_type
  API->>LLM: KANJI_SYSTEM 또는 WORD_SYSTEM
  LLM-->>API: LlmPayload items 최대 3
  API-->>Ai: SuggestionResponse
  Ai-->>Form: List of Kanji
  Form->>Dict: entryForLiteral
  Dict-->>Form: overlaySuggestion
  Note over Form: 예문과 id는 추천값을 유지<br/>뜻, 읽기, 획수는 사전이 있으면 사전 값
  Form->>Form: 사용자가 고르면 폼에 채움
  Note over Form: 저장은 4.4의 addUserKanji와 같다
```

백엔드(`backend/main.py`, `flow.py`, `schemas.py`)는 카드 저장소가 아니다. `POST /api/suggestions`만 있고, 앱의 `UserStore`나 SQLite와 연결되지 않는다. 모델 기본값은 `gpt-4o-mini`다. `tools/fill_examples.py`는 시드 JSON 예문을 채우는 개발용 스크립트이고 앱 런타임과 연결되어 있지 않다.

## 5. 모델과 저장 구조

### 5.1 메모리 모델

| 모델 | 파일 | 쓰는 곳 | 필드 |
| --- | --- | --- | --- |
| `Kanji` | `lib/shared/models/kanji.dart` | 시드, 사용자 카드, AI 응답 | `id`, `literal`, `jlpt`, `strokeCount`, `koreanMeaning`, `meaningsKo`, `onYomi`, `kunYomi`, `examples`, `kind`, `listId`, `reading`, `isUserAdded` |
| `KanjiExample` | 같은 파일 | 예문 | `jp`, `kana`, `ko` |
| `Reading` | `lib/shared/models/reading.dart` | 음독·훈독 | `kana`, `romaji` |
| `EntryKind` | `study_list.dart` | 한자/단어 구분 | `kanji`, `word`, `mixed` |
| `StudyList` | `study_list.dart` | 시드 덱과 가상 목록 | `id`, `kind`, `titleKo`, `titleJa`, `asset`, `isVirtual` |
| `UserDeck` | `study_list.dart` | 사용자가 만든 목록 | `id`, `kind`, `title` |
| `CatalogState` | `providers.dart` | 화면 스냅샷 | `kanjis`, `favoriteIds`, `builtinLists`, `userDecks`, `userListTitle`, `userListHidden` |
| `StudySession` | `providers.dart` | 홈·퀴즈 선택 | `kind`, `listId`, `shuffleNonce` |
| `StudyPrefs` | `providers.dart` | 테마 | `isDark` |
| `QuizQuestion` | `quiz_builder.dart` | 퀴즈 한 문항. 메모리만 | `prompt`, `choices`, `choiceKanji`, `correctIndex`, `mode` |
| `DictionaryEntry` | `dictionary_db_service.dart` | 검색 한 행 | `source`, `sourceId`, `literal`, `reading`, `meaningKo`, `meanings`, `kind`, `jlpt`, `onYomi`, `kunYomi`, `strokeCount`, `examples` |

가상 목록 id는 `ListIds.favorites` (`favorites`), `ListIds.user` (`user`)다. 카드의 `listId`와는 따로, `itemsForList`가 멤버십을 계산한다.

### 5.2 `UserStore` JSON

키 이름은 `kanji_kr_user_v1`다.

| 플랫폼 | 구현 | 위치 |
| --- | --- | --- |
| iOS / Android | `FileStringStore` | 앱 지원 디렉터리 `kanji_kr_user.json`. 파일 루트는 `{ "kanji_kr_user_v1": "<UserData JSON 문자열>" }` |
| 웹 | `WebStringStore` | `localStorage['kanji_kr_user_v1']`. 예전 `flutter.kanji_kr_user_v1`도 한 번 읽는다 |
| 그 외 | `string_store_stub.dart` | 메모리 |

처음 파일을 열 때 값이 없으면 같은 키의 `SharedPreferences` 문자열을 한 번 옮긴다.

`UserData.toJson()` 키:

| JSON 키 | 타입 | 의미 | 실제로 갱신하는 코드 |
| --- | --- | --- | --- |
| `favoriteIds` | `string[]` | 즐겨찾기 카드 id | `KanjiRepository._persist` |
| `userKanjis` | `Kanji[]` | 직접 추가 + 시드 수정 사본 | `_persist`. 시드 개정 시 사용자 추가만 남김 |
| `alwaysShowAnswer` | `bool` | 예전 정답 고정 | 현재 UI는 쓰지 않음. 기본 `false` |
| `isDark` | `bool` | 다크 모드 | `StudyPrefsNotifier.toggleDark` |
| `selectedListId` | `string` | 마지막 목록 | `StudySessionNotifier.selectList` / `clearList`. 재시작 복원에는 안 씀 |
| `selectedKind` | `string` | `kanji` / `word` / 빈 값 | `selectKind` / `clearKind`. 재시작 시 복원 |
| `userDecks` | `UserDeck[]` | 만든 목록 | `createUserDeck`, `renameUserList`, `deleteUserList` |
| `userListTitle` | `string` | `user` 목록의 바꾼 이름 | `renameUserList` |
| `userListHidden` | `bool` | `user` 목록을 지운 상태 | `deleteUserList` |
| `seedRevision` | `int` | 마지막으로 적용한 시드 개정 | `ensureReady`. 상수 `kSeedRevision`과 비교 |

`patch`에 `null`을 넘기면 그 필드는 유지된다.

### 5.3 사전 SQLite

파일: `assets/db/dictionary.db`. 버전 상수 `kDictionaryDbVersion` = `scripts/build_dictionary_db.py`의 `DB_VERSION` = 4.

`entries`

| 컬럼 | 의미 |
| --- | --- |
| `id` | INTEGER PRIMARY KEY |
| `source` | `seed`, `kanjidic`, `wiktionary` |
| `source_id` | 시드면 `kanji_1` 같은 카드 id. 외부 사전이면 그쪽 id |
| `list_id` | 시드 덱 id. 외부 사전은 빈 문자열 |
| `literal` | 표제어 |
| `reading` | 히라가나 읽기 |
| `meaning_ko` | 한국어 뜻 한 줄 |
| `meanings_json` | 뜻 배열 JSON |
| `kind` | `kanji` 또는 `word` |
| `jlpt` | 등급 문자열. 시드 한자는 `BEG` 같은 값을 쓰기도 한다 |
| `on_yomi`, `kun_yomi` | `・`로 이은 읽기 |
| `stroke_count` | 획수 |
| `examples_json` | `KanjiExample` 배열 JSON |
| `search_text` | 검색용으로 붙인 소문자 문자열 |

제약은 `UNIQUE(source, source_id)`. 인덱스는 `kind`, `literal`, `reading`, `source`.

`entries_fts`는 FTS5 trigram이다. 내용 컬럼은 `literal`, `reading`, `meaning_ko`이고 `content='entries'`다. 검색어가 모두 3글자 이상일 때만 MATCH를 쓰고, 더 짧거나 FTS가 실패하면 `search_text LIKE`로 내려간다. 정렬은 표제어 일치, 읽기 일치, 그다음 시드 행 우선이다.

이 DB에는 사용자 테이블이 없다.

### 5.4 AI 요청 JSON

`AiService.baseUrl` = `https://kanji-kr.onrender.com`

요청 `POST /api/suggestions`

| 필드 | 값 |
| --- | --- |
| `text` | 사용자가 친 글 |
| `entry_type` | `kanji` 또는 `word` |

응답 `suggestions[]`는 `KanjiResponse`다. `literal`, `koreanMeaning`, `onYomi[]`, `kunYomi[]`, `examples[]`(`jp`, `ko`), `kind`, `reading`. 앱은 이 객체를 `Kanji.fromJson`으로 읽는다. id가 없으면 `Kanji.userIdFor`가 임시 id를 만든다. 폼에 채울 뿐, 고르기 전에 저장하지 않는다.

## 6. 없는 흐름

문서화 요청에 있었지만 코드에 없는 것이다.

- 학습 진도(어디까지 봤는지, 맞힌 횟수)를 저장하지 않는다.
- 퀴즈 오답 기록을 다음 실행까지 남기지 않는다. `_wrongAnswers`는 그 화면의 `State`다.
- 사용자가 만든 덱을 JSON으로 내보내거나, 외부 JSON을 가져와 합치는 화면이 없다.
- 카드 한 장을 다른 목록으로 옮기는 단일 연산이 없다. 다른 목록에 추가하면 새 id의 사용자 카드가 생긴다.
- Hive는 의존성에 없다. 카탈로그용 SQLite도 없다. SQLite는 사전 검색 전용이다.
