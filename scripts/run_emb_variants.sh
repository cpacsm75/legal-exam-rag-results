#!/bin/bash
# qwen3-embedding 양자화/크기 변형 테스트 (15문항, Agnes 1표 medium, autoexpand OFF, 리랭커 Qwen3-Reranker-4B 8016)
# 대상: 4b-q8_0 · 4b-fp16 · 8b-q4_K_M · 8b-q8_0   (KURE 시리즈(8010/8014/8015)는 내림)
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

# 0) 앞선 exp 체인 완료 대기
for i in $(seq 1 400); do grep -aq 'ANSWER ACCURACY' logs/noexp_q3_qwenrr.log 2>/dev/null && break; sleep 20; done
echo "EXP_CHAIN_DONE $(date +%H:%M:%S)"

# 1) KURE 시리즈 내림 (8010 KURE embed · 8014 nano · 8015 base)
powershell -NoProfile -Command "foreach(\$p in 8010,8014,8015){ Get-NetTCPConnection -State Listen -LocalPort \$p -ErrorAction SilentlyContinue | Select -Expand OwningProcess -Unique | ForEach-Object { (Get-Process -Id \$_ -ErrorAction SilentlyContinue).Kill() } }"
echo "kure series stopped $(date +%H:%M:%S)"

# 2) 모델 pull
for m in qwen3-embedding:4b-q8_0 qwen3-embedding:4b-fp16 qwen3-embedding:8b-q4_K_M qwen3-embedding:8b-q8_0; do
  echo "pull $m $(date +%H:%M:%S)"
  ollama pull "$m" 2>&1 | tail -1
done
echo "pulls done $(date +%H:%M:%S)"

run_variant() {  # $1=tag $2=collection $3=logname $4=port
  local tag="$1" col="$2" lg="$3" port="$4"
  EMBED_MODEL="$tag" "$PY" -u C:/Users/cpacs/scripts/reembed_qwen3.py textbooks_v5 "$col" --batch 32 > "logs/reembed_${lg}.log" 2>&1
  local rc1=$?
  EMBED_MODEL="$tag" "$PY" -u C:/Users/cpacs/scripts/reembed_qwen3.py pyojun_panrye "${col}_pyojun" --batch 32 > "logs/reembed_${lg}_pyojun.log" 2>&1
  echo "reembed $lg rc=$rc1 $(tail -1 logs/reembed_${lg}.log) $(date +%H:%M:%S)"
  powershell -NoProfile -Command "\$env:SEARCH_PORT='$port'; \$env:SEARCH_COLLECTIONS='$col'; \$env:SEARCH_AUTOEXPAND='0'; \$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='$tag'; \$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank'; Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
  for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:$port/health >/dev/null && break; sleep 2; done
  echo "inst $port health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:$port/health)"
  EVAL_COLLS="$col" SEARCH_URL="http://127.0.0.1:$port/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > "logs/emb_${lg}.log" 2>&1
  echo "eval $lg rc=$? $(date +%H:%M:%S)"
  ollama stop "$tag" >/dev/null 2>&1
}

run_variant "qwen3-embedding:4b-q8_0"  "textbooks_v5_e4bq8"   "e4bq8"   8051
run_variant "qwen3-embedding:4b-fp16"  "textbooks_v5_e4bfp16" "e4bfp16" 8052
run_variant "qwen3-embedding:8b-q4_K_M" "textbooks_v5_e8bq4"  "e8bq4"   8053
run_variant "qwen3-embedding:8b-q8_0"  "textbooks_v5_e8bq8"   "e8bq8"   8054

echo EMBVAR_ALL_DONE $(date +%H:%M:%S)
