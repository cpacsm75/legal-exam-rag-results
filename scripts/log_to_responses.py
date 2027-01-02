#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""eval 로그 -> 문항별 모델 응답(판정·이유) JSON 추출.
사용: python log_to_responses.py <log> <out.json> [시험명]
"""
import json, re, sys

def parse(path):
    out = []
    cur = None
    buf = []
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.rstrip("\n")
            m = re.match(r"^=== 문(\d+) (-?\d+)/(\d+)", line)
            if m:
                q = int(m.group(1))
                rec = {"question": q, "score": f"{m.group(2)}/{m.group(3)}",
                       "judgments": [], "combos": [], "final": None,
                       "tool_queries": []}
                for b in buf:
                    if b.startswith("TOOL "):
                        rec["tool_queries"].append(b[5:])
                    elif b.startswith("["):
                        mm = re.match(r"^\[(.+?)\] (O|X)(.*?)\| (.*)$", b)
                        if mm:
                            rest = mm.group(4)
                            why, _, qtext = rest.partition(" | Q:")
                            rec["judgments"].append({"label": mm.group(1), "ox": mm.group(2),
                                                     "why": why, "Q": qtext[:200]})
                    elif b.startswith("COMBO") or b.startswith("AMBIG") or b.startswith("NOCAND"):
                        rec["combos"].append(b)
                    elif b.startswith("FINAL "):
                        rec["final"] = b
                out.append(rec)
                buf = []
            elif line.strip():
                buf.append(line)
    return out

if __name__ == "__main__":
    src, dst = sys.argv[1], sys.argv[2]
    data = parse(src)
    json.dump(data, open(dst, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(dst, len(data), "questions")
