# patch exp script: kure_rerank_server start also needs Python313 (torch)
f = r"C:/Users/cpacs/legal-exam-rag-results/scripts/run_exp_autoexpand_on.sh"
s = open(f, encoding="utf-8").read()
lines = s.splitlines(True)
n = 0
for i, ln in enumerate(lines):
    if ("kure_rerank_server.py" in ln or "qwen_rerank_server.py" in ln) and "$PYW" in ln:
        lines[i] = ln.replace("$PYW", "C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe")
        n += 1
open(f, "w", encoding="utf-8").write("".join(lines))
print("patched lines", n)
