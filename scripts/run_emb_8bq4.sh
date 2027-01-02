#!/bin/bash
# 8b-q4_K_M 임베딩 변형만: 재임베딩 + 민법 9문항 평가 (Qwen3-Reranker-4B 8016, 확장 OFF, logit)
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

TAG="qwen3-embedding:8b-q4_K_M"
COL="textbooks_v5_e8bq4"
LG="e8bq4"

# 이전 변형 모델 내려서 VRAM 확보
ollama stop qwen3-embedding:4b-fp16 >/dev/null 2>&1
ollama stop qwen3-embedding:4b-q8_0 >/dev/null 2>&1
ollama stop qwen3-embedding:4b >/dev/null 2>&1
sleep 2

EMBED_MODEL="$TAG" "$PY" -u C:/Users/cpacs/scripts/reembed_qwen3.py textbooks_v5 "$COL" --batch 32 > "logs/reembed_${LG}.log" 2>&1
rc1=$?
EMBED_MODEL="$TAG" "$PY" -u C:/Users/cpacs/scripts/reembed_qwen3.py pyojun_panrye "${COL}_pyojun" --batch 32 > "logs/reembed_${LG}_pyojun.log" 2>&1
echo "reembed $LG rc=$rc1 $(tail -1 logs/reembed_${LG}.log) $(date +%H:%M:%S)"

powershell -NoProfile -Command "\$env:SEARCH_PORT='8053'; \$env:SEARCH_COLLECTIONS='$COL'; \$env:SEARCH_AUTOEXPAND='0'; \$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='$TAG'; \$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank'; \$env:SEARCH_RERANK_LOGIT='1'; Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:8053/health >/dev/null && break; sleep 2; done
echo "inst 8053 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8053/health)"

EVAL_COLLS="$COL" SEARCH_URL="http://127.0.0.1:8053/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > "logs/emb_${LG}.log" 2>&1
echo "eval $LG rc=$? $(date +%H:%M:%S)"
ollama stop "$TAG" >/dev/null 2>&1
echo EMB8BQ4_DONE $(date +%H:%M:%S)
