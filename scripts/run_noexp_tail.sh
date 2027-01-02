#!/bin/bash
# (재개) 4번(kurep+Qwen3-Reranker-4B) 재실행 -> 5번(q3+Qwen3-Reranker-4B) 실행. 확장 OFF. logit 스케일.
set -u
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
PYW="C:/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY=local
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_MODEL="agnes-3.1-pro"
export EVAL_LIST="3,8,9,15,19,22,26,29,30,36,40,41,43,44,49"
unset EVAL_REASONING EVAL_VOTE21 EVAL_PAR EVAL_ROUNDS EVAL_HALLU EVAL_NORAG

# 기존 8034/8035 정리
powershell -NoProfile -Command "foreach(\$p in 8034,8035){ Get-NetTCPConnection -State Listen -LocalPort \$p -ErrorAction SilentlyContinue | Select -Expand OwningProcess -Unique | ForEach-Object { (Get-Process -Id \$_ -ErrorAction SilentlyContinue).Kill() } }"
sleep 1

start_inst() {  # $1=port $2=collections $3=ps env extra
  powershell -NoProfile -Command "\$env:SEARCH_PORT='$1'; \$env:SEARCH_COLLECTIONS='$2'; \$env:SEARCH_AUTOEXPAND='0'; $3 Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
  for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:$1/health >/dev/null && break; sleep 2; done
  echo "port $1 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:$1/health)"
}
Q3ENV="\$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='qwen3-embedding:4b';"
KUPENV="\$env:SEARCH_QUERY_PREFIX='query: ';"
RRLOGIT="\$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank'; \$env:SEARCH_RERANK_LOGIT='1';"

# 4) kurep + Qwen3-Reranker-4B
start_inst 8034 textbooks_v5_kurep "$KUPENV $RRLOGIT"
EVAL_COLLS="textbooks_v5_kurep" SEARCH_URL="http://127.0.0.1:8034/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/noexp_kurep_qwenrr2.log 2>&1
echo "4 kurep+qwenrr(re) DONE $? $(date +%H:%M:%S)"

# 5) q3 + Qwen3-Reranker-4B
start_inst 8035 textbooks_v5_q3 "$Q3ENV $RRLOGIT"
EVAL_COLLS="textbooks_v5_q3" SEARCH_URL="http://127.0.0.1:8035/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/noexp_q3_qwenrr.log 2>&1
echo "5 q3+qwenrr DONE $? $(date +%H:%M:%S)"

echo NOEXP_TAIL_DONE $(date +%H:%M:%S)
