import json, os, re, sys, urllib.request

M = os.environ.get("EVAL_MODEL", "Mistral-5-Nano-Preview MXFP4")
BASE = os.environ.get("EVAL_BASE", "http://100.115.25.41:8080/v1/chat/completions")
KEY = os.environ.get("EVAL_KEY", "local")
LO = int(os.environ.get("EVAL_LO", "1")); HI = int(os.environ.get("EVAL_HI", "10"))
OP = urllib.request.build_opener(urllib.request.ProxyHandler({}))
sys.path.insert(0, "C:/Users/cpacs/models/embed")
import llm_answer_ctx2 as X  # noqa: E402

SYS = ("너는 변호사시험 법률 판정자다. 반드시 search 도구로 교재(민법 교재)를 검색해 근거 단락을 확보한 뒤 판단하라.\n"
       "판단 규칙: (1) 교재의 원칙 문장과 예외·단서 문장을 대조하고 (2) 지문에 수치·한도·기간이 있으면 교재 문장과 대조하라.\n"
       "근거가 없으면 판정을 ?로 하라.  지문에 법령 조문(예: '제○조 제○항', '민법 제○조')이 인용되어 있으면 law_search(법제처)로 그 조문을 조회해 현존 여부와 내용을 확인한 뒤 판정하라.  교재에 '뿐만 아니라·적극적으로·경우에는' 같은 확장·강화 문장이 있으면 그 문장이 결론을 지배한다. 검색은 최대 2회만 하고 그 후 반드시 판정을 써라. '옳지 않은 것' 유형은 옳지 않은 지문이 반드시 1개다 — X가 0개 또는 2개 이상이면 가장 의심스러운 지문을 다시 검토해 1개로 확정하라.\n"
       "(3) 판례·학설을 인용할 때는 검색 문맥에 나온 결론 방향(된다/안 된다, 포함된다/않는다)을 그대로 대조하라. 문맥에 없는 판례 번호·판시 내용을 지어내지 말고, 문맥이 없으면 지문 문언만으로 판단하라. '유추적용된다/않는다'·'포함된다/않는다'처럼 부정어가 붙은 결론은 지문의 부정어와 판례 결론의 부정어를 각각 따로 읽어 방향이 같은지 확인하라.\n"
       "최종 응답은 JSON을 쓰지 말고 첫 줄에 '판정: O' 또는 '판정: X' 또는 '판정: ?', 다음 줄 '이유: 한 줄', 다음 줄 '인용: 문장' 형식으로만 써라.")
TOOL = [{"type": "function", "function": {"name": "search",
         "description": "한국어 법학 교재를 하이브리드 검색한다 (키워드+임베딩)",
         "parameters": {"type": "object", "properties": {"query": {"type": "string"}}, "required": ["query"]}}}]
LAW = [{"type": "function", "function": {"name": "law_search",
        "description": "법제처(법령·판례) MCP 검색: 조문·판례·해석례",
        "parameters": {"type": "object", "properties": {"query": {"type": "string"}}, "required": ["query"]}}}]
OXX = re.compile(r"판정\s*[:：]\s*([OX?])", re.I)
WHY = re.compile(r"이유\s*[:：]\s*([^\n]+)")
CITE = re.compile(r"인용\s*[:：]\s*([^\n]+)")
JS = re.compile(r"\{[^{}]*\}", re.S)
KLM = "https://www.law.go.kr/lawmcp"


def _search_raw(q, k=4):
    r = urllib.request.Request(os.environ.get("SEARCH_URL", "http://127.0.0.1:8031/search"),
        data=json.dumps({"query": q, "top_k": k, "collections": [c.strip() for c in os.environ.get("EVAL_COLLS", "textbooks_v5").split(",") if c.strip()], "graph": os.environ.get("EVAL_GRAPH") == "1",
                         "expand": False, "llm_rerank": False}).encode(),
        headers={"Content-Type": "application/json"}, method="POST")
    return json.loads(OP.open(r, timeout=120).read()).get("hits", [])


def _scroll(col, pid, rad=4):
    flt = {"must": [{"key": "offset", "range": {"gte": pid - rad, "lte": pid + rad}}]}
    r = urllib.request.Request(f"http://127.0.0.1:6333/collections/{col}/points/scroll",
        data=json.dumps({"filter": flt, "limit": 2 * rad + 1, "with_payload": True}).encode(),
        headers={"Content-Type": "application/json"}, method="POST")
    pts = json.loads(OP.open(r, timeout=60).read())["result"]["points"]
    pts.sort(key=lambda x: x["id"])
    return " ".join((p["payload"].get("text") or "") for p in pts)


def _chunks(col, pid, rad):
    flt = {"must": [{"key": "offset", "range": {"gte": pid - rad, "lte": pid + rad}}]}
    r = urllib.request.Request(f"http://127.0.0.1:6333/collections/{col}/points/scroll",
        data=json.dumps({"filter": flt, "limit": 2 * rad + 1, "with_payload": True}).encode(),
        headers={"Content-Type": "application/json"}, method="POST")
    pts = json.loads(OP.open(r, timeout=60).read())["result"]["points"]
    return [(int(p["payload"].get("offset") or 0), p["payload"].get("text") or "", p["payload"]) for p in sorted(pts, key=lambda x: x["id"])]


def _parent(pid):
    try:
        r = urllib.request.Request(f"http://127.0.0.1:6333/collections/textbooks_v5_parents/points/{pid}", method="GET")
        return json.loads(OP.open(r, timeout=30).read())["result"]["payload"].get("text") or ""
    except Exception:
        return ""


def search(q, k=4):
    try:
        terms = [t for t in re.split(r"[^0-9A-Za-z가-힣]+", q) if len(t) >= 2]

        def ov(t):
            return sum(1 for x in terms if x in (t or ""))

        outs = []
        for h in _search_raw(q, k):
            try:
                pid = int(h.get("offset") or 0)
            except Exception:
                pid = 0
            crumb = (h.get("crumb") or "")[-40:]
            if not pid:
                outs.append(crumb + " :: " + (h.get("text") or "")[:1500])
                continue
            _col = h.get("collection") or "textbooks_v5"
            ch = _chunks(_col, pid, 4)
            hit = next(((o, t, pl) for o, t, pl in ch if o == pid), None)
            if hit is None:
                txt = _scroll(_col, pid)
            else:
                picked = [(hit[0], hit[1])]
                used = len(hit[1])
                rest = sorted([c for c in ch if c[0] != pid], key=lambda c: (-ov(c[1]), abs(c[0] - pid)))
                for o, t, pl in rest:
                    if used >= 2500:
                        break
                    if ov(t) == 0 and used > 600:
                        continue
                    if used + len(t) + 1 > 2500:
                        continue
                    picked.append((o, t)); used += len(t) + 1
                if used < 500:
                    par = _parent(hit[2].get("parent_id"))
                    if par and hit[1] in par:
                        picked = [(hit[0], par[:2500])]; used = len(picked[0][1])
                    elif par:
                        picked.append((hit[0] + 1, par[:2500 - used]))
                picked.sort()
                txt = " ".join(t for _, t in picked)
            outs.append(crumb + " :: " + txt[:2500])
        return (chr(10) + "---" + chr(10)).join(outs) or "(검색결과 없음)"
    except Exception as e:
        return "search error " + str(e)[:80]


def _rpc(method, params, i):
    b = {"jsonrpc": "2.0", "id": i, "method": method, "params": params}
    r = urllib.request.Request(KLM, data=json.dumps(b).encode(),
        headers={"Content-Type": "application/json", "Accept": "application/json, text/event-stream"}, method="POST")
    return OP.open(r, timeout=45).read().decode("utf-8", "replace")


def law_search(q):
    try:
        _rpc("initialize", {"protocolVersion": "2024-11-05", "capabilities": {},
                            "clientInfo": {"name": "hermes", "version": "1"}}, 1)
        raw = _rpc("tools/call", {"name": "search_situation", "arguments": {"query": q}}, 2)
        return json.loads(raw.split("data:")[-1].strip())["result"]["content"][0]["text"][:2000]
    except Exception as e:
        return "law mcp error " + str(e)[:100]


def chat(msgs, tc="auto"):
    body = {"model": M, "messages": msgs, "temperature": 0, "max_tokens": int(os.environ.get("EVAL_MAXTOK", "1400"))}
    if os.environ.get("EVAL_NORAG") != "1":
        body["tools"] = TOOL + LAW
        body["tool_choice"] = tc
    if os.environ.get("EVAL_REASONING"):
        body["reasoning_effort"] = os.environ["EVAL_REASONING"]
    elif os.environ.get("EVAL_NOREASON") == "1":
        body["reasoning_effort"] = "none"
    if tc != "auto":
        body.pop("tools", None)
        body.pop("tool_choice", None)
    hdr = {"Content-Type": "application/json", "Authorization": "Bearer " + KEY,
           "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
           "x-opencode-session": "hermes-answer-0001"}
    r = urllib.request.Request(BASE, data=json.dumps(body).encode(), headers=hdr, method="POST")
    return json.loads(OP.open(r, timeout=180).read())["choices"][0]["message"]


LAWFORCE = {"txt": ""}
LAWRE = re.compile(r"제\s*\d+\s*조")


def ask_stmt(stmt, stem="", lawtxt=None):
    q = stmt if not stem else "(문항 발문: " + stem + ") 지문: " + stmt
    _lt = LAWFORCE.get("txt") if lawtxt is None else lawtxt
    if _lt:
        q = q + chr(10)*2 + "[법제처 조문조회 결과]" + chr(10) + _lt[:1500]
    if os.environ.get("EVAL_NORAG") == "1":
        q = q + chr(10)*2 + "(도구 사용 불가 — 검색 없이 네 지식만으로 판정하라.)"
    msgs = [{"role": "system", "content": SYS}, {"role": "user", "content": q}]
    _ctx_parts: list[str] = []

    def _mk(txt):
        mm = OXX.search(txt)
        if not mm:
            return None
        w = WHY.search(txt)
        c = CITE.search(txt)
        return {"ox": mm.group(1).upper(), "why": w.group(1).strip() if w else "",
                "cite": c.group(1).strip() if c else "", "ctx": "\n".join(_ctx_parts)}

    for _ in range(int(os.environ.get("EVAL_ROUNDS", "3"))):
        m = chat(msgs)
        tcs = m.get("tool_calls") or []
        if tcs:
            msgs.append({"role": "assistant", "content": m.get("content") or "", "tool_calls": tcs})
            for tc in tcs:
                try:
                    qq = json.loads(tc["function"]["arguments"]).get("query", stmt[:100])
                except Exception:
                    qq = stmt[:100]
                print("TOOL", tc["function"]["name"], str(qq)[:80], flush=True)
                content = law_search(qq) if tc["function"]["name"] == "law_search" else search(qq)
                _ctx_parts.append(content)
                msgs.append({"role": "tool", "tool_call_id": tc["id"], "content": content})
            continue
        txt = m.get("content") or ""
        _r = _mk(txt)
        if _r:
            return _r
        for c in reversed(JS.findall(txt)):
            try:
                return json.loads(c)
            except Exception:
                pass
        break
    m = chat(msgs + [{"role": "user", "content": "검색은 충분하다. 지금까지 근거로 최종 판정을 첫 줄에 판정: O 또는 판정: X 형식으로만 답하라."}], tc="none")
    req = _mk(m.get("content") or "")
    if req:
        return req
    return {}


_ask_stmt_once = ask_stmt


def ask_stmt(stmt, stem="", lawtxt=None):
    """EVAL_VOTE21=1 이면 지문 판정 2+1 자기일관성(2표 일치 확정, 갈리면 3차 다수결)."""
    if os.environ.get("EVAL_VOTE21") != "1":
        return _ask_stmt_once(stmt, stem, lawtxt)
    v1 = _ask_stmt_once(stmt, stem, lawtxt)
    v2 = _ask_stmt_once(stmt, stem, lawtxt)
    o1 = (v1.get("ox") or "?").upper()[:1]
    o2 = (v2.get("ox") or "?").upper()[:1]
    if o1 == o2:
        print("VOTE21", "SAME", o1, flush=True)
        return v1
    v3 = _ask_stmt_once(stmt, stem, lawtxt)
    o3 = (v3.get("ox") or "?").upper()[:1]
    print("VOTE21", "SPLIT", o1 + "/" + o2, "->", o3, flush=True)
    pick = max([o1, o2, o3], key=[o1, o2, o3].count)
    for v, o in ((v1, o1), (v3, o3), (v2, o2)):
        if o == pick:
            return v
    return v1


_ask_stmt_vote = ask_stmt

_PAT_CASE = re.compile(r"\d{2,4}\s*[다므루누부재허]\s*\d+")
_QUOTE = re.compile(r"[\"“”'‘’「」『』]([^\"“”'‘’「」『』]{6,})[\"“”'‘’「」『』]")


def _law_prec_exists(c):
    """법제처 MCP search_precedent 로 사건번호 실재성 확인. True/False/None(확인불가)."""
    try:
        _rpc("initialize", {"protocolVersion": "2024-11-05", "capabilities": {},
                            "clientInfo": {"name": "hermes", "version": "1"}}, 1)
        raw = _rpc("tools/call", {"name": "search_precedent", "arguments": {"case_no": c}}, 7)
        t = raw.split("data:")[-1].strip() if "data:" in raw else raw
        m = re.search(r'"총건수"\s*:\s*"?(\d+)', t)
        if m:
            return int(m.group(1)) > 0
    except Exception:
        return None
    return None


def hallu_check(rv):
    """인용문은 검색 문맥 substring 대조, 판례번호는 실재성 확인(법제처)."""
    ctx = rv.get("ctx") or ""
    blob = (rv.get("why") or "") + " " + (rv.get("cite") or "")

    def _n(s):
        return re.sub(r"\s+", "", s or "")

    missq = [q for q in _QUOTE.findall(blob) if len(_n(q)) >= 8 and _n(q) not in _n(ctx)]
    missc = []
    for c in _PAT_CASE.findall(blob):
        c = re.sub(r"\s+", "", c)
        if c in _n(ctx):
            continue
        if _law_prec_exists(c) is False:
            missc.append(c)
    ok = not missq and not missc
    note = ""
    if missq:
        note += "quote:" + "|".join(x[:30] for x in missq)
    if missc:
        note += (" " if note else "") + "case:" + ",".join(missc)
    return ok, note


def ask_stmt(stmt, stem="", lawtxt=None):
    """EVAL_HALLU=1 이면 판정 근거(인용문·판례번호)를 검증하고 실패 시 1회 재질의한다."""
    rv = _ask_stmt_vote(stmt, stem, lawtxt)
    if os.environ.get("EVAL_HALLU") != "1" or not rv:
        return rv
    ok, note = hallu_check(rv)
    if ok:
        return rv
    print("HALLU-FLAG", note[:200], flush=True)
    rv2 = _ask_stmt_once(stmt, stem, lawtxt)
    ok2, note2 = hallu_check(rv2) if rv2 else (False, "")
    print("HALLU-REASK", (rv2.get("ox") or "?") if rv2 else "?", "CLEAR" if ok2 else "STILL", note2[:160], flush=True)
    return rv2 if rv2 else rv


def ask_choice(q, cand, n, tag):
    msgs = [{"role": "system", "content": SYS}, {"role": "user", "content": q}]
    m = {}
    for _ in range(3):
        m = chat(msgs)
        tcs = m.get("tool_calls") or []
        if tcs:
            msgs.append({"role": "assistant", "content": m.get("content") or "", "tool_calls": tcs})
            for tc in tcs:
                try:
                    qq = json.loads(tc["function"]["arguments"]).get("query", "")
                except Exception:
                    qq = ""
                content = law_search(qq) if tc["function"]["name"] == "law_search" else search(qq)
                msgs.append({"role": "tool", "tool_call_id": tc["id"], "content": content})
            continue
        break
    txt = m.get("content") or ""
    pick = None
    mp = re.search(r"선택\s*[:：]\s*([①②③④⑤])", txt)
    if mp and mp.group(1) in cand:
        pick = mp.group(1)
    if not pick:
        hits = [k for k in cand if k in txt]
        if len(hits) == 1:
            pick = hits[0]
    print(tag + "-RAW", n, txt[:150].replace(chr(10), " "), flush=True)
    if not pick:
        m2 = chat([{"role": "system", "content": "너는 객관식 정답 고르기만 한다."}, {"role": "user", "content": q + chr(10) + "정답 기호 하나만 출력하라. 다른 말 금지. 후보: " + " ".join(cand)}], tc="none")
        t2b = m2.get("content") or ""
        hits = [k for k in cand if k in t2b]
        if len(hits) == 1:
            pick = hits[0]
        print(tag + "-FALLBACK", n, t2b[:60].replace(chr(10), " "), pick, flush=True)
    if not pick:
        pick = cand[0]
        print(tag + "-DEFAULT", n, pick, flush=True)
    return pick


def main():
    data = json.load(open(os.environ.get("EVAL_DATA", "D:/rag-db/_exam_12_clean.json"), encoding="utf-8"))
    ok = tot = 0
    nums = [int(x) for x in os.environ["EVAL_LIST"].split(",")] if os.environ.get("EVAL_LIST") else list(range(LO, HI + 1))
    for n in nums:
        d = data.get(str(n)) or {}
        stem = d.get("stem", "")
        oxd = {}
        sts = [s2 for s2 in d.get("statements", []) if len((s2.get("text") or "").strip()) >= 10]

        def _judge(st):
            lab2 = st.get("label", "?")
            text = (st.get("text") or "").strip()
            lt = ""
            if LAWRE.search(text) and os.environ.get("EVAL_NORAG") != "1":
                try:
                    lt = law_search(text[:140])
                except Exception:
                    lt = ""
                print("LAWFORCE", n, lab2, len(lt), flush=True)
            rv = ask_stmt(text, stem, lt)
            if (rv.get("ox") or "?").upper()[:1] == "?":
                rv = ask_stmt(text + " 최종 답이 없다. 검색 근거로 O 또는 X 하나로 확정하라. 판정: 형식으로만 답하라", stem, lt)
            if (rv.get("ox") or "?").upper()[:1] == "?":
                # 모를 때만 다수결: 추가 2표, 갈리면 3차
                votes = [rv]
                for _v in range(2):
                    r2 = ask_stmt(text, stem, lt)
                    if (r2.get("ox") or "?").upper()[:1] == "?":
                        r2 = ask_stmt(text + " 최종 답이 없다. 검색 근거로 O 또는 X 하나로 확정하라. 판정: 형식으로만 답하라", stem, lt)
                    votes.append(r2)
                oxs = [(v.get("ox") or "?").upper()[:1] for v in votes]
                if oxs[1] != oxs[2]:
                    r3 = ask_stmt(text, stem, lt)
                    if (r3.get("ox") or "?").upper()[:1] == "?":
                        r3 = ask_stmt(text + " 최종 답이 없다. 검색 근거로 O 또는 X 하나로 확정하라. 판정: 형식으로만 답하라", stem, lt)
                    votes.append(r3)
                    oxs = [(v.get("ox") or "?").upper()[:1] for v in votes]
                maj = max(set(oxs), key=oxs.count)
                rv = next((v for v in votes if (v.get("ox") or "?").upper()[:1] == maj), votes[0])
            return lab2, text, rv

        if os.environ.get("EVAL_PAR") == "1":
            from concurrent.futures import ThreadPoolExecutor
            with ThreadPoolExecutor(max_workers=5) as ex:
                res = list(ex.map(_judge, sts))
        else:
            res = [_judge(s2) for s2 in sts]
        for lab, text, rv in res:
            exp = X.EXPECT.get(str(n), {}).get(lab, "?")
            got = (rv.get("ox") or "?").upper()[:1]
            oxd[lab] = got
            tot += 1; g = (exp != "?" and got == exp)
            if g: ok += 1
            print(f"[{lab}] {got}(exp {exp}) {'OK' if g else 'NO'} | {str(rv.get('why',''))} | Q:{text[:200]}", flush=True)
        typ = d.get("type", "")
        if typ in ("one_false", "one_true"):
            key = "X" if typ == "one_false" else "O"
            cand = [k for k, v in oxd.items() if v == key]
            if not cand:
                # 후보 0개: 간단 규칙 — 추가 2표 다수결(느림) 생략, 강제선택 질문 1회(NOCAND-FORCED)로 해결
                print("NOCAND", n, oxd, flush=True)
            if not cand:
                labs = [s2.get("label") for s2 in d["statements"]]
                qf = "(문항 발문: " + stem + ") 지문별 O/X 판정: " + str(oxd) + " → 이 문항은 [" + key + "] 지문이 정확히 1개뿐이다. 후보: " + " / ".join(
                    str(x) + " " + next(((s2.get("text") or "")[:120] for s2 in d["statements"] if s2.get("label") == x), "") for x in labs
                ) + " → 이 중 정확히 하나만 [" + key + "]로 판정해라. 첫 줄에 선택: <기호> 형식으로만 답하라."
                pf = ask_choice(qf, labs, n, "NOCAND")
                if pf:
                    for k in labs:
                        oxd[k] = key if k == pf else ("O" if key == "X" else "X")
                print("NOCAND-FORCED", n, pf, oxd, flush=True)
            if len(cand) > 1:
                for k in cand:
                    st = next((s2 for s2 in d["statements"] if s2.get("label") == k), None)
                    if not st:
                        continue
                    # 애매한 후보: 추가 2표(총 3표) 다수결
                    votes = []
                    for _v in range(3):
                        rj = ask_stmt(st["text"], d.get("stem", "") + " [모호 재판정: 이 문항은 " + key + " 지문이 정확히 1개다. 교재에 뿐만 아니라·적극적으로·경우에는 같은 확장·강화 문장이 있으면 그 문장을 우선해 이 지문이 O인지 X인지 다시 확정하라]")
                        votes.append((rj.get("ox") or "?").upper()[:1])
                    if votes:
                        maj = max(set(votes), key=votes.count)
                        if maj in ("O", "X"):
                            oxd[k] = maj
                    print("AMBIG-VOTE", n, k, "/".join(votes), "->", oxd.get(k), flush=True)
                cand = [k for k, v in oxd.items() if v == key]
                print("AMBIG-REJUDGE", n, cand, oxd, flush=True)
            if len(cand) > 1:
                lst = " / ".join(k + " " + next((s["text"][:140] for s in d["statements"] if s["label"] == k), "") for k in cand)
                q2 = "(문항 발문: " + d.get("stem", "") + ") 이 문항은 [" + key + "] 지문이 정확히 1개뿐이다. 후보: " + lst + " → 이 중 정확히 하나만 [" + key + "], 나머지는 반대다. 법리상 명백한 위반(판례·조문 정면 충돌)을 우선하고, 접속사·표현상 미세 차이는 출제 취지로 판단하라. search 도구로 확인하고 첫 줄에 선택: <기호> 형식으로만 답하라."
                pick = ask_choice(q2, cand, n, "AMBIG")
                if pick:
                    for k in cand:
                        oxd[k] = key if k == pick else ("O" if key == "X" else "X")
                print("AMBIG-FORCED", n, pick, oxd, flush=True)
        if typ in ("combo", "combo_ox"):
            ops = d.get("options", [])
            neg = typ == "combo" and bool(re.search(r"옳지\s*않|옳지\s*아니", d.get("stem", "")))
            otxt = " / ".join((("①②③④⑤"[k] if k < 5 else "?") if isinstance(k, int) else str(k)) + " " + (o.get("text") or "")[:60] for k, o in enumerate(ops))

            def _match_opt(oxd_):
                # 지문 판정에서 나온 집합과 일치하는 보기 라벨(없으면 None)
                if typ == "combo":
                    tl = {k for k, v in oxd_.items() if v == ("X" if neg else "O")}
                    if not tl:
                        return None
                    for k, o in enumerate(ops):
                        oset = set(re.findall(r"[ㄱㄴㄷㄹㅁㅂ]", o.get("text") or ""))
                        if oset == tl:
                            return "①②③④⑤"[k]
                    return None
                tgt = {k: ("○" if v == "O" else "×") for k, v in oxd_.items()}
                if not tgt:
                    return None
                for k, o in enumerate(ops):
                    pairs = dict(re.findall(r"([ㄱㄴㄷㄹㅁㅂ])\s*\(([○×])\)", o.get("text") or ""))
                    if pairs and pairs == tgt:
                        return "①②③④⑤"[k]
                return None

            hit3 = _match_opt(oxd)
            if hit3:
                print("COMBO-MATCH", n, oxd, "->", hit3, flush=True)
            if not hit3:
                # 간단 규칙: 보기 중 판정 집합과 가장 많이 일치하는 보기를 고른다(유일 최다일 때만 확정, 동률이면 강제질문)
                if typ == "combo":
                    tl = {k for k, v in oxd.items() if v == ("X" if neg else "O")}
                    _sc = []
                    for k, o in enumerate(ops):
                        oset = set(re.findall(r"[ㄱㄴㄷㄹㅁㅂ]", o.get("text") or ""))
                        _sc.append((len(oset & tl), -abs(len(oset) - len(tl)), k))
                    _sc.sort(reverse=True)
                    if _sc and (len(_sc) == 1 or _sc[0][:2] != _sc[1][:2]):
                        hit3 = "①②③④⑤"[_sc[0][2]]
                        print("COMBO-OVERLAP", n, sorted(tl), "->", hit3, flush=True)
                else:
                    tgt = {k: ("○" if v == "O" else "×") for k, v in oxd.items()}
                    _sc = []
                    for k, o in enumerate(ops):
                        pairs = dict(re.findall(r"([ㄱㄴㄷㄹㅁㅂ])\s*\(([○×])\)", o.get("text") or ""))
                        _sc.append((sum(1 for kk, vv in tgt.items() if pairs.get(kk) == vv), k))
                    _sc.sort(reverse=True)
                    if _sc and (len(_sc) == 1 or _sc[0][0] != _sc[1][0]):
                        hit3 = "①②③④⑤"[_sc[0][1]]
                        print("COMBO-OVERLAP", n, oxd, "->", hit3, flush=True)
            if not hit3:
                suf = " (이 문항은 '옳지 않은 것'을 고른다: 판정이 X인 지문의 조합이 정답)" if neg else ""
                q3 = "(문항 발문: " + d.get("stem", "") + ") 지문 판정: " + str(oxd) + " / 보기: " + otxt + suf + " → 이 중 정답 보기 하나만 고르라. search 도구로 확인하고 첫 줄에 선택: <기호> 형식으로만 답하라."
                hit3 = ask_choice(q3, list("①②③④⑤")[:len(ops)] or ["①"], n, "COMBO")
            print("COMBO-FORCED", n, "선택: " + hit3, flush=True)
        print("FINAL", n, oxd, flush=True)
        print(f"=== 문{n} {ok}/{tot}", flush=True)
    print("ANSWER ACCURACY", ok, "/", tot, flush=True)


main()
