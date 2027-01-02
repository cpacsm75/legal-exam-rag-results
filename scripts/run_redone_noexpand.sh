#!/bin/bash
# autoexpand OFF(SEARCH_AUTOEXPAND=0) 고정, 5조합 재측정 (Agnes 오답 15문항, 1표 medium)
# 1 q3+nano(8014) · 2 q3+base(8015) · 3 kurep+base(8015) · 4 kurep+Qwen3RR(8016) · 5 q3+Qwen3RR(8016)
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

start_inst() {  # $1=port $2=collections $3=extra PS env assignments
  powershell -NoProfile -Command "\$env:SEARCH_PORT='$1'; \$env:SEARCH_COLLECTIONS='$2'; \$env:SEARCH_AUTOEXPAND='0'; $3 Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
  for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:$1/health >/dev/null && break; sleep 2; done
  echo "port $1 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:$1/health)"
}

Q3ENV="\$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='qwen3-embedding:4b';"
KUPENV="\$env:SEARCH_QUERY_PREFIX='query: ';"

# 1) q3 + nano (8014 default)
start_inst 8032 textbooks_v5_q3 "$Q3ENV"
EVAL_COLLS="textbooks_v5_q3" SEARCH_URL="http://127.0.0.1:8032/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/noexp_q3_nano.log 2>&1
echo "1 q3+nano DONE $? $(date +%H:%M:%S)"

# 2) q3 + base(8015)
start_inst 8036 textbooks_v5_q3 "$Q3ENV \$env:SEARCH_RERANK_URL='http://127.0.0.1:8015/v1/rerank';"
EVAL_COLLS="textbooks_v5_q3" SEARCH_URL="http://127.0.0.1:8036/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/noexp_q3_base.log 2>&1
echo "2 q3+base DONE $? $(date +%H:%M:%S)"

# 3) kurep + base(8015)
start_inst 8033 textbooks_v5_kurep "$KUPENV \$env:SEARCH_RERANK_URL='http://127.0.0.1:8015/v1/rerank';"
EVAL_COLLS="textbooks_v5_kurep" SEARCH_URL="http://127.0.0.1:8033/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/noexp_kurep_base.log 2>&1
echo "3 kurep+base DONE $? $(date +%H:%M:%S)"

# 4) VRAM 정리 후 Qwen3-Reranker-4B(8016) 적재
powershell -NoProfile -Command "Get-NetTCPConnection -State Listen -LocalPort 8015 -ErrorAction SilentlyContinue | Select -Expand OwningProcess -Unique | ForEach-Object { (Get-Process -Id \$_ -ErrorAction SilentlyContinue).Kill() }"
ollama stop qwen3-embedding:4b >/dev/null 2>&1
sleep 2
powershell -NoProfile -Command "Start-Process -FilePath 'C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\qwen_rerank_server.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 90); do curl -s -m 3 http://127.0.0.1:8016/health >/dev/null && break; sleep 5; done
echo "8016 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8016/health) $(date +%H:%M:%S)"

# 4) kurep + Qwen3-Reranker-4B
start_inst 8034 textbooks_v5_kurep "$KUPENV \$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank';"
EVAL_COLLS="textbooks_v5_kurep" SEARCH_URL="http://127.0.0.1:8034/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/noexp_kurep_qwenrr.log 2>&1
echo "4 kurep+qwenrr DONE $? $(date +%H:%M:%S)"

# 5) q3 + Qwen3-Reranker-4B
start_inst 8035 textbooks_v5_q3 "$Q3ENV \$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank';"
EVAL_COLLS="textbooks_v5_q3" SEARCH_URL="http://127.0.0.1:8035/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/noexp_q3_qwenrr.log 2>&1
echo "5 q3+qwenrr DONE $? $(date +%H:%M:%S)"

echo ALL_REDONE_DONE $(date +%H:%M:%S)
