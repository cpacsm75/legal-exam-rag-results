#!/bin/bash
# 제15회 1~3, 2+1(2표 일치 확정, 갈리면 3차) — low → xhigh → high → medium 순차 실행, TOOL 로그 포함
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
export EVAL_MODEL="agnes-3.1-pro"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY="local"
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_VOTE21="1"
export EVAL_LIST="1,2,3"
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
for lvl in low xhigh high medium; do
  export EVAL_REASONING="$lvl"
  echo "START $lvl $(date +%H:%M:%S)"
  "$PY" -u scripts/eval_tool_clean_1v.py > "logs/eval_agnes_15_1_3_${lvl}_v21.log" 2>&1
  echo "END $lvl exit=$? $(date +%H:%M:%S)"
done
echo ALL_DONE
