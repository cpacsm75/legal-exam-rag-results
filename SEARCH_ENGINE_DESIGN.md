# 검색엔진(RAG) 설계 문서 — 제15회 민사법 스택 (2027-01-01 ~ 02)

## 1. 개요
로컬(Windows 11 · RTX 3080 20GB)에서 **임베딩(검색) → [선택적 확장] → 크로스인코더 리랭킹 → LLM(Agnes-3.1-Pro) 판정** 파이프라인을 운영한다. 외부 API는 LLM 게이트웨이(내부: `http://100.115.25.41:8080`, 모델 `agnes-3.1-pro`)만 사용.

## 2. 구성 요소 및 포트
| 포트 | 프로세스 | 역할 |
|---|---|---|
| 6333 | Qdrant | 벡터 DB (컬렉션 다수) |
| 8010 | llama.cpp(llama-server) | KURE-v3 임베딩 (2048d, Q8_0 GGUF) |
| 8014 | llama.cpp | KURE-Reranker-nano (F16, cross-encoder, `--rerank`) |
| 8015 | `kure_rerank_server.py` (Python313) | KURE-Reranker-base (sentence-transformers CrossEncoder, 1.7B) |
| 8016 | `qwen_rerank_server.py` (Python313, `use_kernels=False`) | Qwen3-Reranker-4B (Qwen3 CausalLM, yes/no 로짓→확률, 8GB fp16) |
| 11434 | Ollama | qwen3-embedding 4b / 4b-q8_0 / 8b-q4_K_M 등 임베딩 |
| 8030/8031 | `search_api.py` | 기본 서비스(search 8080 style HTTP) |
| 8032~8059 | `search_api.py` 인스턴스 | A/B 실험용 (env로 컬렉션·임베딩·리랭커 고정) |

## 3. Qdrant 컬렉션
| 컬렉션 | 내용 | 차원 | 비고 |
|---|---|---|---|
| textbooks_v5 | 민법 교재 청크 32,324 | 2048 | KURE-v3 임베딩(기본, 프롬프트 없음) + 99다19384 판례 청크 이관 1건 |
| textbooks_v5_kurep | 동일 청크 32,325 | 2048 | KURE-v3 + `query: ` / `passage: ` 프롬프트 재임베딩 |
| textbooks_v5_q3 | 동일 청크 32,325 | 2560 | qwen3-embedding:4b (Q4_K_M) |
| textbooks_v5_e4bq8 | 동일 청크 32,325 | 2560 | qwen3-embedding:4b-q8_0 |
| textbooks_v5_e8bq4 | 동일 청크 32,325 | 4096 | qwen3-embedding:8b-q4_K_M |
| pyojun_panrye(+_q3) | 표준판례 1,093 | 2048/2560 | 별도 평가용 |
| statutes_kr_all | 법령 220,503 | - | 조문 라우팅·law_search용 |
| precedents_v2 | 판례 694,581 | - | 대규모 판례 |
| dt_textbooks | 교재 지식그래프: 엔티티 23,388 + 관계 49,224 | 2048 | (정제 후 23,019/46,706) |
| dt_textbooks_e8bq4 | 정제된 그래프 재임베딩(예정/진행) | 4096 | qwen3-8b-q4 |

## 4. 검색 API 파이프라인 (`scripts/search_api.py`)
1. 요청: `POST /search {query, top_k, collections, graph, expand, llm_rerank, rerank, min_rerank}`
2. **질의 임베딩**: `SEARCH_EMBED_URL`/`SEARCH_EMBED_MODEL`(기본 llama 8010 KURE-v3), `SEARCH_QUERY_PREFIX`(kurep는 `query: `)
3. **벡터 검색**: 컬렉션별 top 후보 확보(후보군 ~40), 중복 제거·병합
4. **크로스인코더 리랭크**: `SEARCH_RERANK_URL`
   - nano 8014 / base 8015 (로짓 스케일)
   - Qwen3-Reranker-4B 8016 (확률 0~1) → `SEARCH_RERANK_LOGIT=1`로 log-odds 변환(정렬 불변, 임계값 정합)
   - `SEARCH_AUTOEXPAND_TH`(기본 2.0) — 저신뢰 시 자동 질의확장 (실험은 `SEARCH_AUTOEXPAND=0`으로 고정)
5. 옵션(평가에선 전부 OFF): `graph`(지식그래프 컨텍스트), `expand`(LLM 질의확장), `llm_rerank`(LLM 리스트와이즈 리랭크), `law_route`(질의 속 법령명+제N조 → 법제처 조문 라우팅, 기본 ON)
6. 응답: `hits[{score, rerank_score, collection, text,...}], query, expanded, took_ms, graph, auto_expanded, law_route`
7. 기타: 쿼리 캐시(정규화 키, FIFO 1024), `/stats`, `/health`

## 5. 평가 하네스 (`scripts/eval_tool_clean_1v.py`)
- LLM에게 **툴** 제공: `search`(POST SEARCH_URL, top_k=4), `law_search`(법제처 MCP), LAWFORCE(조문 인용 자동 조회)
- 판정 절차: 지문별 O/X 판단 → 콤보 결합(COMBO-MATCH, 미스 시 COMBO-FORCED·AMBIG-VOTE 2+1·NOCAND-FORCED 등 규칙)
- 옵션: `EVAL_HALLU=1`(인용문·사건번호 실재성 검증), `EVAL_NORAG=1`(도구 없음 비교), `EVAL_LIST`(문항 지정)
- 실행 조건(이번 비교): Agnes 1표·medium, 확장 OFF, graph OFF, `EVAL_COLLS` 지정 컬렉션
- 소요: **문항당 ~1.3분(38문항 실측 49분)**, 9문항 세트 ~1.5~1.9분/문

## 6. 리랭커 프로파일 (필수 규칙)
- `BENCH_RERANKER_PROFILES.md` 참조: 리랭커별 스케일(로짓 vs 확률) → `SEARCH_RERANK_LOGIT`·`SEARCH_AUTOEXPAND_TH` 세트로 맞춤.
- 리랭커 서버는 Python313(torch)으로 기동, Qwen3-Reranker 서버는 `use_kernels=False`.

## 7. 실험 설계 원칙
- 변수 하나씩(임베딩 or 리랭커), 같은 15문항(민법 9 + 민소 6) 선택셋·민법 38문항 전체로 A/B
- 확장·그래프·llm_rerank는 OFF 기준선; 켠 조건은 별도 비교
- 실패 사례(노이즈): 문9·19·22 등 판정 변동 문항 다수 → ±1문항 차이는 운으로 해석
