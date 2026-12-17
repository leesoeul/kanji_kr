#!/usr/bin/env python3
"""예문이 비어 있는 한자/동사만 골라 예문 1개를 채웁니다.

이미 examples가 있는 항목은 다시 요청하지 않고 덮어쓰지도 않습니다.
동사는 사전형 그대로가 아니어도, 활용형 안에 표제어의 한자(또는 어간)가
남아 있으면 저장합니다.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import time
from pathlib import Path

from dotenv import load_dotenv
from openai import OpenAI

ROOT = Path(__file__).resolve().parents[1]
load_dotenv(ROOT / "backend/.env")

FILES = [
    ROOT / "assets/data/kanji/beg.json",
    ROOT / "assets/data/kanji/mid.json",
    ROOT / "assets/data/kanji/adv.json",
    ROOT / "assets/data/word/verb_beg.json",
    ROOT / "assets/data/word/verb_mid.json",
    ROOT / "assets/data/word/verb_adv.json",
]

BATCH = 15
# く/ぐ 동사의 과거·て형은 이단이 아니라 い/いだ가 된다. すく → すいた.
_GODAN = {
    "う": "わいうえお",
    "く": "かきくけこい",
    "ぐ": "がぎぐげごい",
    "す": "さしすせそ",
    "つ": "たちつてと",
    "ぬ": "なにぬねの",
    "ぶ": "ばびぶべぼ",
    "む": "まみむめも",
    "る": "らりるれろ",
}
_KANJI_RUN = re.compile(r"[^ぁ-んー]+")

MODEL = "gpt-4o-mini"

SYSTEM = """당신은 한국인을 위한 일본어 학습 앱의 예문 작가입니다.
각 항목(한자 또는 동사)마다 실용적이고 자연스러운 예문 1개를 만들어주세요.

필수 규칙:
1. 한자는 literal 글자를 문장 안에 그대로 넣을 것
2. 동사는 사전형 그대로가 아니어도 된다. 한자가 있으면 그 한자를 활용형과 함께 쓸 것 (行く → 行った, 聞く → 聞いた). 히라가나 동사는 그 동사의 활용형을 쓸 것 (くれる → くれた, びっくりする → びっくりした)
3. 초급~중급 학습자가 이해할 수 있는 짧고 명확한 문장
4. 의미(koreanMeaning)에 맞는 실제 사용 상황 반영
5. 각 항목마다 다른 문장 구조와 상황 사용 (패턴 반복 금지)
6. 후리가나/로마자/괄호 읽기 절대 금지
7. 한국어 번역은 자연스러운 한국어로 작성

절대 금지 패턴:
- "〜を勉強します", "〜ことがあります", "〜のが好きです", "〜のが大切です"
- "私は〜", "〜です/ます"로 끝나는 단조로운 문장 반복
- 뜻을 그대로 옮긴 어색한 문장 (예: "私はいることがあります")

좋은 예문 예시:
- 한자 '山': "富士山は日本で一番高い。" / "후지산은 일본에서 가장 높다."
- 동사 'いる': "猫が部屋にいる。" / "고양이가 방에 있다."
- 동사 '行く': "週末、友達と映画館に行った。" / "주말에 친구와 영화관에 갔다."

JSON 형식으로만 반환: {"examples":[{"id":"...","jp":"...","ko":"..."}]}
"""


def resolve_model(override: str | None) -> str:
    """이 스크립트만 모델을 바꾼다. backend/.env의 추천 API 설정은 그대로 둔다."""
    model = (override or os.getenv("OPENAI_MODEL") or "gpt-4o-mini").strip()
    if model.startswith("openai/"):
        model = model.split("/", 1)[1]
    if not model.startswith("gpt"):
        print(f"모델 '{model}'은 gpt 계열이 아니어서 gpt-4o-mini로 돌립니다.")
        return "gpt-4o-mini"
    return model


def needs_example(item: dict) -> bool:
    examples = item.get("examples") or []
    if not examples:
        return True
    first = examples[0] if isinstance(examples[0], dict) else {}
    return not (first.get("jp") or "").strip() or not (first.get("ko") or "").strip()


def contains_headword(item: dict, jp: str) -> bool:
    """한자는 글자 그대로, 동사는 활용형도 표제어가 남아 있으면 통과."""
    # 〜ておく 처럼 앞에 붙은 〜는 다른 동사가 들어갈 자리다.
    literal = item["literal"].lstrip("〜～")
    if literal in jp:
        return True
    if (item.get("kind") or "kanji") != "word":
        return False
    runs = _KANJI_RUN.findall(literal)
    if runs:
        return all(run in jp for run in runs)
    if literal.endswith("する") and len(literal) > 2 and literal[:-2] in jp:
        return True
    stem = literal[:-1]
    if len(stem) >= 2 and stem in jp:
        return True
    if len(stem) == 1:
        return any((stem + tail) in jp for tail in _GODAN.get(literal[-1], ""))
    return False


def first_kana(readings: object) -> str:
    if not isinstance(readings, list) or not readings:
        return ""
    first = readings[0]
    if isinstance(first, dict):
        return str(first.get("kana") or "")
    return ""


def payload_for(item: dict) -> dict:
    kind = item.get("kind") or "kanji"
    row = {
        "id": item["id"],
        "kind": kind,
        "literal": item["literal"],
        "meaning": item.get("koreanMeaning") or "",
    }
    if kind == "word":
        row["reading"] = item.get("reading") or ""
    else:
        row["kun"] = first_kana(item.get("kunYomi"))
        row["on"] = first_kana(item.get("onYomi"))
    return row


def request_batch(
    client: OpenAI,
    batch: list[dict],
    *,
    strict: bool = False,
) -> dict[str, dict]:
    user = (
        "다음 항목들의 예문을 만들어주세요. 각각 다른 문장 구조를 사용하세요.\n"
        + json.dumps(batch, ensure_ascii=False)
    )
    if strict:
        user += (
            "\n앞의 문장은 표제어를 쉬운 말로 바꿔서 탈락했다. "
            "한자는 그 글자를 다른 한자나 히라가나로 바꾸지 말고 jp 안에 그대로 넣어라. "
            "동사도 표제어의 한자를 빠뜨리지 마라. "
            "literal이 〜로 시작하면 〜 기호는 쓰지 말고, 그 뒤 표현을 다른 동사 뒤에 붙여라. "
            "私は로 시작하지 마라."
        )
    last_error = None
    for attempt in range(4):
        try:
            response = client.chat.completions.create(
                model=MODEL,
                temperature=0.8,  # 더 다양한 응답을 위해 temperature 증가
                response_format={"type": "json_object"},
                messages=[
                    {"role": "system", "content": SYSTEM},
                    {"role": "user", "content": user},
                ],
            )
            raw = response.choices[0].message.content or "{}"
            data = json.loads(raw)
            rows = data.get("examples") or data.get("items") or []
            result: dict[str, dict] = {}
            for row in rows:
                item_id = row.get("id")
                jp = (row.get("jp") or "").strip()
                ko = (row.get("ko") or "").strip()
                if item_id and jp and ko:
                    result[item_id] = {"jp": jp, "kana": "", "ko": ko}
            return result
        except Exception as error:  # noqa: BLE001
            last_error = error
            time.sleep(1.5 * (attempt + 1))
    raise RuntimeError(f"batch failed: {last_error}")


def is_bad_example(jp: str) -> bool:
    """템플릿이거나 품질이 낮은 예문 판별"""
    bad_patterns = [
        "勉強します",
        "ことがあります",
        "のが好きです",
        "のが大切です",
        "わたしは",
        "私は",
    ]
    return any(pattern in jp for pattern in bad_patterns)


def apply_examples(items: list[dict], examples: dict[str, dict]) -> int:
    filled = 0
    for item in items:
        example = examples.get(item["id"])
        if example is None:
            continue
        if not contains_headword(item, example["jp"]):
            continue
        if is_bad_example(example["jp"]):
            continue
        item["examples"] = [example]
        item.pop("hint", None)
        item.pop("koreanHanja", None)
        filled += 1
    return filled


def write_items(path: Path, items: list[dict]) -> None:
    path.write_text(
        json.dumps(items, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


def process_file(client: OpenAI, path: Path) -> None:
    items = json.loads(path.read_text(encoding="utf-8"))
    pending = [item for item in items if needs_example(item)]
    print(f"\n{'=' * 60}")
    print(
        f"처리 중: {path.relative_to(ROOT)} "
        f"(전체 {len(items)}개, 예문 없음 {len(pending)}개)"
    )
    print(f"{'=' * 60}")
    if not pending:
        print("채울 항목이 없습니다.")
        return

    total_filled = 0
    for start in range(0, len(pending), BATCH):
        batch_items = pending[start : start + BATCH]
        payload = [payload_for(item) for item in batch_items]
        end = start + len(batch_items)

        print(f"\n[{start + 1}-{end}] 예문 생성 중...", end=" ", flush=True)
        examples = request_batch(client, payload)
        filled = apply_examples(batch_items, examples)

        still_empty = [item for item in batch_items if needs_example(item)]
        if still_empty:
            print(f"재생성 중({len(still_empty)}개)...", end=" ", flush=True)
            retry = request_batch(
                client,
                [payload_for(item) for item in still_empty],
                strict=True,
            )
            filled += apply_examples(still_empty, retry)

        total_filled += filled
        print(f"완료 ({filled}개 성공)")

        if end % (BATCH * 5) == 0 or end == len(pending):
            write_items(path, items)
            print("  → 저장 완료")

    left = sum(1 for item in pending if needs_example(item))
    print(f"\n✓ 완료: {total_filled}개 채움, {left}개 남음")


def main() -> None:
    global MODEL
    parser = argparse.ArgumentParser(description="비어 있는 시드 예문만 채웁니다.")
    parser.add_argument(
        "--model",
        help="이 실행에만 쓸 모델. 생략하면 OPENAI_MODEL, 없으면 gpt-4o-mini.",
    )
    args = parser.parse_args()
    MODEL = resolve_model(args.model)

    api_key = os.getenv("OPENAI_API_KEY")
    if not api_key:
        raise SystemExit("OPENAI_API_KEY가 설정되지 않았습니다.")

    client = OpenAI(api_key=api_key.strip().strip('"'))

    print("\n" + "=" * 60)
    print(f"예문 생성 시작 ({MODEL}, 비어 있는 항목만)")
    print("=" * 60)

    for path in FILES:
        try:
            process_file(client, path)
        except Exception as error:
            print(f"\n✗ 오류 발생: {path.name}")
            print(f"  {error}")
            continue

    print("\n" + "=" * 60)
    print("모든 파일 처리 완료!")
    print("=" * 60)


if __name__ == "__main__":
    main()
