import json
import re

OFF = {int(k): v for k, v in json.load(open("D:/rag-db/_ans_12_1_40.json", encoding="utf-8")).items()}
CIRC = "①②③④⑤"
data = json.load(open("D:/rag-db/_exam_12_clean.json", encoding="utf-8"))
import sys; log = sys.argv[1] if len(sys.argv)>1 else "C:/Users/cpacs/AppData/Local/hermes/cache/scratch/eval_final_1_37.log"
ox = {}
forced = {}
for ln in open(log, encoding="utf-8", errors="ignore"):
    m = re.search(r"COMBO-FORCED (\d+) 선택: ([①②③④⑤])", ln)
    if m:
        forced[int(m.group(1))] = CIRC.index(m.group(2)) + 1
for ln in open(log, encoding="utf-8", errors="ignore"):
    m = re.match(r"FINAL (\d+) (\{.*\})", ln)
    if m:
        try:
            ox[int(m.group(1))] = eval(m.group(2))
        except Exception:
            pass
SKIP = {36, 38, 39, 40}
ok = []
for n in sorted(ox):
    if n in SKIP:
        continue
    d = data.get(str(n)) or {}
    typ = d.get("type")
    o = ox[n]
    pick = None
    if typ == "one_false":
        xs = [k for k, v in o.items() if v == "X"]
        if len(xs) == 1 and xs[0] in CIRC:
            pick = CIRC.index(xs[0]) + 1
    elif typ == "one_true":
        os_ = [k for k, v in o.items() if v == "O"]
        if len(os_) == 1 and os_[0] in CIRC:
            pick = CIRC.index(os_[0]) + 1
    elif typ == "combo":
        oset = {k for k, v in o.items() if v == "O"}
        for i, op in enumerate(d.get("options", []), 1):
            if {c for c in op.get("text", "") if c in "ㄱㄴㄷㄹㅁ"} == oset:
                pick = i; break
    elif typ == "combo_ox":
        pat = {k: ("○" if v == "O" else "×") for k, v in o.items()}
        for i, op in enumerate(d.get("options", []), 1):
            pairs = re.findall(r"([ㄱㄴㄷㄹㅁ])\s*\(([○×])\)", op.get("text", ""))
            if pairs and dict(pairs) == pat:
                pick = i; break
    if pick is None and n in forced:
        pick = forced[n]
    hit = pick == OFF.get(n)
    if hit:
        ok.append(n)
    print(n, typ, "pick", pick, "off", OFF.get(n), "OK" if hit else "NO", flush=True)
print("DONE", len(ox), "answered;", len(ok), "correct;", round(100.0 * len(ok) / max(1, len(ox)), 1), "%")
print("OK:", ok)
