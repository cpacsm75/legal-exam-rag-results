#!/bin/bash
# 추가 조합: qwen3-4b 임베딩(q3) + KURE-Reranker-base(8015) 로 Agnes 오답 15문항 측정
set -u
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
PYW="C:/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"

powershell -NoProfile -Command "\$env:SEARCH_PORT='8036'; \$env:SEARCH_COLLECTIONS='textbooks_v5_q3'; \$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='qwen3-embedding:4b'; \$env:SEARCH_RERANK_URL='http://127.0.0.1:8015/v1/rerank'; Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:8036/health >/dev/null && break; sleep 2; done
echo "8036 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8036/health) $(date +%H:%M:%S)"

export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY=local
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_MODEL="agnes-3.1-pro"
export EVAL_LIST="3,8,9,15,19,22,26,29,30,36,40,41,43,44,49"
export EVAL_COLLS="textbooks_v5_q3"
export SEARCH_URL="http://127.0.0.1:8036/search"
unset EVAL_REASONING EVAL_VOTE21 EVAL_PAR EVAL_ROUNDS EVAL_HALLU EVAL_NORAG
timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/eval_agnes_15_wrong15_q3_base.log 2>&1
echo "q3+base DONE exit=$? $(date +%H:%M:%S)"
