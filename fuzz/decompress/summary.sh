#!/usr/bin/env bash
# Summary of the decompression fuzzing campaign (both sessions).
# Usage (in WSL):  bash summary.sh [workdir]     default workdir: ~/decomp
W="${1:-$HOME/decomp}"
OUT="$W/out/default"
S1="$W/out_backup_10h/default/fuzzer_stats"   # stats at the end of session 1
S2="$OUT/fuzzer_stats"                         # stats at the end of session 2

stat() { grep -E "^$2 " "$1" | head -1 | awk -F': ' '{print $2}' | tr -d ' '; }
hms()  { printf '%dh %02dm %02ds' $(($1/3600)) $(($1%3600/60)) $(($1%60)); }

r1=$(stat "$S1" run_time);  r2=$(stat "$S2" run_time)
e1=$(stat "$S1" execs_done); e2=$(stat "$S2" execs_done)

echo "================ DECOMPRESSION CAMPAIGN SUMMARY ================"
echo "Target command : $(cat "$OUT/cmdline" | tr '\n' ' ')"
echo
echo "--- Time ---"
echo "Session 1      : $(hms "$r1")  (interrupted by Windows Update restart)"
echo "Total run time : $(hms "$r2")  (session 2 resumed with -i -, clock carried over)"
echo
echo "--- Executions ---"
echo "Session 1      : $e1"
echo "Session 2      : $e2"
echo "Total          : $((e1 + e2))"
echo "Exec speed     : $(stat "$S2" execs_per_sec) /sec (end of session 2)"
echo
echo "--- Corpus / coverage ---"
echo "Seeds          : $(ls "$W/seeds" | wc -l)"
echo "Corpus (queue) : $(stat "$S2" corpus_count)"
echo "Bitmap cvg     : $(stat "$S2" bitmap_cvg)"
echo "Edges found    : $(stat "$S2" edges_found) / $(stat "$S2" total_edges)"
echo "Cycles done    : $(stat "$S2" cycles_done)"
echo "Stability      : $(stat "$S2" stability)"
echo
echo "--- Crashes / hangs ---"
total=0
for d in "$OUT"/crashes*; do
  n=$(ls "$d" | grep -c '^id'); total=$((total + n))
  printf '%-45s %s\n' "$(basename "$d")" "$n"
done
echo "Total saved crash files : $total"
echo "Saved hangs             : $(ls "$OUT"/hangs*/ 2>/dev/null | grep -c '^id')"
echo
echo "--- Distinct crash locations (replaying every crash with ASan) ---"
export ASAN_OPTIONS=detect_leaks=0:symbolize=1
for f in "$OUT"/crashes*/id*; do
  "$W/bzip2-asan" -d -c -f "$f" 2>&1 >/dev/null | grep -m1 '^SUMMARY' \
    | sed "s|$W/||"
done | sort | uniq -c
echo "================================================================"
