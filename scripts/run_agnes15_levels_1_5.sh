#!/bin/bash
# 제15회 1~5, 2+1: 현재 low 실행 완료 후 xhigh → high → medium 순차 실행
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
CUR=logs/eval_agnes_15_1_5_low_v21_toollog.log
while ! grep -aq 'ANSWER ACCURACY' "$CUR"; do sleep 20; done
echo "LOW_DONE $(date +%H:%M:%S)"
export EVAL_MODEL="agnes-3.1-pro"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY="local"
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_VOTE21="1"
export EVAL_LIST="1,2,3,4,5"
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
for lvl in xhigh high medium; do
  export EVAL_REASONING="$lvl"
  echo "START $lvl $(date +%H:%M:%S)"
  "$PY" -u scripts/eval_tool_clean_1v.py > "logs/eval_agnes_15_1_5_${lvl}_v21.log" 2>&1
  echo "END $lvl exit=$? $(date +%H:%M:%S)"
done
echo ALL_DONE
