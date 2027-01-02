# -*- coding: utf-8 -*-
"""q3 vs kurep 검색 품질 비교: 같은 쿼리 세트를 8034(kurep+qwenrr) / 8035(q3+qwenrr)에 replay,
top1 rerank(logit) 통계 + top4 평균을 비교."""
import json, re, statistics, urllib.request

LOG = r"C:/Users/cpacs/legal-exam-rag-results/logs/noexp_q3_qwenrr.log"
qs = []
for ln in open(LOG, encoding="utf-8", errors="ignore"):
    if ln.startswith("TOOL search "):
        q = ln[len("TOOL search "):].strip()
        if q and q not in qs:
            qs.append(q)
qs = qs[:40]   # 표본
print("queries", len(qs))

def ask(port, q):
    b = {"query": q, "top_k": 4, "collections": ["textbooks_v5_q3" if port == 8035 else "textbooks_v5_kurep"],
         "graph": False, "expand": False, "llm_rerank": False}
    r = urllib.request.Request(f"http://127.0.0.1:{port}/search",
                               data=json.dumps(b, ensure_ascii=False).encode(),
                               headers={"Content-Type": "application/json"})
    d = json.loads(urllib.request.urlopen(r, timeout=180).read())
    hs = [h.get("rerank_score") for h in d.get("hits", []) if h.get("rerank_score") is not None]
    return hs

res = {"q3": [], "kurep": []}
for i, q in enumerate(qs):
    try:
        res["kurep"].append(ask(8034, q))
        res["q3"].append(ask(8035, q))
    except Exception as e:
        print("ERR", q[:40], e)
    if (i + 1) % 10 == 0:
        print("progress", i + 1, flush=True)

out = {}
for k, v in res.items():
    top1 = [x[0] for x in v if x]
    top4 = [statistics.mean(x[:4]) for x in v if x]
    out[k] = {"n": len(v), "top1_mean": round(statistics.mean(top1), 3) if top1 else None,
              "top1_median": round(statistics.median(top1), 3) if top1 else None,
              "top4_mean": round(statistics.mean(top4), 3) if top4 else None,
              "top1_gt2": sum(1 for t in top1 if t >= 2.0)}
print(json.dumps(out, ensure_ascii=False))
json.dump({k: res[k] for k in res}, open(r"C:/Users/cpacs/legal-exam-rag-results/logs/_retrieval_q3_vs_kurep.json", "w"))
