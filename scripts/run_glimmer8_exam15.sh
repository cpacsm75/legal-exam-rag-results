#!/bin/bash
# Glimmer 1.5 30B MXFP8 로 제15회 민사법 선택형 1~51 실행 (xhigh, 1표, EVAL_HALLU=1 환각검증 패치 포함)
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
for try in 1 2 3 4 5; do
  resp=$(curl -s -m 30 -X POST http://100.115.25.41:8091/api/switch -H 'Content-Type: application/json' -d '{"cfg":"basalt_museglimmer8.json"}')
  echo "switch[$try] $resp"
  echo "$resp" | grep -q '"ok": true' && break
  sleep 5
done
sleep 3
export EVAL_MODEL=$(curl -s -m 10 http://100.115.25.41:8080/v1/models | "$PY" -c "import sys,json; d=json.load(sys.stdin); print(d['data'][0]['id'] if d.get('data') else '')")
echo "model_id=$EVAL_MODEL"
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY="local"
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_REASONING="xhigh"
export EVAL_HALLU="1"
export EVAL_LIST="1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51"
unset EVAL_VOTE21 EVAL_PAR EVAL_ROUNDS
"$PY" -c "
import urllib.request,json,time,os
body={'model':os.environ['EVAL_MODEL'],'messages':[{'role':'user','content':'ping'}],'max_tokens':4}
for i in range(30):
    try:
        r=urllib.request.Request('http://100.115.25.41:8080/v1/chat/completions',data=json.dumps(body).encode(),headers={'Content-Type':'application/json','Authorization':'Bearer local'})
        print('load_ping',urllib.request.urlopen(r,timeout=300).status); break
    except Exception as e:
        print('load_ping retry',i,str(e)[:80]); time.sleep(5)
"
timeout 14400 "$PY" -u scripts/eval_tool_clean_1v.py > logs/eval_glimmer8_15_1_51_hallu.log 2>&1
echo "GLIMMER_EXAM15 DONE exit=$? $(date +%H:%M:%S)"
