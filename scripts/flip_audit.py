import glob
import json
import os
import re

OFF = {int(k): v for k, v in json.load(open("D:/rag-db/_ans_12_1_40.json", encoding="utf-8")).items()}
CIRC = "①②③④⑤"
data = json.load(open("D:/rag-db/_exam_12_clean.json", encoding="utf-8"))
SKIP = {36, 38, 39, 40}

logs = sorted(glob.glob("C:/Users/cpacs/AppData/Local/hermes/cache/scratch/eval_*.log"))

def parse(path):
    fin = {}
    forced = {}
    combo_line = {}
    for ln in open(path, encoding="utf-8", errors="ignore"):
        m = re.match(r"FINAL (\d+) (\{.*\})", ln)
        if m:
            try:
                fin[int(m.group(1))] = eval(m.group(2))
            except Exception:
                pass
            continue
        m = re.match(r"AMBIG-FORCED (\d+) (\S+)", ln)
        if m and m.group(2) in CIRC:
            forced[int(m.group(1))] = CIRC.index(m.group(2)) + 1
            continue
        m = re.match(r"COMBO-MATCH (\d+) ([①②③④⑤])", ln)
        if m:
            combo_line[int(m.group(1))] = CIRC.index(m.group(2)) + 1
            continue
        m = re.search(r"COMBO-FORCED (\d+) .*?([①②③④⑤])", ln)
        if m:
            combo_line[int(m.group(1))] = CIRC.index(m.group(2)) + 1
    return fin, forced, combo_line


def pick_of(n, o):
    d = data.get(str(n)) or {}
    typ = d.get("type")
    if typ == "one_false":
        xs = [k for k, v in o.items() if v == "X"]
        if len(xs) == 1 and xs[0] in CIRC:
            return CIRC.index(xs[0]) + 1
    elif typ == "one_true":
        os_ = [k for k, v in o.items() if v == "O"]
        if len(os_) == 1 and os_[0] in CIRC:
            return CIRC.index(os_[0]) + 1
    elif typ == "combo":
        oset = {k for k, v in o.items() if v == "O"}
        for i, op in enumerate(d.get("options", []), 1):
            if {c for c in (op.get("text") or "") if c in "ㄱㄴㄷㄹㅁ"} == oset:
                return i
    return None


rows = {}
for p in logs:
    name = os.path.basename(p)[5:-4]
    fin, forced, combo = parse(p)
    if not fin:
        continue
    for n, o in fin.items():
        if n in SKIP:
            continue
        pk = pick_of(n, o)
        if pk is None and n in forced:
            pk = forced[n]
        if pk is None and n in combo:
            pk = combo[n]
        if pk is None:
            continue
        rows.setdefault(n, {}).setdefault(name, 0)
        rows[n][name] = 1 if pk == OFF.get(n) else 0

allq = sorted(rows)
print("log", len({r for n in rows for r in rows[n]}))
for n in allq:
    r = rows[n]
    vals = list(r.values())
    ok = sum(vals)
    print(f"{n:2d} runs={len(vals):2d} ok={ok:2d} var={'FLIP' if 0 < ok < len(vals) else ('ALL_OK' if ok == len(vals) else 'ALL_NO')}")
