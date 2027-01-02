#!/bin/bash
# DeepSeek 벤치 완료 후 8030/8031 재기동 → 쿼리 캐시 동작 확인
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
D=logs/eval_bench_15_1_3_deepseek.log
while ! grep -aq 'ANSWER ACCURACY' "$D" 2>/dev/null; do sleep 20; done
sleep 5
echo "BENCH_ALL_DONE $(date +%H:%M:%S)"
powershell -NoProfile -Command "foreach(\$p in 8030,8031){ Get-NetTCPConnection -State Listen -LocalPort \$p -ErrorAction SilentlyContinue | Select -Expand OwningProcess -Unique | ForEach-Object { Stop-Process -Id \$_ -Force -ErrorAction SilentlyContinue } }"
sleep 2
powershell -NoProfile -ExecutionPolicy Bypass -File "C:/Users/cpacs/scripts/start_rag_stack.ps1"
sleep 6
for p in 8030 8031; do printf "%s:%s " $p "$(curl -s -m 5 -o /dev/null -w '%{http_code}' http://127.0.0.1:$p/health)"; done; echo
python -c "
import urllib.request,json
def q(port):
    body={'query':'표현대리 제126조 요건','top_k':3,'collections':['textbooks_v5'],'graph':False,'expand':False,'llm_rerank':False}
    out=[]
    for i in (1,2):
        r=urllib.request.Request(f'http://127.0.0.1:{port}/search',data=json.dumps(body,ensure_ascii=False).encode(),headers={'Content-Type':'application/json'})
        d=json.loads(urllib.request.urlopen(r,timeout=30).read())
        out.append((d.get('took_ms'), d.get('cached', False), len(d.get('hits',[]))))
    print(port,'1st',out[0],'2nd',out[1])
for p in (8030,8031): q(p)
"
echo CACHE_CHECK_DONE $(date +%H:%M:%S)
