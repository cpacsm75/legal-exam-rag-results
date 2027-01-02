# 제3자 고지 (THIRD_PARTY_NOTICES)

이 저장소는 다음 외부 자료·소프트웨어를 참고하거나 사용합니다. 각 출처의 라이선스를 따릅니다.

## 데이터

| 자료 | 출처 | 라이선스 / 비고 |
|---|---|---|
| 제15회 변호사시험 문제·정답 | 법무부 공개 자료 | 공공누리 제1유형 |
| 제12회 변호사시험 문제·정답 | 법무부 공개 자료 | 공공누리 제1유형 |
| 외부 LLM 벤치마크 정답표 (제15회, 40개 모델) | GitHub [NiceTry3675/korean-bar-exam-llm](https://github.com/NiceTry3675/korean-bar-exam-llm) | MIT. `제15회 변호사시험 LLM 풀이.xlsx` 를 파싱해 비교 분석에 사용 (`logs/bar15_xlsx_bench.json`, `logs/bar15_wrong_matrix.json`). 원 저장소는 자체적으로 [hehee9/2026-CSAT](https://github.com/hehee9/2026-CSAT) 대시보드·동기화 코드를 기반으로 함 |
| 법령 데이터 | 법제처 국가법령정보 공동활용 | 공공누리 |

## 모델

| 모델 | 출처 | 비고 |
|---|---|---|
| KURE-v3 (임베딩) | 고려대학교 | 오픈웨이트 |
| KURE-Reranker-base / nano | 고려대학교 | 오픈웨이트 |
| Qwen3-Embedding (4B·8B) | Alibaba Qwen | 오픈웨이트 (Apache-2.0 계열) |
| Qwen3-Reranker-4B | Alibaba Qwen | 오픈웨이트 |
| Agnes-3.1-Pro | 내부 게이트웨이 | 오픈웨이트 풀이 모델 |

## 소프트웨어

Qdrant, Ollama, llama.cpp, PyTorch, sentence-transformers, transformers 등 각 프로젝트의 라이선스를 따릅니다.
