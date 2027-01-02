#!/bin/bash
# 임베딩 변형 테스트 완료 후 → 최고 변형 임베딩으로 그래프 정제·재임베딩 (dt_textbooks_<variant>)
set -u
cd /c/Users/cpacs/legal-exam-rag-results || exit 1
PY="/c/Users/cpacs/AppData/Local/hermes/tools/python-3.14.9+20261021-win32-x64/python.exe"

# 1) 임베딩 변형 4종 완료 대기 (마지막 e8bq8)
for i in $(seq 1 900); do grep -aq 'ANSWER ACCURACY' logs/emb_e8bq4.log 2>/dev/null && break; sleep 20; done
echo "EMB_VARIANTS_DONE $(date +%H:%M:%S)"

# 2) 최고 변형 선택
BEST=$("$PY" C:/Users/cpacs/legal-exam-rag-results/scripts/pick_best_emb.py 2> logs/_pick_best_emb.err)
echo "BEST=$BEST $(cat logs/_pick_best_emb.err)"
case "$BEST" in
  e4bq8)   TAG="qwen3-embedding:4b-q8_0" ;;
  e4bfp16) TAG="qwen3-embedding:4b-fp16" ;;
  e8bq4)   TAG="qwen3-embedding:8b-q4_K_M" ;;
  e8bq8)   TAG="qwen3-embedding:8b-q8_0" ;;
  *)       TAG="qwen3-embedding:4b"; BEST="e4bq4" ;;
esac
echo "TAG=$TAG"

# 3) 그래프 정제 + 재임베딩
EMBED_MODEL="$TAG" GRAPH_DST="dt_textbooks_$BEST" timeout 10800 "$PY" -u C:/Users/cpacs/scripts/reembed_graph_q3.py > "logs/reembed_graph_${BEST}.log" 2>&1
echo "GRAPH_REEMBED_DONE rc=$? $(tail -1 logs/reembed_graph_${BEST}.log) $(date +%H:%M:%S)"
