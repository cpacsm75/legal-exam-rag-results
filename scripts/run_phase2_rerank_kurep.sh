#!/bin/bash
# 검증 2단계: (A) KURE-v3 프롬프트 인덱스 + KURE-Reranker-base(8015)
#              (B) KUREv3 프롬프트 인덱스 + Qwen3-Reranker-4B(8016)
#              (C) Qwen3-4B 인덱스 + Qwen3-Reranker-4B(8016)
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

# 0) 1단계 eval 완료 대기
L1=logs/eval_agnes_15_wrong15_q3_emb.log
for i in $(seq 1 180); do grep -aq 'ANSWER ACCURACY' "$L1" 2>/dev/null && break; sleep 20; done
echo "PHASE1_DONE $(date +%H:%M:%S)"

# 1) KURE-v3 프롬프트 인덱스 (textbooks_v5 → textbooks_v5_kurep)
"$PY" -u C:/Users/cpacs/scripts/reembed_kure_prefixed.py textbooks_v5 textbooks_v5_kurep --batch 32 > logs/reembed_kurep_v5.log 2>&1
echo "reembed_kurep exit=$? $(tail -1 logs/reembed_kurep_v5.log)"

# 2) 8033: kurep + KURE-Reranker-base(8015)
powershell -NoProfile -Command "\$env:SEARCH_PORT='8033'; \$env:SEARCH_COLLECTIONS='textbooks_v5_kurep'; \$env:SEARCH_QUERY_PREFIX='query: '; \$env:SEARCH_RERANK_URL='http://127.0.0.1:8015/v1/rerank'; Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:8033/health >/dev/null && break; sleep 2; done
echo "8033 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8033/health)"

# 3) A: kurep + base
EVAL_COLLS="textbooks_v5_kurep" SEARCH_URL="http://127.0.0.1:8033/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/eval_agnes_15_wrong15_kurep_base.log 2>&1
echo "A kurep+base DONE exit=$? $(date +%H:%M:%S)"

# 4) VRAM 정리: 8014(nano)·8015(base) 종료 + Ollama qwen3 언로드 → Qwen3-Reranker-4B(8016) 적재
powershell -NoProfile -Command "foreach(\$p in 8014,8015){ Get-NetTCPConnection -State Listen -LocalPort \$p -ErrorAction SilentlyContinue | Select -Expand OwningProcess -Unique | ForEach-Object { Stop-Process -Id \$_ -Force -ErrorAction SilentlyContinue } }"
ollama stop qwen3-embedding:4b >/dev/null 2>&1
sleep 2
powershell -NoProfile -Command "Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\qwen_rerank_server.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 90); do curl -s -m 3 http://127.0.0.1:8016/health >/dev/null && break; sleep 5; done
echo "8016 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8016/health) $(date +%H:%M:%S)"

# 5) 8034: kurep + Qwen3-Reranker-4B
powershell -NoProfile -Command "\$env:SEARCH_PORT='8034'; \$env:SEARCH_COLLECTIONS='textbooks_v5_kurep'; \$env:SEARCH_QUERY_PREFIX='query: '; \$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank'; Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:8034/health >/dev/null && break; sleep 2; done
echo "8034 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8034/health)"

# 6) B: kurep + Qwen3-Reranker-4B
EVAL_COLLS="textbooks_v5_kurep" SEARCH_URL="http://127.0.0.1:8034/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/eval_agnes_15_wrong15_kurep_qwenrr.log 2>&1
echo "B kurep+qwenrr DONE exit=$? $(date +%H:%M:%S)"

# 7) 8035: qwen3-4b 인덱스 + Qwen3-Reranker-4B
powershell -NoProfile -Command "\$env:SEARCH_PORT='8035'; \$env:SEARCH_COLLECTIONS='textbooks_v5_q3'; \$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='qwen3-embedding:4b'; \$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank'; Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:8035/health >/dev/null && break; sleep 2; done
echo "8035 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8035/health)"

# 8) C: qwen3 인덱스 + Qwen3-Reranker-4B
EVAL_COLLS="textbooks_v5_q3" SEARCH_URL="http://127.0.0.1:8035/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/eval_agnes_15_wrong15_q3_qwenrr.log 2>&1
echo "C q3+qwenrr DONE exit=$? $(date +%H:%M:%S)"

# 9) 원상 복구: nano(8014) 재기동 (8014 만 닫혀 있음 → start_rag_stack 이 그것만 띄움)
powershell -NoProfile -ExecutionPolicy Bypass -File "C:/Users/cpacs/scripts/start_rag_stack.ps1"
sleep 4
echo "restore 8014=$(curl -s -m 4 -o /dev/null -w '%{http_code}' http://127.0.0.1:8014/health) 8016=$(curl -s -m 4 -o /dev/null -w '%{http_code}' http://127.0.0.1:8016/health)"
echo ALL_PHASE2_DONE $(date +%H:%M:%S)
