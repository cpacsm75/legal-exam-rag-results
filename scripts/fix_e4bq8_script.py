# script1에 8016 재기동 꼬리 추가 + script2(e8bq4 리랭커 비교) 생성 준비
f1 = r"C:/Users/cpacs/legal-exam-rag-results/scripts/run_e4bq8_rerankers.sh"
s = open(f1, encoding="utf-8").read()
tail = '''
# 8016(Qwen3-Reranker-4B) 재기동 — 뒤이어 8bq4 평가가 8016을 필요로 함
powershell -NoProfile -Command "Start-Process -FilePath 'C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe' -ArgumentList '-u','C:\\\\Users\\\\cpacs\\\\scripts\\\\qwen_rerank_server.py' -WorkingDirectory 'C:\\\\Users\\\\cpacs\\\\scripts' -WindowStyle Hidden"
for i in $(seq 1 60); do curl -s -m 3 http://127.0.0.1:8016/health >/dev/null && break; sleep 5; done
echo "8016 rehealth=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://127.0.0.1:8016/health)"
'''
if "8016 rehealth" not in s:
    s += tail
open(f1, "w", encoding="utf-8").write(s)
print("patched e4bq8 script")
