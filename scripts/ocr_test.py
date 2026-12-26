import base64
import json
import sys
import time
import urllib.request

port = sys.argv[1] if len(sys.argv) > 1 else "8013"
out = sys.argv[2] if len(sys.argv) > 2 else "D:/rag-db/_ocr_test_out.txt"
img = base64.b64encode(open("D:/rag-db/_ocr_test_p30.png", "rb").read()).decode()
op = urllib.request.build_opener(urllib.request.ProxyHandler({}))
prompt = ("이 페이지를 한국어로 정확히 OCR하라. 본문·각주·쪽번호를 줄 순서대로 옮기고, "
          "표·목록이 있으면 그 구조를 유지하라. 설명이나 머리말 없이 본문만 끝까지 빠짐없이 출력하라. 중간에 멈추지 마라.")
body = {"model": "vl", "temperature": 0, "max_tokens": 3000,
        "messages": [{"role": "user", "content": [
            {"type": "text", "text": prompt},
            {"type": "image_url", "image_url": {"url": "data:image/png;base64," + img}}]}]}
t0 = time.time()
r = urllib.request.Request(f"http://127.0.0.1:{port}/v1/chat/completions",
                           data=json.dumps(body).encode(), headers={"Content-Type": "application/json"}, method="POST")
d = json.loads(op.open(r, timeout=900).read())
txt = d["choices"][0]["message"].get("content") or ""
secs = round(time.time() - t0, 1)
open(out, "w", encoding="utf-8").write(txt)
print("FINISH", d["choices"][0].get("finish_reason"), d.get("usage",{}).get("completion_tokens"))
print("SECS", secs, "CHARS", len(txt), "OUT", out)
print(txt[:400].replace("\n", " "))
