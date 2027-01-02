# 다음 단계(exp·emb)는 민법만: EVAL_LIST를 민법 9문항으로
new = 'export EVAL_LIST="3,8,9,15,19,22,26,29,30"'
import re
for f in [r"C:/Users/cpacs/legal-exam-rag-results/scripts/run_exp_autoexpand_on.sh",
          r"C:/Users/cpacs/legal-exam-rag-results/scripts/run_emb_variants.sh"]:
    s = open(f, encoding="utf-8").read()
    s2, n = re.subn(r'export EVAL_LIST="[^"]*"', new, s)
    open(f, "w", encoding="utf-8").write(s2)
    print(f, "replaced", n)
