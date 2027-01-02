#!/bin/bash
# 15회 민법 38문항 대결: (A) qwen3-4b 임베딩 + KURE-Reranker-base vs (B) KURE-v3 프롬프트 임베딩 + Qwen3-Reranker-4B
set -u
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY=local
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_MODEL="agnes-3.1-pro"
export EVAL_LIST="1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,46,47,51"
unset EVAL_REASONING EVAL_VOTE21 EVAL_PAR EVAL_ROUNDS EVAL_HALLU EVAL_NORAG

# 8b-q4(base) 평가 완료 대기
for i in $(seq 1 900); do
  if grep -aq 'ANSWER ACCURACY' logs/emb_e8bq4_base.log 2>/dev/null && grep -ls 'ALL DONE' logs/reembed_graph_e*.log >/dev/null 2>&1; then break; fi
  sleep 20
done
echo "E8BQ4_BASE_DONE_SEEN $(date +%H:%M:%S)"

# VRAM 정리: 8b 임베딩 내림
ollama stop qwen3-embedding:8b-q4_K_M >/dev/null 2>&1
sleep 2

# 8010 KURE-v3 임베딩 서버 기동 (kurep 질의용)
h=$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:8010/health)
if [ "$h" != "200" ]; then
powershell -NoProfile -Command "\$ld='C:\\Users\\cpacs\\.docker\\bin\\inference'; \$ll=Join-Path \$ld 'llama-server.exe'; Start-Process -FilePath \$ll -WorkingDirectory \$ld -WindowStyle Hidden -ArgumentList '-m','C:/Users/cpacs/models/embed/KURE-v3.Q8_0.gguf','--port','8010','--embedding','--ctx-size','32768','--parallel','4','-ngl','99'"
for i in $(seq 1 40); do curl -s -m 3 http://127.0.0.1:8010/health >/dev/null && break; sleep 3; done
fi
for p in 8010 8015 8016 8034 8036; do printf "%s:%s " $p "$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:$p/health)"; done; echo

# A) qwen3-4b 임베딩 + base
EVAL_COLLS="textbooks_v5_q3" SEARCH_URL="http://127.0.0.1:8036/search" timeout 14400 "$PY" -u scripts/eval_tool_clean_1v.py > logs/head38_q3_base.log 2>&1
echo "A q3+base rc=$? $(date +%H:%M:%S)"

# B) KURE-v3 프롬프트 임베딩 + Qwen3-Reranker-4B
EVAL_COLLS="textbooks_v5_kurep" SEARCH_URL="http://127.0.0.1:8034/search" timeout 14400 "$PY" -u scripts/eval_tool_clean_1v.py > logs/head38_kurep_qwenrr.log 2>&1
echo "B kurep+qwenrr rc=$? $(date +%H:%M:%S)"
echo HEAD38_DONE $(date +%H:%M:%S)
