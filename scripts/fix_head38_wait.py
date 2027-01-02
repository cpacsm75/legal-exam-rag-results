f = r"C:/Users/cpacs/legal-exam-rag-results/scripts/run_head38.sh"
s = open(f, encoding="utf-8").read()
old = "for i in $(seq 1 600); do grep -aq 'ANSWER ACCURACY' logs/emb_e8bq4_base.log 2>/dev/null && break; sleep 20; done"
new = ("for i in $(seq 1 900); do\n"
       "  if grep -aq 'ANSWER ACCURACY' logs/emb_e8bq4_base.log 2>/dev/null && grep -ls 'ALL DONE' logs/reembed_graph_e*.log >/dev/null 2>&1; then break; fi\n"
       "  sleep 20\n"
       "done")
if old in s:
    s = s.replace(old, new)
    open(f, "w", encoding="utf-8").write(s)
    print("patched head38 wait: emb_e8bq4_base + graph")
else:
    print("pattern not found")
