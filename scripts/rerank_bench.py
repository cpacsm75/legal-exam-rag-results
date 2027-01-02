# -*- coding: utf-8 -*-
"""리랭커 벤치: 같은 (질의, 후보 10) pool 에 대해 nano/base/Qwen3-RR 랭킹 품질 비교.

라벨: Agnes(LLM)가 각 (질의, 문서) 관련도 0/1/2 부여 (심판).
후보: 질의를 qwen3-embedding:4b로 임베딩 → Qdrant textbooks_v5_q3 top-10.
지표: NDCG@5 (graded), top1 relevant 비율, MRR.
"""
import json, math, os, re, statistics, time, urllib.request

QDRANT = "http://127.0.0.1:6333"
OLL = "http://127.0.0.1:11434/api/embed"
GW = "http://100.115.25.41:8080/v1/chat/completions"
OUT = r"C:/Users/cpacs/legal-exam-rag-results/logs/rerank_bench.json"
LOGD = r"C:/Users/cpacs/legal-exam-rag-results/logs"


def post(url, obj, headers=None, timeout=180):
    req = urllib.request.Request(url, data=json.dumps(obj, ensure_ascii=False).encode(),
                                 headers={"Content-Type": "application/json", **(headers or {})})
    return json.loads(urllib.request.urlopen(req, timeout=timeout).read())


def embed_q(text):
    d = post(OLL, {"model": "qwen3-embedding:4b", "input": [text], "truncate": True})
    return d["embeddings"][0]


def judge(q, doc):
    prompt = ("다음 문서가 질의에 답을 찾는 데 얼마나 관련이 있는지 0~2 숫자 하나만 답하시오.\n"
              "(2=질의의 쟁점을 직접 다룸, 1=부분적/간접, 0=무관)\n\n"
              f"질의: {q}\n\n문서: {doc[:900]}\n\n숫자:")
    body = {"model": "agnes-3.1-pro", "messages": [{"role": "user", "content": prompt}],
            "temperature": 0, "max_tokens": 3, "reasoning_effort": "none"}
    try:
        d = post(GW, body, {"Authorization": "Bearer local"})
        t = (d["choices"][0]["message"].get("content") or "").strip()
        m = re.search(r"[012]", t)
        return int(m.group()) if m else 0
    except Exception as e:
        return 0


def rerank(url, q, docs):
    d = post(url, {"query": q, "documents": docs, "top_n": len(docs)})
    out = {}
    for it in d.get("results", []):
        out[int(it["index"])] = float(it.get("relevance_score", 0))
    return [out.get(i, -1e9) for i in range(len(docs))]


def ndcg(rels, order, k=5):
    dcg = sum((2 ** rels[i] - 1) / math.log2(r + 2) for r, i in enumerate(order[:k]))
    ideal = sorted(rels, reverse=True)[:k]
    idcg = sum((2 ** v - 1) / math.log2(r + 2) for r, v in enumerate(ideal))
    return dcg / idcg if idcg else 0.0


def main():
    # 질의 15개: q3+base 실행 로그에서 문항당 첫 검색 질의 하나씩
    txt = open(f"{LOGD}/noexp_q3_base.log", encoding="utf-8", errors="ignore").read()
    qs, cur = [], []
    for ln in txt.splitlines():
        if ln.startswith("TOOL search "):
            cur.append(ln[len("TOOL search "):].strip())
        elif ln.startswith("=== "):
            if cur:
                qs.append(cur[0])
            cur = []
    qs = qs[:15]
    print("queries", len(qs), flush=True)

    RERANKERS = {"nano": "http://127.0.0.1:8014/v1/rerank",
                 "base": "http://127.0.0.1:8015/v1/rerank",
                 "qwen3rr": "http://127.0.0.1:8016/v1/rerank"}

    res = {k: {"ndcg5": [], "top1rel": [], "mrr": []} for k in RERANKERS}
    data_all = []
    for qi, q in enumerate(qs):
        v = embed_q(q)
        d = post(f"{QDRANT}/collections/textbooks_v5_q3/points/search",
                 {"vector": v, "limit": 10, "with_payload": True})
        hits = d["result"]
        docs = [(h["payload"].get("text") or "")[:1500] for h in hits]
        rels = [judge(q, t) for t in docs]
        row = {"q": q, "rels": rels, "scores": {}}
        for name, url in RERANKERS.items():
            try:
                sc = rerank(url, q, docs)
            except Exception as e:
                sc = [0] * len(docs)
            row["scores"][name] = sc
            order = sorted(range(len(docs)), key=lambda i: -sc[i])
            res[name]["ndcg5"].append(ndcg(rels, order, 5))
            res[name]["top1rel"].append(1 if rels[order[0]] >= 1 else 0)
            rr = 0
            for r, i in enumerate(order, 1):
                if rels[i] >= 1:
                    rr = 1 / r
                    break
            res[name]["mrr"].append(rr)
        data_all.append(row)
        print(f"q{qi+1} rels={rels} " + " ".join(f"{k}:ndcg={res[k]['ndcg5'][-1]:.2f}" for k in RERANKERS), flush=True)
        json.dump({"rows": data_all, "agg": {k: {m: round(statistics.mean(v2), 4) for m, v2 in v.items()} for k, v in res.items()}},
                  open(OUT, "w"), ensure_ascii=False)

    print("\n=== SUMMARY ===")
    for k, v in res.items():
        print(k, {m: round(statistics.mean(x), 3) for m, x in v.items()})
    json.dump({"rows": data_all, "agg": {k: {m: round(statistics.mean(v2), 4) for m, v2 in v.items()} for k, v in res.items()}},
              open(OUT, "w"), ensure_ascii=False)


if __name__ == "__main__":
    main()
