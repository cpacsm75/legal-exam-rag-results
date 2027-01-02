# RAG 임베딩 방법 및 소요시간 — 제15회 민사법 스택 (2027-01-02)

## 1. 방법 (재임베딩 파이프라인)
- **소스 보존 재임베딩**: 기존 `textbooks_v5`(32,324 청크 + 판례 청크 1개 = 32,325)·`pyojun_panrye`(1,093)의 **같은 포인트 id·payload(text·doc_id·offset 등)를 유지**하고 벡터만 새 모델로 다시 계산해 새 컬렉션 생성
- 스크립트: `scripts/reembed_qwen3.py <SRC> <DST> [--batch 32]`, 모델은 env `EMBED_MODEL=...`(기본 `qwen3-embedding:4b`)
   - Qdrant scroll(with_payload) → Ollama `/api/embed`(모델별 배치 32, truncate=true) → Qdrant upsert(PUT .../points?wait=true)
- 차원은 첫 문장 임베딩으로 확인해 컬렉션 자동 생성(2560=4B, 4096=8B)
- KURE-v3 프롬프트 인덱스(`textbooks_v5_kurep`)는 `reembed_kure_prefixed.py`로 `passage: `(문서)/`query: `(질의) 프리픽스 적용
- 평가로 채택되지 않은 컬렉션은 그대로 남겨 두고 A/B에만 사용

## 2. 모델별 스펙·실측 소요시간
| 모델(Ollama/llama.cpp) | 크기 | 차원 | 32,325청크 소요 | 처리량 | 비고 |
|---|---|---|---|---|---|
| KURE-v3 (llama.cpp, Q8_0 GGUF, 8010) | ~1.1B | 2048 | **891초 (14.9분)** | 36.3/s | 프롬프트 `query:/passage:` 적용(kurep) |
| qwen3-embedding:4b (Q4_K_M) | 2.5GB | 2560 | **1,575초 (26.3분)** | 20.5/s | `textbooks_v5_q3` |
| qwen3-embedding:4b-q8_0 | 4.3GB | 2560 | **1,576초 (26.3분)** | 20.5/s | `textbooks_v5_e4bq8` — Q4와 속도 동일 |
| qwen3-embedding:4b-fp16 | 8.0GB | 2560 | (중단) | ~20/s 추정 | 테스트 생략 |
| qwen3-embedding:8b-q4_K_M | 4.7GB | 4096 | **2,589초 (43.2분)** | 12.5/s | `textbooks_v5_e8bq4` — 4B의 약 0.6배 속도 |
| qwen3-embedding:8b-q8_0 | 8.0GB | 4096 | (미실시) | — | pull만 완료 |
| (참고) pyojun 1,093청크 | — | — | qwen4b 127초(8.6/s) · 8b-q4 139초(5.5/s) | — | — |

- **양자화(Q4→Q8)는 임베딩 속도에 영향 없음**(실측 동일 20.5/s). 감속은 모델 크기에서만(8B ≈ 4B의 0.6배)
- 질의 임베딩 1회는 수십ms 수준 → 평가 속도(문항당 ~1.3분)에 영향 미미

## 3. 지식그래프 재임베딩 (`reembed_graph_q3.py`)
- 원본 `dt_textbooks`: 엔티티 23,388 + 관계 49,224 (KURE-v3 2048d)
- 정제(LLM 없음, 규칙 기반) — 엔티티 23,019 (−369 메타: 출판·저자·교수 등), 관계 46,706 (−2,510 고아), 술어 정규화(첫 키워드)
- 재임베딩 모델: qwen3-embedding:8b-q4_K_M(4096d) → `dt_textbooks_e8bq4`
  - 실측 속도 엔티티 ~6~10/s · 관계 ~22/s → 전체 60~90분
- 텍스트 규칙: 엔티티 `name+"\n"+text`, 관계 `keywords+"\n"+src+"\n"+tgt+"\n"+text`

## 4. 참고: 임베딩 비교 점수 (민법 9문항 선택셋, 확장 OFF, Agnes 1표)
| 임베딩 | KURE-Reranker-base | Qwen3-Reranker-4B |
|---|---|---|
| KURE-v3 + 프롬프트(kurep) | 7/9 | 8/9 |
| qwen3-embedding:4b (Q4_K_M) | 9/9 | 7/9 |
| qwen3-embedding:4b-q8_0 | 8/9 | 6/9 |
| qwen3-embedding:8b-q4_K_M | — (38문항 35/38 실측) | 8/9 |

*민법 38문항 전체 실측: `textbooks_v5_e8bq4` + KURE-Reranker-base = **35/38 (92.1%)** — 오답 문10·문19·문35.*
