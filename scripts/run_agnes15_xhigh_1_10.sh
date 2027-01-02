#!/bin/bash
# 제15회 1~51 완료 후 → 1~10문항을 reasoning_effort=xhigh로 재실행
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
CUR=logs/eval_agnes_15_1_51_v2.log
NEW=logs/eval_agnes_15_1_10_xhigh.log
while ! grep -aq 'ANSWER ACCURACY' "$CUR"; do sleep 20; done
echo "STAGE1_DONE $(date +%H:%M:%S)"
export EVAL_MODEL="agnes-3.1-pro"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY="local"
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_REASONING="xhigh"
export EVAL_LIST="1,2,3,4,5,6,7,8,9,10"
"/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe" -u scripts/eval_tool_clean_1v.py > "$NEW" 2>&1
echo "XHIGH_EXIT=$? $(date +%H:%M:%S)" >> "$NEW"
tail -2 "$NEW" | cut -c1-200
