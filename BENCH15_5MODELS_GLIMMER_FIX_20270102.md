# 제15회 민사법 1~3 · 5모델 비교 벤치 + Glimmer 1~51 + 검색API 개선 (2027-01-02)

## 1) 5모델 벤치 — 제15회 1~3, xhigh, 1표(다수결 없음), expand/llm_rerank off

| 모델 (basalt preset) | 문1 | 문2 | 문3 | 점수 | 소요 |
|---|---|---|---|---|---|
| Agnes-3.1-Pro (`basalt_agnes.json`) | ✓ ③ | ✓ ⑤ | ✗ ② | **2/3** | 6분 30초 |
| Muse Glimmer 1.5 30B MXFP8 (`basalt_museglimmer8.json`) | ✓ ③ | ✓ ⑤ | ✗ ② | **2/3** | **5분 19초** |
| Mistral-5-Nano-Preview MXFP4 (`basalt_mistral5.json`) | ✗ ⑤ | ✓ ⑤ | ✗ ② | 1/3 | **3분 00초** |
| Qwen3.8-Flash-Next UD-Q6_K_XL (`basalt_q6.json`) | ✓ ③ | ✗ ④ | ✗ ② | 1/3 | 5분 56초 |
| deepseek-v41-flash-1214 (`basalt_ds1214.json`, IQ2_XXS) | ✗ ⑤ | ✗ ① | **✓ ⑤** | 1/3 | 8분 02초 |

- 문3(ㄹ 판례 방향)은 deepseek만 적중. 문1은 mistral·deepseek이 ㄹ을 O로 봐 ⑤(오답).
- 문2는 초기 지문 판정이 모델마다 달랐으나 AMBIG 재판정이 ⑤로 수렴(agnes/glimmer/mistral).
- Glimmer는 2+1(문1만)에서도 ㄹ이 `SPLIT X/O → 3차 O` → ⑤ (1표와 동일, 다수결로 회복 안 됨).
- Gemma 4 31B는 서버(rtx5080 100.97.34.64) offline(2일 전) → 제외(사용자 지시).

### 로그 분석 (문장 판정·검색 패턴)

- 문3 ㄹ은 4개 모델이 동일하게 `X`(정답은 `O`) — 교재 `textbooks_v5`에 해당 판례 청크 **0건**(‘제35조’+‘간접’+‘손해’ 스캔).
- 모델이 인용한 `2004다24314`은 법제처 `search_precedent(case_no)` 총건수 0 → **실재하지 않는 번호**. 실제 판례는 **대법원 1999. 7. 27. 선고 99다19384 판결**(`pyojun_panrye` 컬렉션 point 30에 존재).

| Glimmer 1~51 | 값 |
|---|---|
| search 호출 | 660 / 51문 (평균 12.9, 중앙 8, 최대 36) |
| 유니크 쿼리 | 455 (중복 31%), 평균 길이 29자 |
| `제○조` 포함 / 판례번호 / law_search | 31 / 2 / 13 |
| top rerank 재생(455쿼리) | 중앙 2.85, p10 1.91, 최저 -0.86, top<2 11% |
| 정답 문항 vs 오답 문항 top평균 | 2.78 vs 2.71 / low<2 15.1% vs 11.9% → **검색품질과 정답 무상관** |

## 2) Glimmer 1.5 MXFP8 제15회 1~51 (xhigh·1표·EVAL_HALLU=1)

**28/51 (54.9%)** — 70분. 민법 21/38(55.3%), 민소법 7/13(53.8%).
오답 23: 3·9·10·11·13·15·17·18·19·20·22·23·27·29·30·35·39·40·41·42·44·46·49.

참고: Agnes 1표 medium 36/51(70.6%), Gemma 1표 35/51(68.6%).
문40 `pick None`(one_false에서 X 후보 0 → 1표 하네스는 선택 없이 오답 처리).

## 3) 하네스 패치 — 환각 검증 (`EVAL_HALLU=1`)

- `_ask_stmt_once`가 검색 문맥(`ctx`)과 `인용:` 줄(`cite`)을 반환.
- `hallu_check`: ① 따옴표 인용문(8자↑)을 공백 무시 substring으로 문맥 대조 ② 판례번호는 문맥에 없으면 법제처 MCP `search_precedent(case_no)`로 실재성 확인. 실패 시 `HALLU-FLAG` → **1회 재질의** → `HALLU-REASK … CLEAR/STILL`.
- Glimmer 1~51 실행 중 발동 2건(동일 지문): `quote:적어도 기록에 현출되어 있는 자료로` → 재질의 → `STILL`, 판정 유지(X).

## 4) 검색 API 개선 (`C:/Users/cpacs/scripts/search_api.py`, 8030/8031)

| 기능 | 내용 |
|---|---|
| 쿼리 캐시 | 요청 JSON 정규화 키, 1024 FIFO, 히트 시 `cached:true` |
| `/stats` | `cache_hits/misses/hit_rate/saved_ms/cache_size/norm_cache_size` |
| 근사 캐시 | 공백·문장부호 제거·소문자 정규화 키 → `cached:"norm"` |
| 저신뢰 자동 확장 | top rerank < 2.0(env `SEARCH_AUTOEXPAND_TH`) & expand 미요청 → 내부 1회 확장 재검색 후 최고점 채택(`auto_expanded`) |
| 조문 인용 라우팅 | 질의 `제N조` 추출(법령명 있으면 `get_article` 정확 조회; 없으면 `search_situation` 의미검색) → `law_mcp` 히트 상위 삽입(`law_route`) |
| LLM 모델 fallback | `_llm_chat`이 `/v1/models`의 loaded id를 우선 사용(모델 전환 중에도 확장·리랭크 LLM 동작) |

버그 수정: 자기호출 헤더에 lexical 루프 변수(tuple)가 shadow → env 직접 조회 / 조문 정규식 `{2,20}`→`{1,20}`("민법" 매칭) / 법령명 없는 `제N조`는 임의 법령을 채택하지 않고 의미검색으로 완화.

## 5) 커버리지 보강 — 문3 ㄹ (99다19384)

- `pyojun_panrye` point 30(법인의 불법행위능력 (3), 대법원 1999.7.27. 선고 99다19384)을 `textbooks_v5`로 이관(임베딩 KURE-v3 2048d, uuid point `7dec966f-…`, offset 900030 정수).
- Glimmer 문3 재실행: `[ㄹ] O — "판례는 … 간접손해는 제35조 손해에 포함되지 않는다"` → `FINAL {ㄱO ㄴO ㄷO ㄹO}` → **⑤ 적중** (0/4 → 1/1).
- 함정: payload offset은 정수여야 eval의 offset 범위 조회가 동작(string이면 0건), 검색 API 캐시에 옛 히트가 남으므로 재기동 필요.

## 6) 재현 파일

- 로그: `logs/eval_bench_15_1_3_{agnes,glimmer8,mistral5,qwenfnq6,deepseek}.log`, `logs/eval_bench_15_1_3_mistral5_v21.log`, `logs/eval_glimmer8_15_1_51_hallu.log`, `logs/eval_glimmer8_15_3_after_coverage{,2,3}.log`, `logs/_analysis_glimmer15_replay.json`
- 스크립트: `scripts/run_bench15_1_3_models.sh`, `run_bench15_1_3_deepseek.sh`, `run_bench15_mistral5_v21.sh`, `run_glimmer8_exam15.sh`, `after_bench_restart_cache.sh`, `analyze_glimmer15.py`, `ab_pyojun_collection.py`
- 하네스: `scripts/eval_tool_clean_1v.py`(+`EVAL_HALLU`, `EVAL_COLLS`)
- 기타: `C:/Users/cpacs/scripts/{search_api.py, verify_search_patch.py, add_pyojun_chunk_to_v5.py}` (로컬 경로)

## 7) A/B 결과: `pyojun_panrye` 컬렉션 추가 — **효과 0 (미채택)**

글리머 1~51 로그의 유니크 검색 쿼리 120개 표본을 `textbooks_v5`만 vs `textbooks_v5+pyojun_panrye` 두 조건으로 재생 (`logs/_ab_pyojun_replay.json`):

| 지표 | v5 only | v5 + pyojun_panrye |
|---|---|---|
| top-4 교재 히트 | 480 | 480 |
| **pyojun 히트 (top-4 내)** | — | **0 / 120쿼리** |
| top1이 pyojun으로 바뀐 쿼리 | — | 0 |

→ **컬렉션을 통째로 추가해도 top-4에 판례가 한 번도 못 들어옴**(컬렉션별 rerank 후 전역 정렬에서 교재 히트에 밀림). 교재 히트 밀림 피해도 없지만 이득도 0 → 채택하지 않고, ②의 "청크 이관" 방식(문3 99다19384 → v5)만 유지한다.
