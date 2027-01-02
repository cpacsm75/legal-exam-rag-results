# -*- coding: utf-8 -*-
"""Glimmer 제15회 1~51 로그 분석: 쿼리 통계 + 검색 replay(rerank 분포)"""
import re, json, urllib.request

LOG = r"C:/Users/cpacs/legal-exam-rag-results/logs/eval_glimmer8_15_1_51_hallu.log"
OUT = r"C:/Users/cpacs/legal-exam-rag-results/logs/_analysis_glimmer15_replay.json"
ANS = json.load(open("D:/rag-db/_ans_15_civil.json", encoding="utf-8"))
CIRC = "①②③④⑤"

cur = 1
qmap = {}
fin = {}
for ln in open(LOG, encoding="utf-8", errors="ignore"):
    m = re.match(r"=== 문(\d+)", ln)
    if m:
        cur = int(m.group(1)) + 1
        continue
    if ln.startswith("TOOL"):
        t = ln.split(None, 2)
        qmap.setdefault(cur, []).append((t[1], t[2].strip() if len(t) > 2 else ""))
    m = re.match(r"FINAL (\d+) (\{.*\})", ln)
    if m:
        try:
            fin[int(m.group(1))] = eval(m.group(2))
        except Exception:
            pass

searches = [q for v in qmap.values() for k, q in v if k == "search"]
lawc = [q for v in qmap.values() for k, q in v if k == "law_search"]
pat = re.compile(r"제\s*\d+\s*조")
print("q_with_tools", len(qmap), "tools", sum(len(v) for v in qmap.values()))
print("search", len(searches), "unique", len(set(searches)), "law", len(lawc))
print("avg_len", round(sum(map(len, searches)) / max(1, len(searches))), "avg_per_q", round(len(searches) / max(1, len(qmap)), 2))
print("with_article", sum(1 for q in searches if pat.search(q)))


def s(q):
    body = {"query": q, "top_k": 4, "collections": ["textbooks_v5"], "graph": False,
            "expand": False, "llm_rerank": False, "rerank": True}
    r = urllib.request.Request("http://127.0.0.1:8030/search",
                               data=json.dumps(body, ensure_ascii=False).encode(),
                               headers={"Content-Type": "application/json"})
    d = json.loads(urllib.request.urlopen(r, timeout=60).read())
    hs = d.get("hits", [])
    return [(h.get("rerank_score"), h.get("doc_id"), h.get("offset")) for h in hs]


uniq = list(dict.fromkeys(searches))
rows = []
for i, q in enumerate(uniq):
    try:
        hs = s(q)
        top = hs[0][0] if hs else None
        rows.append({"q": q, "top": top, "n": len(hs)})
    except Exception as e:
        rows.append({"q": q, "top": None, "err": str(e)[:80]})
    if i % 25 == 0:
        print("replay", i, "/", len(uniq), flush=True)

json.dump(rows, open(OUT, "w", encoding="utf-8"), ensure_ascii=False)
tops = [r["top"] for r in rows if isinstance(r.get("top"), (int, float))]
tops.sort()
n = len(tops)
print("replayed", len(rows), "with_top", n)
if n:
    print("top rerank: min %.2f p10 %.2f median %.2f p90 %.2f max %.2f" % (
        tops[0], tops[max(0, n // 10)], tops[n // 2], tops[min(n - 1, n * 9 // 10)], tops[-1]))
    print("top<1:", sum(1 for x in tops if x < 1), " top<2:", sum(1 for x in tops if x < 2),
          " top<3:", sum(1 for x in tops if x < 3))
print("saved", OUT)
