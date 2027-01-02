#!/bin/bash
# e8bq4 인덱스 + KURE-Reranker-base(8015) 민법 9문항 (nano 생략)
set -u
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
PYW="C:/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY=local
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_MODEL="agnes-3.1-pro"
export EVAL_LIST="3,8,9,15,19,22,26,29,30"
unset EVAL_REASONING EVAL_VOTE21 EVAL_PAR EVAL_ROUNDS EVAL_HALLU EVAL_NORAG
COL="textbooks_v5_e8bq4"; EMB="qwen3-embedding:8b-q4_K_M"

for i in $(seq 1 600); do grep -aq 'ANSWER ACCURACY' logs/emb_e8bq4.log 2>/dev/null && break; sleep 20; done
echo "E8BQ4_QWENRR_DONE $(date +%H:%M:%S)"

# 8016 내림 (VRAM)
powershell -NoProfile -Command "Get-NetTCPConnection -State Listen -LocalPort 8016 -ErrorAction SilentlyContinue | Select -Expand OwningProcess -Unique | ForEach-Object { (Get-Process -Id \$_ -ErrorAction SilentlyContinue).Kill() }"

h=$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:8015/health)
if [ "$h" != "200" ]; then
powershell -NoProfile -Command "Start-Process -FilePath 'C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\kure_rerank_server.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 60); do curl -s -m 3 http://127.0.0.1:8015/health >/dev/null && break; sleep 3; done
fi

powershell -NoProfile -Command "\$env:SEARCH_PORT='8058'; \$env:SEARCH_COLLECTIONS='$COL'; \$env:SEARCH_AUTOEXPAND='0'; \$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='$EMB'; \$env:SEARCH_RERANK_URL='http://127.0.0.1:8015/v1/rerank'; Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:8058/health >/dev/null && break; sleep 2; done
EVAL_COLLS="$COL" SEARCH_URL="http://127.0.0.1:8058/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/emb_e8bq4_base.log 2>&1
echo "e8bq4+base rc=$? $(date +%H:%M:%S)"

# 8016 재기동
powershell -NoProfile -Command "Start-Process -FilePath 'C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\qwen_rerank_server.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 60); do curl -s -m 3 http://127.0.0.1:8016/health >/dev/null && break; sleep 5; done
echo "8016 rehealth=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8016/health)"
echo E8BQ4_BASE_DONE $(date +%H:%M:%S)
