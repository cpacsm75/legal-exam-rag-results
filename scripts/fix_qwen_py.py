# fix qwen_rerank_server start interpreter in chain scripts
import io
for f in [r"C:/Users/cpacs/legal-exam-rag-results/scripts/run_exp_autoexpand_on.sh",
          r"C:/Users/cpacs/legal-exam-rag-results/scripts/run_redone_noexpand.sh"]:
    s = open(f, encoding="utf-8").read()
    lines = s.splitlines(True)
    for i, ln in enumerate(lines):
        if "qwen_rerank_server.py" in ln and "$PYW" in ln:
            lines[i] = ln.replace("$PYW", "C:/Users/cpacs/AppData/Local/Programs/Python/Python313/python.exe")
    open(f, "w", encoding="utf-8").write("".join(lines))
    print("patched", f)
