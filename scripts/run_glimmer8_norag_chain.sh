#!/bin/bash
# (1) 현재 민법 오답 17문항 재실행 종료 대기 → (2) 제12회 글리머 오답 5문항(10·13·21·26·31) no-RAG → (3) 제15회 1~51 no-RAG
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
R=logs/eval_glimmer8_15_civil_wrong_retry.log
while ! grep -aq 'ANSWER ACCURACY' "$R" 2>/dev/null; do sleep 20; done
sleep 5
echo "RETRY_DONE $(date +%H:%M:%S)"

export EVAL_MODEL="Muse Glimmer 1.5 30B MXFP8"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY=local
export EVAL_REASONING=xhigh
export EVAL_NORAG=1

# (2) 제12회 오답 5문항 no-RAG
EVAL_DATA="D:/rag-db/_exam_12_clean.json" EVAL_ANS="D:/rag-db/_ans_12_1_40.json" \
EVAL_LIST="10,13,21,26,31" \
timeout 3600 "$PY" -u scripts/eval_tool_clean_1v.py > logs/eval_glimmer8_12_wrong5_norag.log 2>&1
echo "12_wrong5_norag DONE exit=$? $(date +%H:%M:%S)"

# (3) 제15회 1~51 no-RAG
EVAL_DATA="D:/rag-db/_exam_15_civil.json" EVAL_ANS="D:/rag-db/_ans_15_civil.json" \
EVAL_LIST="1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51" \
timeout 14400 "$PY" -u scripts/eval_tool_clean_1v.py > logs/eval_glimmer8_15_1_51_norag.log 2>&1
echo "15_norag DONE exit=$? $(date +%H:%M:%S)"
