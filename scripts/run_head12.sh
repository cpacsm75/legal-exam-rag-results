#!/bin/bash
# 그래프 주입 테스트 종료 후 → 최고 조합(e8bq4 + KURE-Reranker-base)으로 제12회 36문항(1~35,37) 재평가
set -u
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY=local
export EVAL_MODEL="agnes-3.1-pro"
export EVAL_LIST="1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,37"
unset EVAL_REASONING EVAL_VOTE21 EVAL_PAR EVAL_ROUNDS EVAL_HALLU EVAL_NORAG EVAL_GRAPH

# 그래프 주입 테스트 완료 대기
for i in $(seq 1 300); do grep -aq 'ANSWER ACCURACY' logs/graph_wrong6.log 2>/dev/null && break; sleep 20; done
echo "GRAPH6_DONE_SEEN $(date +%H:%M:%S)"

# 8058 (e8bq4 + base) 확인
h=$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:8058/health)
if [ "$h" != "200" ]; then
  powershell -NoProfile -Command "\$env:SEARCH_PORT='8058'; \$env:SEARCH_COLLECTIONS='textbooks_v5_e8bq4'; \$env:SEARCH_AUTOEXPAND='0'; \$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='qwen3-embedding:8b-q4_K_M'; \$env:SEARCH_RERANK_URL='http://127.0.0.1:8015/v1/rerank'; Start-Process -FilePath 'C:/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
  for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:8058/health >/dev/null && break; sleep 2; done
fi
echo "8058=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8058/health)"

EVAL_DATA="D:/rag-db/_exam_12_clean.json" EVAL_ANS="D:/rag-db/_ans_12_1_40.json" \
EVAL_COLLS="textbooks_v5_e8bq4" SEARCH_URL="http://127.0.0.1:8058/search" \
timeout 14400 "$PY" -u scripts/eval_tool_clean_1v.py > logs/head12_e8bq4_base.log 2>&1
echo "HEAD12 rc=$? $(date +%H:%M:%S)"
echo HEAD12_DONE $(date +%H:%M:%S)
