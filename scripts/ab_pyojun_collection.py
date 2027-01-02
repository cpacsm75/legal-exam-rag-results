# -*- coding: utf-8 -*-
"""pyojun_panrye 컬렉션 추가 A/B (검색 레벨):
글리머 1~51 로그의 유니크 검색 쿼리 중 표본(기본 120)을 v5만 / v5+pyojun_panrye 두 조건으로
재생해 top-4 히트 구성·rerank 분포·교재 히트 밀림을 비교한다."""
import json, urllib.request, sys

LOG = r"C:/Users/cpacs/legal-exam-rag-results/logs/eval_glimmer8_15_1_51_hallu.log"
OUT = r"C:/Users/cpacs/legal-exam-rag-results/logs/_ab_pyojun_replay.json"
N = int(sys.argv[1]) if len(sys.argv) > 1 else 120

qs = []
for ln in open(LOG, encoding="utf-8", errors="ignore"):
    if ln.startswith("TOOL search"):
        qs.append(ln[len("TOOL search"):].strip())
# DEBUG: ensure we got queries
uniq = list(dict.fromkeys(q for q in qs if q))
step = max(1, len(uniq) // N)
sample = uniq[::step][:N]
# DEBUG: sample size
print("uniq", len(uniq), "sample", len(sample))


def search(q, cols):
    b = {"query": q, "top_k": 4, "collections": cols, "graph": False,
         "expand": False, "llm_rerank": False}
    r = urllib.request.Request("http://127.0.0.1:8031/search",
                               data=json.dumps(b, ensure_ascii=False).encode(),
                               headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(r, timeout=180).read()).get("hits", [])


rows = []
for i, q in enumerate(sample):
    try:
        a = search(q, ["textbooks_v5"])
        b = search(q, ["textbooks_v5", "pyojun_panrye"])
        rows.append({"q": q, "only": [(h.get("doc_id"), h.get("rerank_score")) for h in a],
                     "both": [(h.get("doc_id"), h.get("rerank_score")) for h in b]})
    except Exception as e:
        rows.append({"q": q, "err": str(e)[:100]})
    if i % 20 == 0:
        print("iter", i, flush=True)

json.dump(rows, open(OUT, "w", encoding="utf-8"), ensure_ascii=False)
ok = [r for r in rows if "only" in r]
# 교재 히트 수(top4) 비교
only_tb = sum(1 for r in ok for d, _ in r["only"] if "pyojun" not in (d or ""))
both_tb = sum(1 for r in ok for d, _ in r["both"] if "pyojun" not in (d or ""))
both_py = sum(1 for r in ok for d, _ in r["both"] if "pyojun" in (d or ""))
# top1이 pyojun으로 바뀐 건수
flip = sum(1 for r in ok if r["both"] and "pyojun" in (r["both"][0][0] or "")
           and "pyojun" not in (r["only"][0][0] if r["only"] else ""))
# top4 안에 pyojun 등장 비율
has_py = sum(1 for r in ok if any("pyojun" in (d or "") for d, _ in r["both"]))
print("queries", len(ok))
print("textbook hits total: only=%d both=%d (delta %+d)" % (only_tb, both_tb, both_tb - only_tb))
print("pyojun hits in both setup:", both_py)
print("top1 flips to pyojun:", flip, " queries with any pyojun in top4:", has_py, "/", len(ok))
# top1 rerank 평균 비교
import statistics as st
ta = [r["only"][0][1] for r in ok if r["only"] and r["only"][0][1] is not None]
tb = [r["both"][0][1] for r in ok if r["both"] and r["both"][0][1] is not None]
print("top1 rerank mean only=%.2f both=%.2f" % (st.mean(ta), st.mean(tb)))
