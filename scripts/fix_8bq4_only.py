# 8b-q4만 진행: pick_best 목록 갱신 + 그래프 체인 대기 로그 교체
f1 = r"C:/Users/cpacs/legal-exam-rag-results/scripts/pick_best_emb.py"
s = open(f1, encoding="utf-8").read()
s = s.replace('variants = ["e4bq8", "e4bfp16", "e8bq4", "e8bq8"]', 'variants = ["e4bq8", "e8bq4"]')
open(f1, "w", encoding="utf-8").write(s)

f2 = r"C:/Users/cpacs/legal-exam-rag-results/scripts/run_graph_reembed_after_variants.sh"
t = open(f2, encoding="utf-8").read()
t = t.replace("logs/emb_e8bq8.log", "logs/emb_e8bq4.log")
open(f2, "w", encoding="utf-8").write(t)
print("ok")
