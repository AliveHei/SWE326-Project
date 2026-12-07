#!/usr/bin/env bash
# Builds the decompression CFG / call-graph figures (Task 1 + Task 4).
# Run inside WSL:  bash make_figures.sh
#
# Inputs : ~/decomp/bzip2.c, ~/decomp/out/default/queue (24 h AFL++ queue),
#          ~/decomp/out/cov/lcov/trace.lcov_info_final (afl-cov result)
# Outputs: ./out/*.pdf next to this script
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$HOME/decomp-cfg"
QUEUE="$HOME/decomp/out/default/queue"
LCOV="$HOME/decomp/out/cov/lcov/trace.lcov_info_final"
PARTNER="$HERE/partner_compression_func.html"
OUT="$HERE/out"
PY() { python3 -I "$HERE/cfg_tools.py" "$@"; }
mkdir -p "$WORK" "$OUT"
cd "$WORK"
cp "$HOME/decomp/bzip2.c" .

echo "[1] LLVM IR with debug info"
clang -S -emit-llvm -g -O0 -w -fno-discard-value-names -Xclang -disable-O0-optnone bzip2.c -o bzip2.ll

echo "[2] LLVM CFG + call graph (dot)"
opt -passes=dot-cfg -cfg-func-name=uncompressStream -disable-output bzip2.ll
opt -passes=dot-callgraph -disable-output bzip2.ll

echo "[3] Instrument every basic block of uncompressStream and build"
PY instrument bzip2.ll bzip2_bb.ll uncompressStream blocks.txt
tr -d '\r' < "$HERE/bbcov.c" > bbcov.c
clang -O0 -g -w bzip2_bb.ll bbcov.c -o bzip2-bb

echo "[4] Replay the AFL++ queue ($(ls "$QUEUE" | grep -c '^id') inputs)"
rm -f hits.txt
for f in "$QUEUE"/id*; do
  BBCOV_OUT="$WORK/hits.txt" timeout 5 ./bzip2-bb -d -c -f "$f" > /dev/null 2>&1 || true
done
sort -u hits.txt -o hits.txt

echo "[5] Coloured figures"
PY cfg .uncompressStream.dot bzip2.ll uncompressStream blocks.txt hits.txt \
    cfg_labeled.dot cfg_coverage.dot \
    "uncompressStream CFG - decompression coverage (24 h AFL++ queue, 475 inputs)"
args=(callgraph bzip2.ll.callgraph.dot "$LCOV" callgraph_dec.dot \
      "Call graph - decompression campaign coverage")
[ -f "$PARTNER" ] && args+=("$PARTNER" callgraph_combined.dot)
PY "${args[@]}"

dot -Tpdf cfg_labeled.dot  -o "$OUT/uncompressStream_CFG_labeled.pdf"
dot -Tpdf cfg_coverage.dot -o "$OUT/uncompressStream_CFG_coverage.pdf"
dot -Tpdf callgraph_dec.dot -o "$OUT/callgraph_decompression_coverage_full.pdf"
[ -f callgraph_combined.dot ] && dot -Tpdf callgraph_combined.dot -o "$OUT/callgraph_compression_vs_decompression.pdf"
cp cfg_labeled.dot cfg_coverage.dot callgraph_dec.dot hits.txt blocks.txt "$OUT/"
[ -f callgraph_combined.dot ] && cp callgraph_combined.dot "$OUT/"
ls -l "$OUT"
