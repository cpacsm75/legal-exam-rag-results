#!/bin/bash
# 제15회 1~3 비교 벤치: 4모델(agnes / glimmer1.5 fp8 / mistral5 nano / qwen3.8 flashnext q6)
# 조건: reasoning=xhigh, 1표(다수결 없음), 2,500자·8031, 패치 하네스(eval_tool_clean_1v.py)
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
API=http://100.115.25.41:8091
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY="local"
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_REASONING="xhigh"
export EVAL_LIST="1,2,3"
unset EVAL_VOTE21 EVAL_PAR EVAL_ROUNDS

for pair in "agnes:basalt_agnes.json" "glimmer8:basalt_museglimmer8.json" "mistral5:basalt_mistral5.json" "qwenfnq6:basalt_q6.json"; do
  lbl=${pair%%:*}; cfg=${pair##*:}
  echo "=== $lbl $cfg START $(date +%H:%M:%S)"
  for try in 1 2 3; do
    resp=$(curl -s -m 30 -X POST "$API/api/switch" -H 'Content-Type: application/json' -d "{\"cfg\":\"$cfg\"}")
    echo "switch[$try] $resp"
    echo "$resp" | grep -q '"ok": true' && break
    sleep 5
  done
  sleep 3
  MID=$(curl -s -m 10 http://100.115.25.41:8080/v1/models | "$PY" -c "import sys,json; d=json.load(sys.stdin); print(d['data'][0]['id'] if d.get('data') else '')")
  echo "model_id=$MID"
  export EVAL_MODEL="$MID"
  # 첫 요청으로 모델 로드 (최대 300초)
  "$PY" -c "
import urllib.request,json,time
body={'model':'$MID','messages':[{'role':'user','content':'ping'}],'max_tokens':4}
for i in range(30):
    try:
        r=urllib.request.Request('http://100.115.25.41:8080/v1/chat/completions',data=json.dumps(body).encode(),headers={'Content-Type':'application/json','Authorization':'Bearer local'})
        print('load_ping',urllib.request.urlopen(r,timeout=300).status); break
    except Exception as e:
        print('load_ping retry',i,str(e)[:80]); time.sleep(5)
"
  "$PY" -u scripts/eval_tool_clean_1v.py > "logs/eval_bench_15_1_3_${lbl}.log" 2>&1
  echo "=== $lbl DONE exit=$? $(date +%H:%M:%S)"
done
echo ALL_DONE $(date +%H:%M:%S)
