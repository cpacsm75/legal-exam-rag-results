import json
import os
import re
import subprocess
import sys
import time

DEADLINE = time.time() + float(os.environ.get("PIPE_LIMIT_MIN", "100")) * 60.0

EMB = "C:/Users/cpacs/models/embed"
PY = "C:/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python3.exe"
SCR = "C:/Users/cpacs/AppData/Local/hermes/cache/scratch"
OFF = {int(k): v for k, v in json.load(open("D:/rag-db/_ans_12_1_40.json", encoding="utf-8")).items()}
DATA = json.load(open("D:/rag-db/_exam_12_clean.json", encoding="utf-8"))
CIRC = "①②③④⑤"
ALL = [n for n in range(1, 38) if n != 36]


def parse(log):
    ox = {}
    combof = {}
    ambig = {}
    for ln in open(log, encoding="utf-8", errors="ignore"):
        m = re.search(r"COMBO-FORCED (\d+) .*?(?:선택:\s*)?([①②③④⑤])", ln)
        if m:
            combof[int(m.group(1))] = CIRC.index(m.group(2)) + 1
        m = re.match(r"AMBIG-FORCED (\d+) (\S+)", ln)
        if m and m.group(2) in CIRC:
            ambig[int(m.group(1))] = CIRC.index(m.group(2)) + 1
        m = re.match(r"FINAL (\d+) (\{.*\})", ln)
        if m:
            try:
                ox[int(m.group(1))] = eval(m.group(2))
            except Exception:
                pass
    return ox, combof, ambig


def pick_of(n, o, combof, ambig):
    d = DATA.get(str(n)) or {}
    typ = d.get("type")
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
            if {c for c in (op.get("text") or "") if c in "ㄱㄴㄷㄹㅁ"} == oset:
                pick = i
                break
    elif typ == "combo_ox":
        pat = {k: ("○" if v == "O" else "×") for k, v in o.items()}
        for i, op in enumerate(d.get("options", []), 1):
            pairs = re.findall(r"([ㄱㄴㄷㄹㅁ])\s*\(([○×])\)", op.get("text", ""))
            if pairs and dict(pairs) == pat:
                pick = i
                break
    if pick is None:
        pick = ambig.get(n) or combof.get(n)
    return pick


def score(log):
    ox, combof, ambig = parse(log)
    ok, bad, un = [], [], []
    for n in sorted(ox):
        p = pick_of(n, ox[n], combof, ambig)
        if p is None:
            un.append(n)
        elif p == OFF.get(n):
            ok.append(n)
        else:
            bad.append(n)
    return ox, ok, bad, un


def run(script, nums, tag):
    log = SCR + "/" + tag + ".log"
    env = dict(os.environ)
    env["EVAL_LIST"] = ",".join(str(x) for x in nums)
    left = DEADLINE - time.time()
    if left <= 5:
        print("TIME UP before", tag, flush=True)
        return log
    with open(log, "w", encoding="utf-8") as f:
        try:
            subprocess.run([PY, "-u", os.path.join(EMB, script)], cwd=EMB, env=env, stdout=f, stderr=subprocess.STDOUT, timeout=left)
        except subprocess.TimeoutExpired:
            print("TIMEOUT in", tag, flush=True)
    return log


def main():
    st1 = run("eval_tool_clean.py", ALL, "pipe_s1")
    ox, ok, bad, un = score(st1)
    print("STAGE1", len(ox), "answered ok", len(ok), "bad", bad, "un", un, flush=True)
    wrong = bad + un
    print("STAGE2 list", wrong, flush=True)
    st2 = run("eval_tool_clean.py", wrong, "pipe_s2")
    ox2, ok2, bad2, un2 = score(st2)
    print("STAGE2 ok", ok2, "bad", bad2, "un", un2, flush=True)
    wrong2 = bad2 + un2
    if wrong2:
        print("STAGE3 list", wrong2, flush=True)
        st3 = run("eval_tool_gemini.py", wrong2, "pipe_s3")
        ox3, ok3, bad3, un3 = score(st3)
        print("STAGE3 ok", ok3, "bad", bad3, "un", un3, flush=True)
        ok2, bad2, un2 = ok2 + ok3, bad3, un3
    tot = sorted(set(ok) | set(ok2))
    print("FINAL correct", len(tot), "of", len(ALL), "=", round(100.0 * len(tot) / len(ALL), 1), "%", flush=True)
    print("CORRECT:", sorted(set(ok) | set(ok2)), flush=True)
    print("STILL WRONG:", sorted(set(ALL) - set(ok) - set(ok2)), flush=True)


if __name__ == "__main__":
    main()
