#!/bin/bash
# qwen3-embedding:4b 로 textbooks_v5 재임베딩 → 8032 검색 인스턴스 → Agnes(제15회 오답 15문항) 재풀이
set -u
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
PYW="C:/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"

# 1) 모델 대기
for i in $(seq 1 120); do ollama show qwen3-embedding:4b >/dev/null 2>&1 && break; sleep 10; done
ollama show qwen3-embedding:4b | head -12

# 2) 재임베딩 (textbooks_v5 → textbooks_v5_q3, pyojun_panrye → pyojun_panrye_q3)
"$PY" -u C:/Users/cpacs/scripts/reembed_qwen3.py textbooks_v5 textbooks_v5_q3 --batch 128 > logs/reembed_q3_v5.log 2>&1
echo "reembed v5 exit=$? $(tail -1 logs/reembed_q3_v5.log)"
"$PY" -u C:/Users/cpacs/scripts/reembed_qwen3.py pyojun_panrye pyojun_panrye_q3 --batch 128 > logs/reembed_q3_pyojun.log 2>&1
echo "reembed pyojun exit=$? $(tail -1 logs/reembed_q3_pyojun.log)"

# 3) 8032 검색 인스턴스 (qwen3 embed)
powershell -NoProfile -Command "\$env:SEARCH_PORT='8032'; \$env:SEARCH_COLLECTIONS='textbooks_v5_q3'; \$env:SEARCH_EMBED_URL='http://127.0.0.1:11434/v1/embeddings'; \$env:SEARCH_EMBED_MODEL='qwen3-embedding:4b'; Start-Process -FilePath '$PYW' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\search_api.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
for i in $(seq 1 30); do curl -s -m 3 http://127.0.0.1:8032/health >/dev/null && break; sleep 2; done
echo "8032 health=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8032/health)"

# 4) Agnes 로드
for try in 1 2 3 4 5; do
  resp=$(curl -s -m 30 -X POST http://100.115.25.41:8091/api/switch -H 'Content-Type: application/json' -d '{"cfg":"basalt_agnes.json"}')
  echo "switch[$try] $resp"
  echo "$resp" | grep -q '"ok": true' && break
  sleep 5
done
sleep 3
export EVAL_MODEL=$(curl -s -m 10 http://100.115.25.41:8080/v1/models | "$PY" -c "import sys,json; d=json.load(sys.stdin); print(d['data'][0]['id'] if d.get('data') else '')")
echo "model_id=$EVAL_MODEL"
"$PY" -c "
import urllib.request,json,time,os
body={'model':os.environ['EVAL_MODEL'],'messages':[{'role':'user','content':'ping'}],'max_tokens':4}
for i in range(40):
    try:
        r=urllib.request.Request('http://100.115.25.41:8080/v1/chat/completions',data=json.dumps(body).encode(),headers={'Content-Type':'application/json','Authorization':'Bearer local'})
        print('load_ping',urllib.request.urlopen(r,timeout=300).status); break
    except Exception as e:
        print('load_ping retry',i,str(e)[:80]); time.sleep(5)
"

# 5) Agnes 오답 15문항 재풀이 (medium default·1표, qwen3 인덱스·개선 검색엔진)
export EVAL_BASE="http://100.115.25.41:8080/v1/chat/completions"
export EVAL_KEY=local
export EVAL_DATA="D:/rag-db/_exam_15_civil.json"
export EVAL_ANS="D:/rag-db/_ans_15_civil.json"
export EVAL_COLLS="textbooks_v5_q3"
export SEARCH_URL="http://127.0.0.1:8032/search"
unset EVAL_REASONING EVAL_VOTE21 EVAL_PAR EVAL_ROUNDS EVAL_HALLU EVAL_NORAG
export EVAL_LIST="3,8,9,15,19,22,26,29,30,36,40,41,43,44,49"
timeout 7200 "$PY" -u scripts/eval_tool_clean_1v.py > logs/eval_agnes_15_wrong15_q3_emb.log 2>&1
echo "AGNES_WRONG15_Q3 DONE exit=$? $(date +%H:%M:%S)"
