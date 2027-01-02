#!/bin/bash
# e8bq4(8b-q4_K_M) 임베딩으로 리랭커 비교: base(8015) vs Qwen3-Reranker-4B(8016) — 민법 38문항
set -u
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
PYW="C:/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY=local
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_MODEL="agnes-3.1-pro"
export EVAL_LIST="1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,46,47,51"
unset EVAL_REASONING EVAL_VOTE21 EVAL_PAR EVAL_ROUNDS EVAL_HALLU EVAL_NORAG
COL="textbooks_v5_e8bq4"; EMB="qwen3-embedding:8b-q4_K_M"

# 대기: e8bq4 9문항(qwenrr) 평가 완료
for i in $(seq 1 300); do grep -aq 'ANSWER ACCURACY' logs/emb_e8bq4.log 2>/dev/null && break; sleep 15; done
echo "E8BQ4_9_DONE $(date +%H:%M:%S)"

for p in 8015 8016; do printf "%s:%s " $p "$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:$p/health)"; done; echo

start_inst() { # $1 port, $2 extra ps env
  powershell -NoProfile -Command "\$env:SEARCH_PORT='$1'; \$env:SEARCH_COLLECTIONS='$COL'; \$env:SEARCH_AUTOEXPAND='0'; \$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='$EMB'; $2 Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
  for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:$1/health >/dev/null && break; sleep 2; done
}

# 1) e8bq4 + base
start_inst 8058 "\$env:SEARCH_RERANK_URL='http://127.0.0.1:8015/v1/rerank';"
EVAL_COLLS="$COL" SEARCH_URL="http://127.0.0.1:8058/search" timeout 18000 "$PY" -u scripts/eval_tool_clean_1v.py > logs/head38_e8bq4_base.log 2>&1
echo "e8bq4+base 38 rc=$? $(date +%H:%M:%S)"

# 2) e8bq4 + Qwen3-Reranker-4B
start_inst 8059 "\$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank'; \$env:SEARCH_RERANK_LOGIT='1';"
EVAL_COLLS="$COL" SEARCH_URL="http://127.0.0.1:8059/search" timeout 18000 "$PY" -u scripts/eval_tool_clean_1v.py > logs/head38_e8bq4_qwenrr.log 2>&1
echo "e8bq4+qwenrr 38 rc=$? $(date +%H:%M:%S)"
echo HEAD38_E8BQ4_DONE $(date +%H:%M:%S)
