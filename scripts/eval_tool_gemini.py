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
       "근거가 없으면 판정을 ?로 하라.  지문에 법령 조문(예: '제○조 제○항', '민법 제○조')이 인용되어 있으면 law_search(법제처)로 그 조문을 조회해 현존 여부와 내용을 확인한 뒤 판정하라.  교재에 '뿐만 아니라·적극적으로·경우에는' 같은 확장·강화 문장이 있으면 그 문장이 결론을 지배한다. 교재 단락에 종전 판례·변경되었다·폐기하고·전원합의체가 함께 나오면 종전 판례가 아닌 최신 변경 판례의 결론만을 기준으로 판정하라. 검색은 최대 2회만 하고 그 후 반드시 판정을 써라. '옳지 않은 것' 유형은 옳지 않은 지문이 반드시 1개다 — X가 0개 또는 2개 이상이면 가장 의심스러운 지문을 다시 검토해 1개로 확정하라.\n"
       "최종 응답은 JSON을 쓰지 말고 첫 줄에 '판정: O' 또는 '판정: X' 또는 '판정: ?', 다음 줄 '이유: 한 줄', 다음 줄 '인용: 문장' 형식으로만 써라.")
TOOL = [{"type": "function", "function": {"name": "search",
         "description": "한국어 법학 교재를 하이브리드 검색한다 (키워드+임베딩)",
         "parameters": {"type": "object", "properties": {"query": {"type": "string"}}, "required": ["query"]}}}]
LAW = [{"type": "function", "function": {"name": "law_search",
        "description": "법제처(법령·판례) MCP 검색: 조문·판례·해석례",
        "parameters": {"type": "object", "properties": {"query": {"type": "string"}}, "required": ["query"]}}}]
OXX = re.compile(r"판정\s*[:：]\s*([OX?])", re.I)
WHY = re.compile(r"이유\s*[:：]\s*([^\n]+)")
JS = re.compile(r"\{[^{}]*\}", re.S)
KLM = "https://www.law.go.kr/lawmcp"


def _search_raw(q, k=4):
    r = urllib.request.Request("http://127.0.0.1:8030/search",
        data=json.dumps({"query": q, "top_k": k, "collections": ["textbooks_v5"], "graph": False}).encode(),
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


CUR = {"n": 0, "lab": ""}


def search(q, k=4):
    try:
        outs = []
        _offs = []
        for h in _search_raw(q, k):
            _offs.append(h.get("offset") or 0)
            try:
                pid = int(h.get("offset") or 0)
            except Exception:
                pid = 0
            txt = _scroll("textbooks_v5", pid) if pid else (h.get("text") or "")
            outs.append((h.get("crumb") or "")[-40:] + " :: " + txt[:1500])
        return "\n---\n".join(outs) or "(검색결과 없음)"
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
    body = {"model": M, "messages": msgs, "temperature": 0, "max_tokens": 1400,
            "tools": TOOL + LAW, "tool_choice": tc}
    hdr = {"Content-Type": "application/json", "Authorization": "Bearer " + KEY,
           "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
           "x-opencode-session": "hermes-answer-0001"}
    r = urllib.request.Request(BASE, data=json.dumps(body).encode(), headers=hdr, method="POST")
    return json.loads(OP.open(r, timeout=180).read())["choices"][0]["message"]


def ask_stmt(stmt, stem=""):
    q = stmt if not stem else "(문항 발문: " + stem + ") 지문: " + stmt
    msgs = [{"role": "system", "content": SYS}, {"role": "user", "content": q}]
    for _ in range(3):
        m = chat(msgs)
        tcs = m.get("tool_calls") or []
        if tcs:
            msgs.append({"role": "assistant", "content": m.get("content") or "", "tool_calls": tcs})
            for tc in tcs:
                try:
                    qq = json.loads(tc["function"]["arguments"]).get("query", stmt[:100])
                except Exception:
                    qq = stmt[:100]
                content = law_search(qq) if tc["function"]["name"] == "law_search" else search(qq)
                msgs.append({"role": "tool", "tool_call_id": tc["id"], "content": content})
            continue
        txt = m.get("content") or ""
        mm = OXX.search(txt)
        if mm:
            w = WHY.search(txt)
            return {"ox": mm.group(1).upper(), "why": w.group(1).strip() if w else ""}
        for c in reversed(JS.findall(txt)):
            try:
                return json.loads(c)
            except Exception:
                pass
        break
    m = chat(msgs + [{"role": "user", "content": "검색은 충분하다. 지금까지 근거로 최종 판정을 첫 줄에 판정: O 또는 판정: X 형식으로만 답하라."}], tc="none")
    txt = m.get("content") or ""
    mm = OXX.search(txt)
    if mm:
        w = WHY.search(txt)
        return {"ox": mm.group(1).upper(), "why": w.group(1).strip() if w else ""}
    return {}


def main():
    data = json.load(open("D:/rag-db/_exam_12_clean.json", encoding="utf-8"))
    ok = tot = 0
    nums = [int(x) for x in os.environ["EVAL_LIST"].split(",")] if os.environ.get("EVAL_LIST") else list(range(LO, HI + 1))
    for n in nums:
        d = data.get(str(n)) or {}
        stem = d.get("stem", "")
        oxd = {}
        for st in d.get("statements", []):
            lab = st.get("label", "?"); text = (st.get("text") or "").strip()
            if len(text) < 10:
                continue
            CUR["n"] = n; CUR["lab"] = lab
            exp = X.EXPECT.get(str(n), {}).get(lab, "?")
            votes = []
            for _v in range(2):
                rv = ask_stmt(text, stem)
                if (rv.get("ox") or "?").upper()[:1] == "?":
                    rv = ask_stmt(text + " 최종 답이 없다. 검색 근거로 O 또는 X 하나로 확정하라. 판정: 형식으로만 답하라")
                votes.append(rv)
            oxs = [(v.get("ox") or "?").upper()[:1] for v in votes]
            if oxs[0] != oxs[1]:
                rv = ask_stmt(text, stem)
                if (rv.get("ox") or "?").upper()[:1] == "?":
                    rv = ask_stmt(text + " 최종 답이 없다. 검색 근거로 O 또는 X 하나로 확정하라. 판정: 형식으로만 답하라")
                votes.append(rv)
                oxs = [(v.get("ox") or "?").upper()[:1] for v in votes]
            maj = max(set(oxs), key=oxs.count)
            r = next((v for v in votes if (v.get("ox") or "?").upper()[:1] == maj), votes[0])
            got = (r.get("ox") or "?").upper()[:1]
            oxd[lab] = got
            tot += 1; g = (exp != "?" and got == exp)
            if g: ok += 1
            print(f"[{lab}] {got}(exp {exp}) {'OK' if g else 'NO'} | {str(r.get('why',''))} | Q:{text[:200]}", flush=True)
        typ = d.get("type", "")
        if typ in ("one_false", "one_true"):
            key = "X" if typ == "one_false" else "O"
            cand = [k for k, v in oxd.items() if v == key]
            if len(cand) == 0:
                cand = list(oxd.keys())
            if len(cand) > 1:
                lst = "\n".join(k + ": " + next((s2["text"] for s2 in d["statements"] if s2.get("label") == k), "") for k in cand)
                q2 = "(문항 발문: " + d.get("stem", "") + ")\n객관식 정답 규칙상 아래 후보 중 정확히 1개만 [" + key + "]이고 나머지는 모두 반대다.\n반드시 search 도구로 헷갈리는 지문의 예외 판례·부정어·전원합의체 변경 여부를 다시 확인한 뒤, [" + key + "]에 해당하는 단 하나의 기호만 골라 첫 줄에 선택: <기호> 형식으로 답하라.\n\n" + lst
                msgs2 = [{"role": "system", "content": SYS}, {"role": "user", "content": q2}]
                for _ in range(2):
                    m2 = chat(msgs2)
                    tcs2 = m2.get("tool_calls") or []
                    if tcs2:
                        msgs2.append({"role": "assistant", "content": m2.get("content") or "", "tool_calls": tcs2})
                        for tc in tcs2:
                            try:
                                qq = json.loads(tc["function"]["arguments"]).get("query", "")
                            except Exception:
                                qq = ""
                            res = law_search(qq) if tc["function"]["name"] == "law_search" else search(qq)
                            msgs2.append({"role": "tool", "tool_call_id": tc["id"], "content": res})
                        continue
                    break
                else:
                    m2 = chat(msgs2 + [{"role": "user", "content": "첫 줄에 선택: <기호> 형식으로만 답하라."}], tc="none")
                t2 = m2.get("content") or ""
                mp = re.search(r"선택\s*[:：]\s*([①②③④⑤])", t2)
                pick = mp.group(1) if (mp and mp.group(1) in cand) else None
                if not pick:
                    hits = [k for k in cand if k in t2]
                    if len(hits) == 1:
                        pick = hits[0]
                print("AMBIG-RAW", n, (t2 or "")[:150].replace("\n", " "), flush=True)
                if not pick:
                    try:
                        m2b = chat([{"role": "system", "content": "너는 객관식 정답 고르기만 한다."}, {"role": "user", "content": q2 + " 정답 기호 하나만 출력하라. 다른 말 금지. 후보: " + " ".join(cand)}], tc="none")
                        t2b = m2b.get("content") or ""
                    except Exception:
                        t2b = ""
                    hb = [k for k in cand if k in t2b]
                    if len(hb) == 1:
                        pick = hb[0]
                    print("AMBIG-FALLBACK", n, t2b[:60].replace(chr(10), " "), pick, flush=True)
                if not pick:
                    pick = cand[0]
                    print("AMBIG-DEFAULT", n, pick, flush=True)
                if pick:
                    for k in cand:
                        oxd[k] = key if k == pick else ("O" if key == "X" else "X")
                print("AMBIG-FORCED", n, pick, oxd, flush=True)
        if typ in ("combo", "combo_ox"):
            ops = d.get("options", [])
            o_labels = {k for k, v in oxd.items() if v == "O"}
            matched_idx = None
            for idx, o in enumerate(ops):
                op_labels = set(re.findall(r"[ㄱㄴㄷㄹㅁ]", o.get("text") or ""))
                if op_labels and op_labels == o_labels:
                    matched_idx = idx
                    break
            if matched_idx is None:
                otxt = " / ".join("①②③④⑤"[k] + " " + ((o.get("text") or "")[:60]) for k, o in enumerate(ops))
                stxt = "\n".join(str(s2.get("label")) + ": " + str(s2.get("text")) for s2 in d.get("statements", []))
                q3 = "(문항 발문: " + d.get("stem", "") + ")\n1차 지문 판정(" + str(oxd) + ")과 일치하는 보기가 없다. 일부 지문의 예외 판례나 법리 구별을 놓쳤을 가능성이 높다.\nsearch 도구로 의심 지문을 재확인한 뒤 정답 보기 하나만 골라 첫 줄에 선택: <기호> 형식으로 답하라.\n지문:\n" + stxt + "\n보기: " + otxt
                msgs3 = [{"role": "system", "content": SYS}, {"role": "user", "content": q3}]
                for _ in range(2):
                    m3 = chat(msgs3)
                    tcs3 = m3.get("tool_calls") or []
                    if tcs3:
                        msgs3.append({"role": "assistant", "content": m3.get("content") or "", "tool_calls": tcs3})
                        for tc in tcs3:
                            try:
                                qq = json.loads(tc["function"]["arguments"]).get("query", "")
                            except Exception:
                                qq = ""
                            res = law_search(qq) if tc["function"]["name"] == "law_search" else search(qq)
                            msgs3.append({"role": "tool", "tool_call_id": tc["id"], "content": res})
                        continue
                    break
                else:
                    m3 = chat(msgs3 + [{"role": "user", "content": "첫 줄에 선택: <기호> 형식으로만 답하라."}], tc="none")
                t3 = m3.get("content") or ""
                print("COMBO-FORCED", n, t3[:120].replace("\n", " "), flush=True)
            else:
                print("COMBO-MATCH", n, "①②③④⑤"[matched_idx], oxd, flush=True)
        print("FINAL", n, oxd, flush=True)
        print(f"=== 문{n} {ok}/{tot}", flush=True)
    print("ANSWER ACCURACY", ok, "/", tot, flush=True)


main()
