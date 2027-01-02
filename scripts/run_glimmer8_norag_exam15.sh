#!/bin/bash
# 민법 오답 재실행(현재 진행) 종료 후 → Glimmer 1.5 MXFP8 no-RAG(검색 도구 없이) 제15회 1~51
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
R=logs/eval_glimmer8_15_civil_wrong_retry.log
while ! grep -aq 'ANSWER ACCURACY' "$R" 2>/dev/null; do sleep 20; done
sleep 5
echo "RETRY_DONE $(date +%H:%M:%S) — start NORAG"
EVAL_MODEL="Muse Glimmer 1.5 30B MXFP8" \
EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions" \
EVAL_KEY=local \
EVAL_DATA="D:/rag-db/_exam_15_civil.json" \
EVAL_ANS="D:/rag-db/_ans_15_civil.json" \
EVAL_REASONING=xhigh \
EVAL_NORAG=1 \
EVAL_LIST="1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51" \
timeout 14400 "$PY" -u scripts/eval_tool_clean_1v.py > logs/eval_glimmer8_15_1_51_norag.log 2>&1
echo "NORAG DONE exit=$? $(date +%H:%M:%S)"
