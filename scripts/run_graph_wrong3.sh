#!/bin/bash
# 틀린 문항(10,19,35)에 그래프 문맥 주입해 재시도 — e8bq4+base, EVAL_GRAPH=1
set -u
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY=local
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_MODEL="agnes-3.1-pro"
export EVAL_LIST="10,19,35"
export EVAL_GRAPH=1
unset EVAL_REASONING EVAL_VOTE21 EVAL_PAR EVAL_ROUNDS EVAL_HALLU EVAL_NORAG

EVAL_COLLS="textbooks_v5_e8bq4" SEARCH_URL="http://127.0.0.1:8060/search" timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/graph_wrong3.log 2>&1
echo "GRAPH_WRONG3 rc=$? $(date +%H:%M:%S)"
