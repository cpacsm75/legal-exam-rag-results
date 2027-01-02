# 프론티어 모델 비교표 — 제15회 변호사시험 (외부 데이터 + 우리 스택)

출처: GitHub `NiceTry3675/korean-bar-exam-llm` — `제15회 변호사시험 LLM 풀이.xlsx` (40개 모델/조건, 빨간 글씨=오답).

- 외부 모델: **도구 없음(문제 본문만) · 시간 제한 없음 · 1회 응답**
- 우리 스택: **검색·법령 도구 사용 · 문항당 약 1.3분 · 1표**
- 조건이 달라 직접 우열 비교는 아니며, `(v2)` 관대 채점 변형은 제외(공식 v1 기준)

## 1. 총점 (150문항 · 375점 만점, 문항당 2.5점)

| 모델 | 공법/40 | 민사법/70 | 형사법/40 | 합계/150 | 점수/375 | 민법 38 | 민소 13 |
|---|---|---|---|---|---|---|---|
| Claude Fable 5 (max) | 39 | 67 | 39 | 145 | 362.5 | 36 | 13 |
| Claude Fable 5.1 (max) | 38 | 67 | 40 | 145 | 362.5 | 35 | 13 |
| Claude Opus 5 (max) | 39 | 67 | 37 | 143 | 357.5 | 36 | 12 |
| Claude Fable 5 (high) | 38 | 67 | 37 | 142 | 355.0 | 36 | 12 |
| Claude Opus 5 (high) | 38 | 67 | 35 | 140 | 350.0 | 36 | 12 |
| Claude Fable 5.1 (high) | 36 | 66 | 36 | 138 | 345.0 | 34 | 13 |
| GPT-6 Astra (high) | 38 | 62 | 37 | 137 | 342.5 | 31 | 12 |
| GPT-6 Astra (max) | 38 | 61 | 38 | 137 | 342.5 | 33 | 10 |
| GPT-6 Astra (low) | 37 | 61 | 37 | 135 | 337.5 | 30 | 12 |
| Gemini 3.1 Pro Preview (high) | 35 | 62 | 38 | 135 | 337.5 | 33 | 11 |
| Claude Fable 5.1 (low) | 36 | 62 | 36 | 134 | 335.0 | 32 | 12 |
| Gemini 3.8 Flash (low) | 36 | 66 | 32 | 134 | 335.0 | 36 | 12 |
| Claude Fable 5 (low) | 36 | 62 | 35 | 133 | 332.5 | 34 | 11 |
| Gemini 3.1 Pro Preview (low) | 35 | 61 | 36 | 132 | 330.0 | 33 | 9 |
| Gemini 3.8 Flash (high) | 35 | 59 | 36 | 130 | 325.0 | 29 | 13 |
| Gemini 3.6 Flash (high) | 37 | 56 | 34 | 127 | 317.5 | 31 | 9 |
| Gemini 3.6 Flash (low) | 35 | 59 | 31 | 125 | 312.5 | 31 | 11 |
| Claude Opus 5 (none) | 33 | 61 | 29 | 123 | 307.5 | 31 | 12 |
| GPT-5.6 Sol (high) | 36 | 55 | 32 | 123 | 307.5 | 28 | 9 |
| GPT-5.6 Sol (max) | 34 | 58 | 31 | 123 | 307.5 | 30 | 11 |
| Claude Opus 4.8 (max) | 34 | 57 | 29 | 120 | 300.0 | 31 | 8 |
| Claude Opus 4.8 (none) | 32 | 59 | 28 | 119 | 297.5 | 30 | 10 |
| Claude Opus 4.8 (high) | 33 | 53 | 31 | 117 | 292.5 | 31 | 6 |
| Claude Sonnet 5 (max) | 32 | 48 | 27 | 107 | 267.5 | 24 | 7 |
| GPT-5.6 Sol (none) | 27 | 46 | 32 | 105 | 262.5 | 21 | 10 |
| GPT-5.6 Luna (high) | 31 | 40 | 26 | 97 | 242.5 | 15 | 9 |
| Claude Sonnet 5 (none) | 24 | 47 | 24 | 95 | 237.5 | 24 | 7 |
| GPT-5.6 Terra (max) | 30 | 39 | 26 | 95 | 237.5 | 15 | 9 |
| Claude Sonnet 5 (high) | 28 | 42 | 23 | 93 | 232.5 | 19 | 7 |
| GPT-5.6 Terra (high) | 28 | 37 | 27 | 92 | 230.0 | 16 | 6 |
| GPT-5.6 Terra (none) | 27 | 36 | 29 | 92 | 230.0 | 17 | 5 |
| GPT-5.6 Luna (max) | 30 | 36 | 23 | 89 | 222.5 | 13 | 6 |
| Gemini 3.5 Flash-Lite (low) | 22 | 38 | 24 | 84 | 210.0 | 20 | 8 |
| Gemini 3.5 Flash-Lite (high) | 24 | 34 | 22 | 80 | 200.0 | 17 | 7 |
| GPT-5.6 Luna (none) | 19 | 33 | 17 | 69 | 172.5 | 15 | 7 |

## 2. 민법 38문항 기준 (우리 실험 범위 · 내림차순)

| 민법 38 | 모델·조건 | 비고 |
|---|---|---|
| 36/38 | Claude Fable 5 (max) | 외부·무도구·무시간제한 |
| 36/38 | Claude Fable 5 (high) | 외부·무도구·무시간제한 |
| 36/38 | Claude Opus 5 (max) | 외부·무도구·무시간제한 |
| 36/38 | Claude Opus 5 (high) | 외부·무도구·무시간제한 |
| 36/38 | Gemini 3.8 Flash (low) | 외부·무도구·무시간제한 |
| 35/38 | Claude Fable 5.1 (max) | 외부·무도구·무시간제한 |
| 35/38 | **우리: e8bq4 + KURE-Reranker-base** | 도구·1표·문항당 1.3분 · 오답 10·19·35 |
| 34/38 | Claude Fable 5.1 (high) | 외부·무도구·무시간제한 |
| 34/38 | Claude Fable 5 (low) | 외부·무도구·무시간제한 |
| 34/38 | **우리: e8bq4 + Qwen3-Reranker-4B** | 도구·1표 · 오답 10·17·20·26 |
| 33/38 | GPT-6 Astra (max) | 외부·무도구·무시간제한 |
| 33/38 | Gemini 3.1 Pro Preview (high) | 외부·무도구·무시간제한 |
| 33/38 | Gemini 3.1 Pro Preview (low) | 외부·무도구·무시간제한 |
| 32/38 | Claude Fable 5.1 (low) | 외부·무도구·무시간제한 |
| 31/38 | Claude Opus 5 (none) | 외부·무도구·무시간제한 |
| 31/38 | Claude Opus 4.8 (max) | 외부·무도구·무시간제한 |
| 31/38 | Claude Opus 4.8 (high) | 외부·무도구·무시간제한 |
| 31/38 | GPT-6 Astra (high) | 외부·무도구·무시간제한 |
| 31/38 | Gemini 3.6 Flash (high) | 외부·무도구·무시간제한 |
| 31/38 | Gemini 3.6 Flash (low) | 외부·무도구·무시간제한 |
| 30/38 | Claude Opus 4.8 (none) | 외부·무도구·무시간제한 |
| 30/38 | GPT-6 Astra (low) | 외부·무도구·무시간제한 |
| 30/38 | GPT-5.6 Sol (max) | 외부·무도구·무시간제한 |
| 29/38 | Gemini 3.8 Flash (high) | 외부·무도구·무시간제한 |
| 29/38 | 우리(기존): Agnes + KURE-v3 | 이전 51문항 실행 기준 |
| 28/38 | GPT-5.6 Sol (high) | 외부·무도구·무시간제한 |
| 24/38 | Claude Sonnet 5 (max) | 외부·무도구·무시간제한 |
| 24/38 | Claude Sonnet 5 (none) | 외부·무도구·무시간제한 |
| 21/38 | GPT-5.6 Sol (none) | 외부·무도구·무시간제한 |
| 20/38 | Gemini 3.5 Flash-Lite (low) | 외부·무도구·무시간제한 |
| 19/38 | Claude Sonnet 5 (high) | 외부·무도구·무시간제한 |
| 17/38 | GPT-5.6 Terra (none) | 외부·무도구·무시간제한 |
| 17/38 | Gemini 3.5 Flash-Lite (high) | 외부·무도구·무시간제한 |
| 16/38 | GPT-5.6 Terra (high) | 외부·무도구·무시간제한 |
| 15/38 | GPT-5.6 Luna (high) | 외부·무도구·무시간제한 |
| 15/38 | GPT-5.6 Luna (none) | 외부·무도구·무시간제한 |
| 15/38 | GPT-5.6 Terra (max) | 외부·무도구·무시간제한 |
| 13/38 | GPT-5.6 Luna (max) | 외부·무도구·무시간제한 |

## 3. 요약

- 외부 최고 **36/38** = Claude Fable 5 (max·high) · Claude Opus 5 (max·high) · Gemini 3.8 Flash (low)
- 우리 최고 **35/38** = e8bq4 + KURE-Reranker-base (도구 사용) → 외부 최고와 1문항 차, Fable 5.1 (max)·중앙값(31) 상회
- GPT-6 Astra (high·max) 137/150, 민법 38 33/38 (max)·31/38 (high)
- Gemini 3.1 Pro Preview (high) 135/150, 민법 38 33/38
- 외부 데이터는 도구·시간 조건이 달라 같은 조건 비교가 아님을 전제로 해석할 것
