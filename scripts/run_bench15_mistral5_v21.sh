#!/bin/bash
# 벤치·캐시검증 종료 후 mistral5만 2+1 다수결로 1~3 재실행 (xhigh)
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
D=logs/eval_bench_15_1_3_deepseek.log
while ! grep -aq 'ANSWER ACCURACY' "$D" 2>/dev/null; do sleep 20; done
sleep 90
echo "START mistral5_v21 $(date +%H:%M:%S)"
for try in 1 2 3; do
  resp=$(curl -s -m 30 -X POST http://100.115.25.41:8091/api/switch -H 'Content-Type: application/json' -d '{"cfg":"basalt_mistral5.json"}')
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
export EVAL_VOTE21="1"
export EVAL_LIST="1,2,3"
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
"$PY" -u scripts/eval_tool_clean_1v.py > logs/eval_bench_15_1_3_mistral5_v21.log 2>&1
echo "mistral5_v21 DONE exit=$? $(date +%H:%M:%S)"
