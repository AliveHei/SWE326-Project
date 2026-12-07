#!/usr/bin/env bash
# Shows, step by step, the evidence behind every finding of the decompression campaign.
# Run in WSL:  bash show_evidence.sh      (press Enter to go to the next step)
cd ~/decomp || exit 1
B='\033[1;36m'; Y='\033[1;33m'; R='\033[1;31m'; N='\033[0m'
step() { echo; echo -e "${B}==================================================================${N}"; echo -e "${B} $1${N}"; echo -e "${B}==================================================================${N}"; }
cmd()  { echo -e "${Y}\$ $1${N}"; }
pause(){ echo; read -rp "   [Enter = next step] " _; }
export ASAN_OPTIONS=detect_leaks=0:symbolize=1
CRASH=$(ls out/default/crashes/id:000000* | head -1)
HEAP=$(ls out/default/crashes.2026-12-06-06:46:35/id:000028* | head -1)

step "1. Replay one crash with ASan: what broke, where, and who called it"
cmd "./bzip2-asan -d -c -f out/default/crashes/id:000000... > /dev/null"
./bzip2-asan -d -c -f "$CRASH" 2>&1 >/dev/null | grep -E 'ERROR|WRITE|#[0-5] |obuf|^SUMMARY'
echo -e "\n -> crash happens in unRLE_obuf_to_output_FAST, but the call stack goes through ${R}uncompressStream line 5444${N}"
echo -e " -> the overflowed variable is ${R}obuf (line 5420)${N}, at offset 5096 = just past its 5000 bytes"
pause

step "2. Read the code: buffer size vs. how much we ask for"
cmd "grep -n ... bzip2.c"
sed -n '5420p' bzip2.c | sed 's/^/5420: /'
sed -n '5444p' bzip2.c | sed 's/^/5444: /'
echo "   ...and testStream, which does the same job for bzip2 -t:"
sed -n '5555p' bzip2.c | sed 's/^/5555: /'
echo -e "\n -> obuf is 5000 bytes, line 5444 asks for ${R}6000${N}. testStream correctly uses 5000. That is the root cause."
pause

step "3. Replay ALL 67 crashes and group them by location"
cmd "for f in out/default/crashes*/id*; do ./bzip2-asan -d -c -f \$f | grep SUMMARY; done | sort | uniq -c"
for f in out/default/crashes*/id*; do
  ./bzip2-asan -d -c -f "$f" 2>&1 >/dev/null | grep -m1 '^SUMMARY' | sed "s|$HOME/decomp/||"
done | sort | uniq -c
echo -e "\n -> 65 = the obuf overflow (3 different lines that write into obuf), 2 = a different bug at line 3369"
pause

step "4. The second bug (heap overflow at line 3369)"
cmd "./bzip2-asan -d -c -f out/default/crashes.2026-12-06-06:46:35/id:000028... > /dev/null"
./bzip2-asan -d -c -f "$HEAP" 2>&1 >/dev/null | grep -E 'ERROR|READ|#[0-3] |located|^SUMMARY'
echo; sed -n '3369p' bzip2.c | sed 's/^/3369: /'
echo -e "\n -> reads 4 bytes BEFORE the tt[] array: cftab[uc] became -1 because the block data is never range-checked"
pause

step "5. How fast was the bug found? (time: in the crash file name = ms since start)"
cmd "ls out/default/crashes*/ | grep -o 'time:[0-9]*' | sort -n | head -3"
ls out/default/crashes*/ | grep -o 'time:[0-9]*' | sort -t: -k2 -n | head -3 \
  | awk -F: '{printf "   %s  = %.1f seconds after start\n", $0, $2/1000}'
pause

step "6. Coverage plateau: edges found over time (plot_data, session 1)"
cmd "awk ... out_backup_10h/default/plot_data"
awk -F', ' 'NR>1 { h=int($1/3600); if (!(h in seen)) { seen[h]=1; printf "   %2d h : %s edges, corpus %s\n", h, $13, $4 } }' out_backup_10h/default/plot_data
echo -e "\n -> reached 472 edges at ~9 h; the whole second session (to 24 h) never found a new edge"
pause

step "7. Speed and stability (fuzzer_stats)"
cmd "grep -E 'execs_per_sec|execs_done|stability|edges_found' out/default/fuzzer_stats"
grep -E '^(execs_per_sec|execs_done|stability|edges_found|total_edges) ' out/default/fuzzer_stats
P="/mnt/c/Study/KFUPM/Terms/Term 261/SWE326/Project/Demo/Compression-BZ2_bzWrite/Task2-Fuzzing/fuzzer_stats"
echo "   partner (compression):"
grep -E '^(execs_per_sec|execs_done|edges_found) ' "$P" | sed 's/^/   /'
pause

step "8. Seed experiment: 1 h with 1 meaningless file vs. 7 valid .bz2 files"
for d in out_seed_one out_seed_valid; do
  echo "   $d:"; grep -E '^(execs_done|edges_found|bitmap_cvg|saved_crashes) ' $d/default/fuzzer_stats | sed 's/^/      /'
done
echo -e "\n -> valid seeds: 471 edges in 1 h (= the 24 h run). seed 'a': 416 edges, but still found the crash"
pause

step "9. Line 5440 is 'covered' but its goto block never ran (lcov vs. block counter)"
cmd "grep -E 'DA:5440|BRDA:5440' out/cov/lcov/trace.lcov_info_final"
grep -E '^(DA|BRDA):5440,' out/cov/lcov/trace.lcov_info_final | sed 's/^/   /'
echo "   (DA = line ran 718 times; BRDA = branches: two of them taken 0 times)"
sed -n '5440p' bzip2.c | sed 's/^/   5440: /'
cmd "grep if.then9 blocks.txt ; grep 'B 7\$' hits.txt"
H="/mnt/c/Study/KFUPM/Terms/Term 261/SWE326/Project/fuzz/decompress/cfg/out"
grep -w 'if.then9' "$H/blocks.txt" | sed 's/^/   block /'
if grep -qx 'B 7' "$H/hits.txt"; then echo "   block 7 executed"; else echo -e "   ${R}block 7 (if.then9 = the goto errhandler) was NEVER executed${N}"; fi
echo "   blocks executed: $(grep -c '^B ' "$H/hits.txt") / $(wc -l < "$H/blocks.txt")"
pause

step "10. Why the error lines are hit or not (line hit counts from lcov)"
for l in 5500 5502 5504 5506 5508 5520; do
  c=$(grep -E "^DA:$l," out/cov/lcov/trace.lcov_info_final | cut -d, -f2)
  printf "   line %s  ran %5s times : %s\n" "$l" "${c:--}" "$(sed -n "${l}p" bzip2.c | sed 's/^ *//')"
done
echo -e "\n -> bad CRC / truncated input happen a lot (input problems); I/O, memory, panic never (environment problems)"
pause

step "11. Why ASan is needed: bzip2 catches crashes itself"
cmd "grep -n 'signal (SIGSEGV\|signal (SIGBUS' bzip2.c"
grep -n 'signal (SIGSEGV\|signal (SIGBUS' bzip2.c | sed 's/^/   /'
echo "   handler (line 5790) ends with cleanUpAndFail(3) -> exit(3)  (line $(grep -n 'exit(exitValue)' bzip2.c | cut -d: -f1))"
echo -e "\n -> without ASan, a segfault becomes a normal exit with code 3, so AFL++ would NOT count it as a crash"
echo; echo -e "${B}Done.${N}"
