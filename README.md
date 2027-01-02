# 제15회·제12회 변호사시험 민사법 — 로컬 RAG 하네스 풀이 기록

로컬 PC(Windows 11 · RTX 3080 20GB)에서 **오픈웨이트 모델 + 자체 검색(RAG)·크로스인코더 리랭크 + 법령 도구**로
변호사시험 민사법 선택형을 풀고 문항 단위로 채점한 결과입니다.

- 제15회 민법 38문항 **35/38 (92.1%)**
- 제12회 36문항 **36/36 (100%)**

---

## 개요

| 항목 | 내용 |
|---|---|
| 시험 | 제15회 변호사시험 민사법 중 **민법 38문항** (1~35, 46, 47, 51) / 제12회 민사법 36문항 (1~35, 37 · 상법 제외) |
| 풀이 모델 | Agnes-3.1-Pro (오픈웨이트, 내부 게이트웨이, 1표 · medium) |
| 도구 | 자체 RAG 검색(교재 32,325청크) · 크로스인코더 리랭커 · 법제처 법령 조회(MCP) · 조문 강제 회수(LAWFORCE) |
| 임베딩 | qwen3-embedding:8b-q4_K_M (4096d) · 컬렉션 `textbooks_v5_e8bq4` |
| 리랭커 | KURE-Reranker-base (1.7B, cross-encoder) |
| 조건 | 확장(질의확장) OFF · 지식그래프 OFF · 1표 · 문항당 약 1.3분 |
| 채점 | 문항 단위 최종 선택지 일치 (부분점수 없음) |

> 이 기록은 변호사시험 **선택형 민사법 일부**만 다루므로 합격 여부를 산출하는 용도로 쓸 수 없습니다.

---

## 종합 성적

### 1) 최종 조합 (임베딩 8b-q4_K_M + KURE-Reranker-base)

| 시험 | 문항 | 정답 | 정답률 | 오답 | 소요 |
|---|---|---|---|---|---|
| 제15회 민법 | 38 | **35** | **92.1%** | 문10 · 문19 · 문35 | 49분 (문항당 1.3분) |
| 제12회 민사법 | 36 | **36** | **100%** | 없음 | 45분 (문항당 1.25분) |

### 2) 리랭커 비교 — 제15회 민법 38문항 (임베딩 8b-q4_K_M 고정)

| 리랭커 | 정답 | 정답률 | 오답 문항 |
|---|---|---|---|
| **KURE-Reranker-base** | **35/38** | **92.1%** | 10 · 19 · 35 |
| Qwen3-Reranker-4B | 34/38 | 89.5% | 10 · 17 · 20 · 26 |

### 3) 임베딩·리랭커 A/B — 민법 9문항 선택셋 (확장 OFF)

| 임베딩 (차원) | KURE-Reranker-base | Qwen3-Reranker-4B |
|---|---|---|
| KURE-v3 + 프롬프트 (2048) | 7/9 | 8/9 |
| qwen3-embedding:4b Q4_K_M (2560) | 9/9 | 7/9 |
| qwen3-embedding:4b q8_0 (2560) | 8/9 | 6/9 |
| **qwen3-embedding:8b-q4_K_M (4096)** | — (38문항 35/38 실측) | 8/9 (38문항 34/38) |

### 4) 기존 대비

| 조건 | 제15회 민법 38 | 제12회 36 |
|---|---|---|
| 기존: Agnes + KURE-v3(v5) + nano | 29/38 (76.3%) | 31/36 (86.1%) |
| **최종: 8b-q4 + KURE-Reranker-base** | **35/38 (92.1%)** | **36/36 (100%)** |

### 5) 외부 벤치마크 비교 — 제15회 민법 38문항 (참고)

같은 38문항 범위에서 공개 벤치마크(40개 모델, 도구 없음 · 시간 제한 없음)의 성적과 비교:

| 계열 | 모델 (추론) | 총점/150 | 민사법/70 | 민법 38 |
|---|---|---|---|---|
| Claude | Fable 5 (max) | 145 | 67 | 36 |
| Claude | Fable 5.1 (max) | 145 | 67 | 35 |
| Claude | Opus 5 (max) | 143 | 67 | 36 |
| Claude | Fable 5 (high) | 142 | 67 | 36 |
| Claude | Opus 5 (high) | 140 | 67 | 36 |
| Gemini | 3.1 Pro Preview (high) | 135 | 62 | 33 |
| Gemini | 3.8 Flash (low) | 134 | 66 | 36 |
| GPT | GPT-6 Astra (high) | 137 | 62 | 31 |
| GPT | GPT-6 Astra (max) | 137 | 61 | 33 |
| **우리** | **e8bq4 + KURE-Reranker-base (도구 사용·1표)** | — | — | **35** |
| **우리** | e8bq4 + Qwen3-Reranker-4B | — | — | 34 |
| — | 외부 40개 모델 중앙값 | 123 | 58.5 | 31 |

전체 40개 모델·조건의 총점·과목별·문항별 상세는 [FRONTIER_COMPARE_TABLE.md](./FRONTIER_COMPARE_TABLE.md) 에 있습니다.

> 외부 벤치마크는 **도구 없이 · 시간 제한 없이** 문항당 한 번에 응답한 결과이고,
> 이 저장소는 **검색·법령 도구를 쓰는 대신 문항당 1.3분** 제한 안에서 푼 결과입니다.
> 조건이 서로 다르므로 단순 우열 비교가 아닙니다. (`FRONTIER_XLSX_COMPARE_20270102.md`, `FRONTIER_WRONG_ANALYSIS.md`)

---

## 주요 발견

1. **임베딩을 8B(4096차원)로 올리니 문9가 처음 회복** — 4B(KURE-v3·qwen3-4b)에서는 계속 틀리던 문항.
2. **리랭커는 KURE-Reranker-base가 우위** (35 vs 34) — Qwen3-Reranker-4B는 킬러 문19·35를 잡았지만 문17·20·26을 놓쳐 총점에서 1문항 뒤졌습니다.
3. **양자화(Q4→Q8)는 속도·점수에 유의차 없음** — 임베딩 20.5/s 동일, 8B만 4B의 0.6배 속도(12.5/s).
4. **문19·문35는 상위 모델도 절반 이상 틀리는 킬러** (상위 22개 모델 중 각각 16개·14개 오답) — 우리 base는 35를 놓쳤고 Qwen3-RR은 19·35를 잡았습니다.
5. **문10은 우리만 일관되게 놓치는 문항** — 상위 22개 중 3개만 오답, 우리 리랭커 2종 모두 오답.
6. **질의 확장(autoexpand)은 끄는 것이 정본** — 리랭커 점수 스케일(로짓 vs 확률) 차이로 상시 발동해 점수를 떨어뜨림.
7. **지식그래프 주입은 효과 없음** — 정제(엔티티 23,019·관계 46,706) 후 8B로 재임베딩(62분)까지 마쳤으나, 오답 6문항 재시도 결과 1/6(신규 회복 0).
8. **제12회 36/36** — 제15회 특화가 아니라 일반화되는 스택임을 확인.
9. **외부 프론티어와 1문항 차** — 활성 8B 오픈웨이트 모델로 최고 프론티어(36/38)에 근접.
   단, 조건(도구 사용·시간 제한)이 다릅니다.

---

## 채점 방식

- **문항 단위 최종 선택지 일치**만 인정합니다. 부분점수·지문 단위 점수는 없습니다.
- 하네스는 지문별 O/X 판단을 모은 뒤 **콤보 매칭 규칙**으로 최종 선택지를 고릅니다:
  - `COMBO-MATCH`: 판정 조합이 어떤 선택지와 정확히 일치하면 그 선택지
  - 일치 없으면 `COMBO-FORCED`(가장 가까운 선택지) → 애매하면 `AMBIG-VOTE`(2표 일치 시 확정, 갈리면 3표)
  - 후보 없으면 `NOCAND-FORCED`
- 이번 실험은 **1표(medium)** 기준이며, 확장·그래프·LLM리랭크는 OFF입니다.
- 채점 스크립트: `score37.py` (정답 JSON과 최종 선택지를 대조).
- 정답표는 법무부 공개 정답을 사용합니다.

---

## 테스트 환경 및 주의사항

- **하드웨어**: Windows 11, RTX 3080 20GB (전력 200W 제한), Qdrant(6333), Ollama(11434), llama.cpp(8010/8014), 리랭커 서버(8015/8016, Python 3.13 + torch)
- **모델**: Agnes-3.1-Pro — 활성 8B 오픈웨이트 계열, 내부 OpenAI 호환 게이트웨이로 호출
- **도구**: `search`(RAG, top-k 4) · `law_search`(법제처 법령 MCP) · `LAWFORCE`(조문 인용 시 자동 조회)
- **시간**: 문항당 평균 약 1.3분 (38문항 49분) — 외부 벤치마크는 시간 제한 없음
- **표본 주의**: 1표 실행이라 ±1문항 변동이 큽니다(같은 조건에서도 문9·26 등이 오르내림). 38문항·36문항 단위로만 판단했습니다.
- **모델 응답 원문을 공개합니다** — `responses/` 폴더에 문항별 지문 판정(O/X)과 판단 이유, 최종 선택지, 도구 질의가 들어 있습니다. (외부 저장소처럼 원문을 숨기지 않습니다)
- **시험 문제 본문도 저장소에 포함하지 않습니다** — 문제는 법무부 공개 자료에서 각자 준비해
  `EVAL_DATA` 경로로 지정합니다. 정답표(`data/_ans_12_1_40.json`)만 예시로 남겨 둡니다.
- 온도 등 생성 파라미터는 기본값이며, 실행 시점에 따라 편차가 있을 수 있습니다.

---

## 방법 (상세 공개)

| 문서 | 내용 |
|---|---|
| [SEARCH_ENGINE_DESIGN.md](./SEARCH_ENGINE_DESIGN.md) | 검색엔진 설계 — 포트 구성, 컬렉션, `search_api.py` 파이프라인, 옵션, 하네스 규칙 |
| [RAG_EMBEDDING_METHODS.md](./RAG_EMBEDDING_METHODS.md) | 임베딩 방법과 모델별 소요시간 (재임베딩 절차·정제·그래프 포함) |
| [BENCH_RERANKER_PROFILES.md](./BENCH_RERANKER_PROFILES.md) | 리랭커별 설정 프로파일 (점수 스케일·임계값) |
| [FRONTIER_WRONG_ANALYSIS.md](./FRONTIER_WRONG_ANALYSIS.md) | 상위권 모델 대비 문항별 오답 분석표 |
| [FRONTIER_XLSX_COMPARE_20270102.md](./FRONTIER_XLSX_COMPARE_20270102.md) | 외부 벤치마크 요약 |
| [FRONTIER_COMPARE_TABLE.md](./FRONTIER_COMPARE_TABLE.md) | 프론티어 모델(Claude·Gemini·GPT Astra) 비교표 — 총점·과목별·민법38 |
| [DAYLOG_20270102.md](./DAYLOG_20270102.md) | 2027-01-02 작업 상세 경과 |
| [SUMMARY_20270102_제15회_민법38.md](./SUMMARY_20270102_제15회_민법38.md) | 결과 요약 |

### 모델 응답 원문

| 파일 | 내용 |
|---|---|
| `responses/제15회_민법38_e8bq4_base.json` | 제15회 민법 38문항 · e8bq4 + KURE-Reranker-base · 문항별 판정·이유·최종선택·도구질의 |
| `responses/제15회_민법38_e8bq4_qwen3rr.json` | 제15회 민법 38문항 · e8bq4 + Qwen3-Reranker-4B |
| `responses/제12회_민사36_e8bq4_base.json` | 제12회 36문항 · e8bq4 + KURE-Reranker-base |

- 로그(`logs/*.log`)에서 `scripts/log_to_responses.py`로 뽑았습니다 (판정·이유는 로그 원문 그대로).
- 지문 본문(`Q:`)은 로그 기준 200자까지 잘려 있습니다.

### 데이터·임베딩 비공개 안내

- **임베딩 벡터(Qdrant 컬렉션) · 교재 청크 말뭉치 · 재임베딩 산출물은 공개하지 않습니다.**
  (교재 저작권과 용량 문제)
- 공개하는 것은 **어떻게 만들었는지(방법)** 뿐입니다: 사용 모델·차원·배치 크기·프리픽스·
  컬렉션 구조·처리 속도·소요시간.
- 스크립트(`scripts/`)는 공개하나, 실행하려면 각자 보유한 교재 코퍼스가 필요합니다.

### 실행 방법 (요약)

```
# 1) 임베딩 재계산 (예: qwen3-embedding:8b-q4_K_M → textbook_v5_e8bq4, 4096d)
EMBED_MODEL=qwen3-embedding:8b-q4_K_M python scripts/reembed_qwen3.py textbooks_v5 textbooks_v5_e8bq4

# 2) 검색 API 기동 (컬렉션·임베딩·리랭커를 env 로 고정)
SEARCH_PORT=8058 SEARCH_COLLECTIONS=textbooks_v5_e8bq4 \
SEARCH_EMBED_MODEL=qwen3-embedding:8b-q4_K_M SEARCH_RERANK_URL=http://127.0.0.1:8015/v1/rerank \
SEARCH_AUTOEXPAND=0 python scripts/search_api.py

# 3) 평가 하네스 실행 (1표, 확장 OFF, 그래프 OFF)
EVAL_DATA=... EVAL_ANS=... EVAL_MODEL=agnes-3.1-pro EVAL_COLLS=textbooks_v5_e8bq4 \
SEARCH_URL=http://127.0.0.1:8058/search python scripts/eval_tool_clean_1v.py

# 4) 채점
python score37.py logs/head38_e8bq4_base.log
```

---

## 출처

- **제15회·제12회 변호사시험 문제와 정답**: 법무부 공개 자료 (공공누리 제1유형)
- **외부 LLM 벤치마크 비교 데이터**: GitHub [`NiceTry3675/korean-bar-exam-llm`](https://github.com/NiceTry3675/korean-bar-exam-llm)
  (MIT, `제15회 변호사시험 LLM 풀이.xlsx` — 40개 모델 · 150문항 정답표. 본 저장소의 `FRONTIER_*.md`·`logs/bar15_*.json` 분석은 이 파일을 파싱해 작성)
- **임베딩 모델**: KURE-v3 (Korea University), Qwen3-Embedding (Alibaba Qwen)
- **리랭커**: KURE-Reranker (Korea University), Qwen3-Reranker (Alibaba Qwen)
- **법령 데이터**: 법제처 국가법령정보 공동활용 (open API)
- **풀이 모델**: Agnes-3.1-Pro (오픈웨이트, 내부 게이트웨이)

---

## 프로젝트 라이선스

이 저장소의 코드와 문서는 MIT 라이선스로 배포합니다. 자세한 내용은 [LICENSE.md](./LICENSE.md) 를 참고하세요.
외부 데이터(벤치마크, 법령, 시험 문제)는 각 출처의 라이선스를 따릅니다. [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md)
