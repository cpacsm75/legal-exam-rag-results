# -*- coding: utf-8 -*-
"""퀵 채점: 아그네스 로그 → 문항 단위 정오 + 지문 일치."""
import json, re, sys

logp = sys.argv[1] if len(sys.argv) > 1 else r"C:\Users\cpacs\legal-exam-rag-results\logs\eval_agnes_1v_1_10.log"
exam = json.load(open(r"D:/rag-db/_exam_12_clean.json", encoding="utf-8"))
ans = json.load(open(r"D:/rag-db/_ans_12_1_40.json", encoding="utf-8"))
byno = {str(k): v for k, v in exam.items()}

log = open(logp, encoding="utf-8", errors="replace").read()
fins = {int(m.group(1)): eval(m.group(2)) for m in re.finditer(r"^FINAL (\d+) (\{[^\n]*\})", log, flags=re.M)}
NUM = {"①": 1, "②": 2, "③": 3, "④": 4, "⑤": 5}


def pick_for(n, d, q):
    t = (q.get("type") or "").lower()
    stem = q.get("stem") or ""
    if t == "one_false":
        c = [k for k, v in d.items() if v == "X"]
        return NUM.get(c[0]) if len(c) == 1 else None
    if t == "one_true":
        c = [k for k, v in d.items() if v == "O"]
        return NUM.get(c[0]) if len(c) == 1 else None
    if t == "combo_ox":
        for op in q.get("options") or []:
            pairs = re.findall(r"([ㄱ-ㅂ])\s*[\(（]\s*([○×OXoox])\s*[\)）]", op.get("text") or "")
            norm = {k: ("O" if v in "○Oo" else "X") for k, v in pairs}
            if norm and norm == {k: ("O" if v == "O" else "X") for k, v in d.items()}:
                return NUM.get(op.get("label"))
        return None
    want = "X" if re.search(r"옳지\s*않", stem) else "O"
    target = {k for k, v in d.items() if v == want}
    for op in q.get("options") or []:
        syms = set(re.findall(r"[ㄱ-ㅂ]", op.get("text") or ""))
        if syms and syms == target:
            return NUM.get(op.get("label"))
    return None


ok = total = 0
for n in sorted(fins):
    q = byno.get(str(n), {})
    pick = pick_for(n, fins[n], q)
    a = int(ans.get(str(n), 0))
    good = pick == a
    ok += good; total += 1
    print(f"문{n}: type={q.get('type')} pick={pick} ans={a} {'OK' if good else 'NO'}")
print(f"문항 정답 {ok}/{total}")
