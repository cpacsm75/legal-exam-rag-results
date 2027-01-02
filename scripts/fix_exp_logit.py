# patch exp script: qwenrr 인스턴스에 logit 스케일 env 추가
f = r"C:/Users/cpacs/legal-exam-rag-results/scripts/run_exp_autoexpand_on.sh"
s = open(f, encoding="utf-8").read()
old = "\\$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank';"
new = "\\$env:SEARCH_RERANK_URL='http://127.0.0.1:8016/v1/rerank'; \\$env:SEARCH_RERANK_LOGIT='1';"
c = s.count(old)
s = s.replace(old, new)
open(f, "w", encoding="utf-8").write(s)
print("replaced", c)
