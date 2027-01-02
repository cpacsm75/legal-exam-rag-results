# -*- coding: utf-8 -*-
"""임베딩 변형 4종(emb_e*.log) 점수 비교 → 최고 변형 이름 출력."""
import os, re, subprocess, sys

PY = r"C:/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"
LOGD = r"C:/Users/cpacs/legal-exam-rag-results/logs"
env = dict(os.environ, EVAL_ANS="D:/rag-db/_ans_15_civil.json",
           EVAL_DATA="D:/rag-db/_exam_15_civil.json", EVAL_SKIP="")
variants = ["e4bq8", "e8bq4"]
res = {}
for v in variants:
    p = f"{LOGD}/emb_{v}.log"
    if not os.path.exists(p):
        continue
    out = subprocess.run([PY, "-c", "import os;os.environ['EVAL_SKIP']='';exec(open('score37.py',encoding='utf-8').read())", p],
                         cwd=r"C:/Users/cpacs/models/embed", env=env, capture_output=True, text=True).stdout
    m = re.search(r"DONE (\d+) answered; (\d+) correct", out)
    if m:
        res[v] = (int(m.group(2)), int(m.group(1)))
sys.stderr.write(str(res) + "\n")
best = max(res, key=lambda k: (res[k][0], -res[k][1])) if res else "e4bq8"
print(best)
