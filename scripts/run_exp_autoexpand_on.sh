#!/bin/bash
# noexp 5조합 완료 후 → autoexpand ON 상태로 5조합 재측정 (q3+nano 는 1단계 때 완료되어 재사용)
# 대상: q3+base(8046) · kurep+base(8043) → (8016 적재) kurep+qwenrr(8044) · q3+qwenrr(8045)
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

# noexp 마지막(q3+qwenrr) 완료 대기
L=logs/noexp_q3_qwenrr.log
for i in $(seq 1 240); do grep -aq 'ANSWER ACCURACY' "$L" 2>/dev/null && break; sleep 20; done
echo "NOEXP_ALL_DONE $(date +%H:%M:%S)"

start_inst() {  # $1=port $2=collections $3=PS env extra
  powershell -NoProfile -Command "\$env:SEARCH_PORT='$1'; \$env:SEARCH_COLLECTIONS='$2'; Remove-Item Env:SEARCH_AUTOEXPAND -ErrorAction SilentlyContinue; $3 Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
  for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:$1/health >/dev/null && break; sleep 2; done
  echo "port $1 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:$1/health)"
}
Q3ENV="\$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='qwen3-embedding:4b';"
KUPENV="\$env:SEARCH_QUERY_PREFIX='query: ';"

# 상태 정리: Qwen3-Reranker(8016) 내리고 base(8015) 다시 올림
powershell -NoProfile -Command "Get-NetTCPConnection -State Listen -LocalPort 8016 -ErrorAction SilentlyContinue | Select -Expand OwningProcess -Unique | ForEach-Object { (Get-Process -Id \$_ -ErrorAction SilentlyContinue).Kill() }"
sleep 2
powershell -NoProfile -Command "Start-Process -FilePath 'C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\kure_rerank_server.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 60); do curl -s -m 3 http://127.0.0.1:8015/health >/dev/null && break; sleep 5; done
echo "8015 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8015/health) $(date +%H:%M:%S)"

# 1) q3 + base (autoexpand ON)
start_inst 8046 textbooks_v5_q3 "$Q3ENV \$env:SEARCH_RERANK_URL='http://127.0.0.1:8015/v1/rerank';"
EVAL_COLLS="textbooks_v5_q3" SEARCH_URL="http://127.0.0.1:8046/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/exp_q3_base.log 2>&1
echo "exp q3+base DONE $? $(date +%H:%M:%S)"

# 2) kurep + base (autoexpand ON)
start_inst 8043 textbooks_v5_kurep "$KUPENV \$env:SEARCH_RERANK_URL='http://127.0.0.1:8015/v1/rerank';"
EVAL_COLLS="textbooks_v5_kurep" SEARCH_URL="http://127.0.0.1:8043/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/exp_kurep_base.log 2>&1
echo "exp kurep+base DONE $? $(date +%H:%M:%S)"

# 3) 8015 내리고 8016 올림 (VRAM)
powershell -NoProfile -Command "Get-NetTCPConnection -State Listen -LocalPort 8015 -ErrorAction SilentlyContinue | Select -Expand OwningProcess -Unique | ForEach-Object { (Get-Process -Id \$_ -ErrorAction SilentlyContinue).Kill() }"
sleep 2
powershell -NoProfile -Command "Start-Process -FilePath 'C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\qwen_rerank_server.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 90); do curl -s -m 3 http://127.0.0.1:8016/health >/dev/null && break; sleep 5; done
echo "8016 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8016/health) $(date +%H:%M:%S)"

# 4) kurep + qwenrr
start_inst 8044 textbooks_v5_kurep "$KUPENV \$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank'; \$env:SEARCH_RERANK_LOGIT='1';"
EVAL_COLLS="textbooks_v5_kurep" SEARCH_URL="http://127.0.0.1:8044/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/exp_kurep_qwenrr.log 2>&1
echo "exp kurep+qwenrr DONE $? $(date +%H:%M:%S)"

# 5) q3 + qwenrr
start_inst 8045 textbooks_v5_q3 "$Q3ENV \$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank'; \$env:SEARCH_RERANK_LOGIT='1';"
EVAL_COLLS="textbooks_v5_q3" SEARCH_URL="http://127.0.0.1:8045/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/exp_q3_qwenrr.log 2>&1
echo "exp q3+qwenrr DONE $? $(date +%H:%M:%S)"

echo EXP_ALL_DONE $(date +%H:%M:%S)
