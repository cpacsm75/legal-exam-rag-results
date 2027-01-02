# 벤치 프로토콜 — 리랭커별 설정 원칙 (2027-01-02)

리랭커를 바꾸면 점수 스케일이 달라지므로 **리랭커별 설정 프로파일을 명시하고 그 조건으로만 벤치를 돌린다**.

| 리랭커 | 서버 | 출력 스케일 | 검색 API env | autoexpand TH |
|---|---|---|---|---|
| KURE-Reranker-nano | :8014 (llama.cpp) | raw (로그릿; 보통 1~6, 음수 가능) | (기본) | 2.0 |
| KURE-Reranker-base | :8015 (kure_rerank_server.py) | raw (로그릿; -수~7) | (기본) | 2.0 |
| Qwen3-Reranker-4B | :8016 (qwen_rerank_server.py, Python313) | 확률(0~1) | `SEARCH_RERANK_LOGIT=1` → log(p/(1-p)) 변환 | 2.0 (로짓 환산 ≈ p≥0.88 이하일 때 확장) |

## 원칙
1. 리랭커 교체 시: `SEARCH_RERANK_URL` + 스케일 env(`SEARCH_RERANK_LOGIT`) + `SEARCH_AUTOEXPAND_TH`를 **세트로** 맞춘다.
2. 벤치/비교 실행은 리랭커별 프로파일로 통일고정 — 확장 on/off 여부(`SEARCH_AUTOEXPAND`)도 명시.
3. 리랭커 서버 기동 인터프리터: torch/sentence-transformers 필요 → **Python313** (`C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe`). hermes python은 torch 없음.
4. `qwen_rerank_server.py`는 transformers 5.x 커널(liger-kernels/triton) 자동 로드를 피하려 `use_kernels=False`로 로드.
5. 값 확인 예: `qwen3-reranker` 확률 0.9986 → logit ≈6.56, 0.8587 → 1.80, 0.0002 → -8.5.

## 주의
- 실행 중에 체인 스크립트를 편집하지 말 것(bash가 중간부터 읽어 문법 오류로 죽음). 수정은 중지 후 재기동.
- 각 실험 로그: `logs/noexp_*`(확장 off), `logs/exp_*`(확장 on), `logs/emb_*`(임베딩 변형), `logs/full51_*`(51문항).
