# emb 변형 체인: 대기 대상 로그를 exp_q3_qwenrr → noexp_q3_qwenrr (확장 OFF 5번)로 변경
f = r"C:/Users/cpacs/legal-exam-rag-results/scripts/run_emb_variants.sh"
s = open(f, encoding="utf-8").read()
s2 = s.replace("logs/exp_q3_qwenrr.log", "logs/noexp_q3_qwenrr.log")
open(f, "w", encoding="utf-8").write(s2)
print("changed", s != s2)
