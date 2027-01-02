#!/bin/bash
# e4bq8(qwen3-embedding:4b-q8_0) 인덱스에서 리랭커만 바꿔 비교: nano(8014) vs base(8015) (민법 9문항, 확장 OFF)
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
COL="textbooks_v5_e4bq8"
EMB="qwen3-embedding:4b-q8_0"

# VRAM 확보: Qwen3-Reranker(8016) 내림 (qwenrr 결과는 이미 있음 6/9)
powershell -NoProfile -Command "Get-NetTCPConnection -State Listen -LocalPort 8016 -ErrorAction SilentlyContinue | Select -Expand OwningProcess -Unique | ForEach-Object { (Get-Process -Id \$_ -ErrorAction SilentlyContinue).Kill() }"

# nano(8014) 기동 (필요 시)
h=$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:8014/health)
if [ "$h" != "200" ]; then
powershell -NoProfile -Command "\$ld='C:\\Users\\cpacs\\.docker\\bin\\inference'; \$ll=Join-Path \$ld 'llama-server.exe'; Start-Process -FilePath \$ll -WorkingDirectory \$ld -WindowStyle Hidden -ArgumentList '-m','C:/Users/cpacs/models/reranker/KURE-Reranker-nano.F16.gguf','--port','8014','--rerank','--pooling','rank','--ctx-size','65536','--parallel','4','-ngl','99'"
for i in $(seq 1 40); do curl -s -m 3 http://127.0.0.1:8014/health >/dev/null && break; sleep 3; done
fi
# base(8015) 기동 (필요 시)
h=$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:8015/health)
if [ "$h" != "200" ]; then
powershell -NoProfile -Command "Start-Process -FilePath 'C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\kure_rerank_server.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 60); do curl -s -m 3 http://127.0.0.1:8015/health >/dev/null && break; sleep 3; done
fi
for p in 8014 8015; do printf "%s:%s " $p "$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:$p/health)"; done; echo

start_inst() { # $1 port, $2 rerank url
  powershell -NoProfile -Command "\$env:SEARCH_PORT='$1'; \$env:SEARCH_COLLECTIONS='$COL'; \$env:SEARCH_AUTOEXPAND='0'; \$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='$EMB'; \$env:SEARCH_RERANK_URL='$2'; Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
  for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:$1/health >/dev/null && break; sleep 2; done
  echo "port $1 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:$1/health)"
}

# nano
start_inst 8055 http://127.0.0.1:8014/v1/rerank
EVAL_COLLS="$COL" SEARCH_URL="http://127.0.0.1:8055/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/emb_e4bq8_nano.log 2>&1
echo "e4bq8+nano rc=$? $(date +%H:%M:%S)"

# base
start_inst 8056 http://127.0.0.1:8015/v1/rerank
EVAL_COLLS="$COL" SEARCH_URL="http://127.0.0.1:8056/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/emb_e4bq8_base.log 2>&1
echo "e4bq8+base rc=$? $(date +%H:%M:%S)"
echo E4BQ8_RERANK3_DONE $(date +%H:%M:%S)

# 8016(Qwen3-Reranker-4B) 재기동 — 뒤이어 8bq4 평가가 8016을 필요로 함
powershell -NoProfile -Command "Start-Process -FilePath 'C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\qwen_rerank_server.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 60); do curl -s -m 3 http://127.0.0.1:8016/health >/dev/null && break; sleep 5; done
echo "8016 rehealth=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8016/health)"
