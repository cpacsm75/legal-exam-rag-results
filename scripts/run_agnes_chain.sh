#!/bin/bash
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
LOG1=logs/eval_agnes_1v_1_10.log
LOG2=logs/eval_agnes_1v_11_37.log
while ! grep -aq 'ANSWER ACCURACY' "$LOG1"; do sleep 20; done
echo "STAGE1_DONE $(date +%H:%M:%S)"
export EVAL_MODEL="agnes-3.1-pro"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY=local
export EVAL_LIST="11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,37"
"/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe" -u scripts/eval_tool_clean_1v_agnes.py > "$LOG2" 2>&1
echo "STAGE2_EXIT=$? $(date +%H:%M:%S)" >> "$LOG2"
tail -2 "$LOG2" | cut -c1-200
