#!/bin/bash
# 그래프 재임베딩 완료 후 → 리랭커 벤치 (nano 8014 / base 8015 / Qwen3-RR 8016)
set -u
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"

# 1) 그래프 재임베딩 완료 대기
for i in $(seq 1 900); do
  if grep -ls 'ALL DONE' logs/reembed_graph_e*.log >/dev/null 2>&1; then break; fi
  sleep 20
done
echo "GRAPH_DONE_WAIT_EXIT $(date +%H:%M:%S)"

# 2) 8014(nano) / 8015(base) / 8016(qwenrr) 보장
h=$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:8014/health)
if [ "$h" != "200" ]; then
  powershell -NoProfile -ExecutionPolicy Bypass -File "C:/Users/cpacs/scripts/start_rag_stack.ps1"
  sleep 5
fi
h=$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:8015/health)
if [ "$h" != "200" ]; then
  powershell -NoProfile -Command "Start-Process -FilePath 'C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe' -ArgumentList '-u','C:\\Users\\cpacs\\scripts\\kure_rerank_server.py' -WorkingDirectory 'C:\\Users\\cpacs\\scripts' -WindowStyle Hidden"
  for i in $(seq 1 40); do curl -s -m 3 http://127.0.0.1:8015/health >/dev/null && break; sleep 3; done
fi
for p in 8014 8015 8016; do printf "%s:%s " $p "$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:$p/health)"; done; echo

# 3) 벤치 실행
timeout 7200 "$PY" -u scripts/rerank_bench.py > logs/rerank_bench.log 2>&1
echo "RERANK_BENCH_DONE rc=$? $(date +%H:%M:%S)"
