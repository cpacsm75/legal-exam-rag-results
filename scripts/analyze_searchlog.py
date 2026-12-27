import glob
import re
import sys
from collections import defaultdict

log = sys.argv[1] if len(sys.argv) > 1 else "C:/Users/cpacs/AppData/Local/hermes/cache/scratch/eval_gemini_full_1_37.log"
st = defaultdict(list)
for ln in open(log, encoding="utf-8", errors="ignore"):
    m = re.match(r"SEARCHLOG (\d+) (\S+) (\d+) (.*)", ln)
    if m:
        st[(int(m.group(1)), m.group(2))].append((m.group(3), m.group(4)[:70]))

multi = 0
for (n, lab), v in sorted(st.items()):
    hashes = {h for h, _ in v}
    if len(hashes) > 1:
        multi += 1
        print(f"문{n} [{lab}] 검색문맥 {len(hashes)}종 / 호출 {len(v)}회")
        for h, q in v[:6]:
            print("   ", h, q)
print("TOTAL statements with search:", len(st), " multi-context:", multi)
