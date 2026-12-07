# SWE 326 — Software Testing Project

**Subject:** bzip2 — Compression and Decompression

This repository contains our LLVM graph analysis, AFL++ fuzzing campaigns, source-code coverage reports, and coverage-annotated graphs.

**Quick navigation:** [Task 1](#task-1--call-graph-and-control-flow-graphs) | [Task 2](#task-2--afl-fuzzing) | [Task 3](#task-3--source-code-coverage) | [Task 4](#task-4--coverage-mapping-and-analysis)

## Task 1 — Call Graph and Control Flow Graphs

### Whole-Program Call Graph

- **146 functions** and **322 static call edges**.
- Each edge represents a possible function call, not necessarily a call executed during testing.

![Whole-Program Call Graph](Shared/Task1-Program-CallGraph/callgraph.svg)

**Artifacts:** [Full PDF](Shared/Task1-Program-CallGraph/callgraph.pdf) | [Original LLVM DOT](Shared/Task1-Program-CallGraph/bzip2.ll.callgraph.dot) | [SVG](Shared/Task1-Program-CallGraph/callgraph.svg)

**Generation commands:**

```bash
clang -O0 -g -S -emit-llvm \
  -fno-discard-value-names -Xclang -disable-O0-optnone \
  bzip2.c -o bzip2.ll

opt -passes=dot-callgraph -disable-output bzip2.ll

dot -Tsvg bzip2.ll.callgraph.dot -o callgraph.svg
dot -Tpdf bzip2.ll.callgraph.dot -o callgraph.pdf
```

### Compression CFG — `BZ2_bzWrite`

- **54 basic blocks** and **80 control-flow edges**.
- Original LLVM instructions are preserved with C source-line annotations.
- **T** and **F** indicate the true and false successors of conditional branches.

![BZ2_bzWrite Control Flow Graph](Compression-BZ2_bzWrite/Task1-CFG/BZ2_bzWrite_CFG_labeled.svg)

**Artifacts:** [Full PDF](Compression-BZ2_bzWrite/Task1-CFG/BZ2_bzWrite_CFG_labeled.pdf) | [DOT](Compression-BZ2_bzWrite/Task1-CFG/BZ2_bzWrite_CFG_labeled.dot) | [SVG](Compression-BZ2_bzWrite/Task1-CFG/BZ2_bzWrite_CFG_labeled.svg)

**Generation commands:**

```bash
opt -passes=dot-cfg -disable-output bzip2.ll

# Add C source-line annotations to the original LLVM CFG DOT.

dot -Tsvg BZ2_bzWrite_CFG_labeled.dot -o BZ2_bzWrite_CFG_labeled.svg
dot -Tpdf BZ2_bzWrite_CFG_labeled.dot -o BZ2_bzWrite_CFG_labeled.pdf
```

### Decompression CFG — `uncompressStream`

- **80 basic blocks** and **109 control-flow edges** (`uncompressStream`, bzip2.c line 5416).
- Each block shows its LLVM name and the C source lines it comes from.
- **T** and **F** indicate the true and false successors of conditional branches.

![uncompressStream Control Flow Graph](Decompression-uncompressStream/Task1-CFG/uncompressStream_CFG_labeled.svg)

**Artifacts:** [Full PDF](Decompression-uncompressStream/Task1-CFG/uncompressStream_CFG_labeled.pdf) | [DOT](Decompression-uncompressStream/Task1-CFG/uncompressStream_CFG_labeled.dot) | [SVG](Decompression-uncompressStream/Task1-CFG/uncompressStream_CFG_labeled.svg)

**Generation commands:**

```bash
clang -S -emit-llvm -g -O0 -w -fno-discard-value-names \
  -Xclang -disable-O0-optnone bzip2.c -o bzip2.ll

opt -passes=dot-cfg -cfg-func-name=uncompressStream -disable-output bzip2.ll

# Add C source-line labels to .uncompressStream.dot (cfg_tools.py)

dot -Tsvg uncompressStream_CFG_labeled.dot -o uncompressStream_CFG_labeled.svg
dot -Tpdf uncompressStream_CFG_labeled.dot -o uncompressStream_CFG_labeled.pdf
```

---

## Task 2 — AFL++ Fuzzing

### Compression

We fuzzed the bzip2 compression path using AFL++ for 25 hours.

**Initial Seed Corpus:**

| Seed file | Size | Input characteristic |
|---|---:|---|
| [text.txt](Compression-BZ2_bzWrite/Task2-Fuzzing/campaign_seeds/text.txt) | 56 bytes | Ordinary text |
| [repeated.txt](Compression-BZ2_bzWrite/Task2-Fuzzing/campaign_seeds/repeated.txt) | 33 bytes | Repeated patterns |
| [mixed.txt](Compression-BZ2_bzWrite/Task2-Fuzzing/campaign_seeds/mixed.txt) | 42 bytes | Letters, numbers, punctuation |
| [binary.bin](Compression-BZ2_bzWrite/Task2-Fuzzing/campaign_seeds/binary.bin) | 256 bytes | Binary data |

Four diverse seeds were selected to provide different starting points for coverage-guided mutation.

**AFL++ Dashboard:**

![Final AFL++ Compression Dashboard](Compression-BZ2_bzWrite/Task2-Fuzzing/final_afl_dashboard.png)

**Campaign Results:**

| Campaign metric | Result |
|---|---:|
| Duration | 25 hours |
| Total executions | 25,105,223 |
| Average executions per second | 278.95 |
| Initial seeds | 4 |
| Newly discovered corpus inputs | 952 |
| Final corpus count | 956 |
| Completed cycles | 113 |
| Bitmap coverage | 29.53% |
| Stability | 100% |
| Saved crashes | 0 |
| Saved hangs | 0 |

**Campaign Output Directories:**

| Directory | Result |
|---|---|
| `queue/` | 956 saved test inputs |
| `crashes/` | 0 saved crashes |
| `hangs/` | 0 saved hangs |

The complete output directories are preserved in the original campaign archive.

**Compression fuzzer_stats:**

<details>
<summary>Show original fuzzer_stats file</summary>

```text
start_time        : 1795180216
last_update       : 1795270216
run_time          : 90000
fuzzer_pid        : 151988
cycles_done       : 113
cycles_wo_finds   : 14
time_wo_finds     : 27399
fuzz_time         : 84512
calibration_time  : 25
cmplog_time       : 0
sync_time         : 0
trim_time         : 5462
execs_done        : 25105223
execs_per_sec     : 278.95
execs_ps_last_min : 238.10
corpus_count      : 956
corpus_favored    : 11
corpus_found      : 952
corpus_imported   : 0
corpus_variable   : 0
max_depth         : 14
cur_item          : 641
pending_favs      : 0
pending_total     : 0
stability         : 100.00%
bitmap_cvg        : 29.53%
saved_crashes     : 0
saved_hangs       : 0
total_tmout       : 281304
last_find         : 1795256116
last_crash        : 0
last_hang         : 0
execs_since_crash : 25105223
exec_timeout      : 20
slowest_exec_ms   : 0
peak_rss_mb       : 0
cpu_affinity      : 0
edges_found       : 583
total_edges       : 1974
var_byte_count    : 0
havoc_expansion   : 5
auto_dict_entries : 0
testcache_size    : 13680931
testcache_count   : 956
testcache_evict   : 0
afl_banner        : ./bzip2_afl
afl_version       : ++4.33c
target_mode       : shmem_testcase default
command_line      : afl-fuzz -i campaign_seeds -o official_results -V 90000 -- ./bzip2_afl -z -c
```

</details>

**Notable observations:**

- The initial corpus grew from **4 seeds to 956 retained inputs**, demonstrating AFL++'s ability to discover interesting execution behavior through coverage-guided mutation.
- The campaign completed **113 cycles** with **100% reported stability**, indicating consistent instrumentation feedback.
- AFL++ achieved **29.53% bitmap coverage**, which measures instrumentation coverage rather than source-line coverage.
- No new interesting inputs were discovered during approximately the final 3 hours and 55 minutes, suggesting that discoveries had slowed down.
- **No crashes or hangs were saved**, despite 281,304 timeout events. This does not establish that the program is bug-free.
- The 956 retained corpus inputs were reused for source-based coverage analysis in Task 3.

**Original AFL++ command:**

```bash
afl-fuzz -i campaign_seeds -o official_results -V 90000 -- ./bzip2_afl -z -c
```

**Artifacts:**

- [Initial seed files](Compression-BZ2_bzWrite/Task2-Fuzzing/campaign_seeds/)
- [Final AFL++ dashboard](Compression-BZ2_bzWrite/Task2-Fuzzing/final_afl_dashboard.png)
- [Original fuzzer_stats](Compression-BZ2_bzWrite/Task2-Fuzzing/fuzzer_stats)
- [Fuzzing progress data](Compression-BZ2_bzWrite/Task2-Fuzzing/plot_data)
- [Recorded command](Compression-BZ2_bzWrite/Task2-Fuzzing/cmdline)
- [Full campaign archive — queue, crashes, hangs and other output files](Compression-BZ2_bzWrite/Task2-Fuzzing/compression_25h_results.tar.gz)
- [Run details](Compression-BZ2_bzWrite/Task2-Fuzzing/run_details.txt)


### Decompression

We fuzzed the bzip2 decompression path (`bzip2 -d -c -f`) with AFL++ for about 24 hours, in two sessions. The build uses AddressSanitizer so memory errors are reported as crashes.

**Build and fuzz commands:**

```bash
AFL_USE_ASAN=1 afl-clang-fast -g -O1 -w -o bzip2-asan bzip2.c

echo core | sudo tee /proc/sys/kernel/core_pattern
export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:symbolize=0

# Session 1
AFL_SKIP_CPUFREQ=1 afl-fuzz -i seeds -o out -- ./bzip2-asan -d -c -f @@

# Session 2 (resume after a forced Windows restart; queue and run time carried over)
AFL_SKIP_CPUFREQ=1 afl-fuzz -i - -o out -- ./bzip2-asan -d -c -f @@
```

`detect_leaks=0` is needed because the not-bzip2 path in `uncompressStream` never calls `BZ2_bzReadClose`, so LeakSanitizer would report every non-bzip2 input as a crash.

**Initial Seed Corpus:**

| Seed file | Size | Input characteristic |
|---|---:|---|
| [hello.bz2](Decompression-uncompressStream/Task2-Fuzzing/seeds/hello.bz2) | 52 bytes | Small valid stream ("hello world") |
| [repeat_A.bz2](Decompression-uncompressStream/Task2-Fuzzing/seeds/repeat_A.bz2) | 45 bytes | 4000 × 'A', long runs (RLE paths) |
| [text.bz2](Decompression-uncompressStream/Task2-Fuzzing/seeds/text.bz2) | 1,448 bytes | First 3000 bytes of bzip2.c |
| [multistream.bz2](Decompression-uncompressStream/Task2-Fuzzing/seeds/multistream.bz2) | 1,500 bytes | Two streams joined (outer loop) |
| [not_bzip2.txt](Decompression-uncompressStream/Task2-Fuzzing/seeds/not_bzip2.txt) | 17 bytes | Plain text (bad magic, `-f` copy path) |

Decompression needs valid `.bz2` input to get past the header checks, so most seeds are real compressed files. The plain-text seed covers the "not a bzip2 file" path.

**AFL++ Dashboard:**

![Final AFL++ Decompression Dashboard](Decompression-uncompressStream/Task2-Fuzzing/screenshots/final_afl_stopped_1d0h06m.png)

**Campaign Results:**

| Campaign metric | Result |
|---|---:|
| Duration | 24 h 08 m (two sessions) |
| Total executions | 116,713,924 |
| Average executions per second | ~1,343 |
| Initial seeds | 5 |
| Final corpus count | 475 |
| Completed cycles | 453 |
| Bitmap coverage | 18.66% (472 / 2529 edges) |
| Stability | 100% |
| Saved crashes | 67 (2 distinct bugs) |
| Saved hangs | 0 |

**Decompression fuzzer_stats (end of session 2):**

<details>
<summary>Show original fuzzer_stats file</summary>

```text
start_time        : 1796490935
last_update       : 1796577867
run_time          : 86931
fuzzer_pid        : 640
cycles_done       : 453
cycles_wo_finds   : 0
time_wo_finds     : 8938
execs_done        : 68489031
execs_per_sec     : 787.85
execs_ps_last_min : 1406.31
corpus_count      : 475
corpus_favored    : 79
corpus_found      : 23
corpus_imported   : 0
corpus_variable   : 0
max_depth         : 4
cur_item          : 206
pending_favs      : 0
pending_total     : 8
stability         : 100.00%
bitmap_cvg        : 18.66%
saved_crashes     : 27
saved_hangs       : 0
last_find         : 1796577787
last_crash        : 1796573443
last_hang         : 0
execs_since_crash : 6148755
exec_timeout      : 20
slowest_exec_ms   : 0
peak_rss_mb       : 10
cpu_affinity      : 0
edges_found       : 472
total_edges       : 2529
var_byte_count    : 0
havoc_expansion   : 5
auto_dict_entries : 0
testcache_size    : 3157468
testcache_count   : 475
testcache_evict   : 0
afl_banner        : ./bzip2-asan
afl_version       : ++4.09c
target_mode       : shmem_testcase default
command_line      : afl-fuzz -i - -o out -- ./bzip2-asan -d -c -f @@
```

</details>

`execs_done` and `saved_crashes` restart when AFL++ resumes, so the file above shows session 2 only (68.5M executions, 27 crashes). Session 1 added 48.2M executions and 40 crashes ([session 1 fuzzer_stats](Decompression-uncompressStream/Task2-Fuzzing/fuzzer_stats_session1_10h31m)).

**Crash analysis** — all 67 crashes were replayed with the ASan build:

```bash
for f in out/default/crashes*/id*; do
  ./bzip2-asan -d -c -f "$f" 2>&1 >/dev/null | grep -m1 '^SUMMARY'
done | sort | uniq -c
```

![Crash summary](Decompression-uncompressStream/Task2-Fuzzing/screenshots/terminal_summary.png)

| Bug | Count | Location | Root cause |
|---|---:|---|---|
| stack-buffer-overflow (WRITE) | 65 | bzip2.c 3970 / 4034 / 4045 | `obuf` is 5000 bytes (line 5420) but line 5444 calls `BZ2_bzRead(&bzerr, bzf, obuf, 6000)`. `testStream` (line 5555) correctly passes 5000. |
| heap-buffer-overflow (READ) | 2 | bzip2.c 3369 | `s->tt[s->cftab[uc]]` reads 4 bytes before `tt` because `cftab` values from the compressed block are not range-checked. |

**Replaying the stack overflow:**

```bash
./bzip2-asan -d -c -f out/default/crashes/id:000000* > /dev/null
```

![ASan stack-buffer-overflow](Decompression-uncompressStream/Task2-Fuzzing/screenshots/asan_stack_overflow.png)

**Replaying the heap overflow:**

```bash
./bzip2-asan -d -c -f out/default/crashes.*/id:000028* > /dev/null
```

![ASan heap-buffer-overflow](Decompression-uncompressStream/Task2-Fuzzing/screenshots/asan_heap_overflow.png)

**Seed experiment (1 hour each):**

| Seeds | Executions | Corpus | Edges | Bitmap | Saved crashes |
|---|---:|---:|---:|---:|---:|
| One file containing `a` | 4.69M | 451 | 416 | 16.45% | 20 |
| 7 valid `.bz2` files | 4.22M | 413 | 471 | 18.62% | 35 |

![Seed experiment: one seed](Decompression-uncompressStream/Task2-Fuzzing/screenshots/seed_one_1h_final.png)

![Seed experiment: valid seeds](Decompression-uncompressStream/Task2-Fuzzing/screenshots/seed_valid_1h_final.png)

**Notable observations:**

- The first crash was saved about **1 second** after the start (`time:1003` in its file name).
- Coverage reached **472 edges after about 9 hours** and stayed there for the rest of the campaign.
- All 65 stack crashes are the same bug (`obuf`, line 5444); AFL++ saves each new path into it as a separate crash.
- bzip2 installs its own SIGSEGV handler that exits with code 3, so without ASan most of these overflows would not be counted as crashes.
- Valid seeds reached in 1 hour (471 edges) what the 24 h run reached; the single `a` seed was faster per execution but stayed lower (416 edges), although it still found the crash.

**Artifacts:**

- [Initial seed files](Decompression-uncompressStream/Task2-Fuzzing/seeds/)
- [Original fuzzer_stats](Decompression-uncompressStream/Task2-Fuzzing/fuzzer_stats)
- [Fuzzing progress data](Decompression-uncompressStream/Task2-Fuzzing/plot_data)
- [Campaign notes](Decompression-uncompressStream/Task2-Fuzzing/campaign_info.txt)
- [Full campaign archive — queue, crashes, hangs](Decompression-uncompressStream/Task2-Fuzzing/decompression_24h_results.tar.gz)
- [Seed experiment archive](Decompression-uncompressStream/Task2-Fuzzing/seed_experiment_1h_results.tar.gz)
- [Screenshots](Decompression-uncompressStream/Task2-Fuzzing/screenshots/)

---

## Task 3 — Source Code Coverage

### Compression — `BZ2_bzWrite`

We replayed the 956 saved AFL++ corpus inputs against a GCC coverage-instrumented build of bzip2. We used afl-cov-fast, LCOV, and genhtml to collect source-level coverage and generate the HTML report.

**Overall LCOV coverage report:**

![Overall LCOV Coverage](Compression-BZ2_bzWrite/Task3-Coverage/overall_coverage.png)

| Coverage metric | Covered / Total | Percentage |
|---|---:|---:|
| Overall source lines | 1,198 / 2,747 | 43.6% |
| Overall functions | 47 / 106 | 44.3% |
| `BZ2_bzWrite` source lines | 16 / 26 | 61.5% |
| `BZ2_bzWrite` GCC branch records | 13 / 54 | 24.1% |

**Source-level coverage of BZ2_bzWrite:**

![BZ2_bzWrite Coverage](Compression-BZ2_bzWrite/Task3-Coverage/BZ2_bzWrite_coverage.png)

**Notable observations:**

- The target function achieved **61.5% line coverage**, compared with 43.6% overall program line coverage.
- Lower overall coverage is expected because the campaign targeted compression rather than all bzip2 functionalities.
- `BZ2_bzWrite` was entered **3,349 times** across the 956 replayed corpus inputs.
- The `fwrite()` path at source lines **4397–4401** recorded zero hits, despite the repeated execution of the target function.
- Line coverage does not guarantee branch or path coverage.
- These uncovered lines identify a testing gap that we investigate in Task 4.

**Coverage generation commands:**

```bash
gcc -O0 -g --coverage bzip2.c -o bzip2_cov

python3 ~/SWE326/tools/afl-cov-fast/afl-cov-fast.py \
  -m gcc -c "$PWD" \
  -d "$HOME/SWE326/task2/compression/official_results/default" \
  -o "$PWD/coverage_results" \
  -e "$PWD/bzip2_cov -z -c" -l INFO

genhtml --prefix "$PWD" --legend --function-coverage \
  --ignore-errors source \
  coverage_results/lcov/trace.lcov_total \
  --output-directory coverage_results/web
```

**Artifacts:**

- [LCOV HTML coverage report](Compression-BZ2_bzWrite/Task3-Coverage/web/index.html)
- [Annotated bzip2 source code](Compression-BZ2_bzWrite/Task3-Coverage/web/compression/bzip2.c.gcov.html)
- [Overall coverage screenshot](Compression-BZ2_bzWrite/Task3-Coverage/overall_coverage.png)
- [BZ2_bzWrite coverage screenshot](Compression-BZ2_bzWrite/Task3-Coverage/BZ2_bzWrite_coverage.png)
- [Coverage summary](Compression-BZ2_bzWrite/Task3-Coverage/coverage_summary.txt)
- [LCOV trace data](Compression-BZ2_bzWrite/Task3-Coverage/trace.lcov_total)

**Live demonstration:** The interactive LCOV HTML report is opened locally in a separate browser tab.

### Decompression — `uncompressStream`

We replayed the 475 saved queue inputs against a GCC coverage build with afl-cov, then generated the HTML report with genhtml.

**Overall LCOV coverage report:**

![Overall LCOV Coverage](Decompression-uncompressStream/Task3-Coverage/overall_coverage.png)

| Coverage metric | Covered / Total | Percentage |
|---|---:|---:|
| Overall source lines | 808 / 2,744 | 29.4% |
| Overall functions | 32 / 106 | 30.2% |
| Overall branches | 716 / 2,581 | 27.7% |
| `uncompressStream` source lines | 48 / 68 | 70.6% |
| `uncompressStream` GCC branch records | 36 / 71 | 50.7% |

**Source-level coverage of uncompressStream:**

![uncompressStream Coverage](Decompression-uncompressStream/Task3-Coverage/uncompressStream_coverage.png)

**Notable observations:**

- `uncompressStream` was entered **475 times** (once per queue input) and `BZ2_bzRead` **718 times**.
- `BZ2_bzWrite` has **0** hits: compression code is not reached by decompression.
- The error lines for bad CRC and truncated input run many times; the I/O error, out-of-memory and panic lines never run, because they depend on the environment, not on the input file.
- Line 5440 shows as covered, but its `goto errhandler` branch was never taken (see Task 4).

**Coverage generation commands:**

```bash
gcc -fprofile-arcs -ftest-coverage -g -O0 -w -o bzip2-cov bzip2.c

~/afl-cov/afl-cov -d ~/decomp/out -e "./bzip2-cov -d -c -f AFL_FILE" \
  -c ~/decomp-cov --enable-branch-coverage --overwrite

# Re-render the report with a legend
cd ~/decomp/out/cov
genhtml --legend --branch-coverage --title 'decompression - uncompressStream' \
  -o web_legend lcov/trace.lcov_info_final
```

**Artifacts:**

- [LCOV HTML coverage report](Decompression-uncompressStream/Task3-Coverage/web/index.html)
- [Annotated bzip2 source code](Decompression-uncompressStream/Task3-Coverage/web/decomp-cov/bzip2.c.gcov.html)
- [Overall coverage screenshot](Decompression-uncompressStream/Task3-Coverage/overall_coverage.png)
- [uncompressStream coverage screenshot](Decompression-uncompressStream/Task3-Coverage/uncompressStream_coverage.png)
- [Coverage summary](Decompression-uncompressStream/Task3-Coverage/coverage_summary.txt)
- [LCOV trace data](Decompression-uncompressStream/Task3-Coverage/trace.lcov_info_final)
- [afl-cov log](Decompression-uncompressStream/Task3-Coverage/afl-cov.log)

---


## Task 4 — Coverage Mapping and Analysis

We mapped the coverage results from Task 3 onto the original LLVM graphs from Task 1, preserving their original structure.

### 1. Whole-Program Call Graph — Compression Coverage

The original whole-program call graph was annotated using function execution counts obtained from the LCOV coverage data.

![Compression Coverage-Mapped Call Graph](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_full.svg)

| Function classification | Count |
|---|---:|
| Green — executed | 47 |
| Red — zero recorded hits | 59 |
| Gray — unmeasured | 40 |
| Total functions | 146 |

**Notable observations:**

- The graph preserves all **146 functions and 322 static call edges** from Task 1.
- Compression-related functions such as `compressStream`, `BZ2_bzWrite`, and `BZ2_bzCompress` were executed.
- `uncompressStream` recorded zero entries, reflecting the compression-specific scope of this campaign.
- Of the 106 measured functions, 47 were executed, corresponding to the **44.3% function coverage** reported in Task 3.
- Gray functions are unmeasured, not necessarily uncovered or unreachable.
- The call graph edges represent possible function calls, not directly measured call executions.

**Artifacts:** [Full PDF](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_full.pdf) | [SVG](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_full.svg) | [DOT](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_full.dot) | [Overview PDF](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_overview.pdf) | [Function counts CSV](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_function_counts.csv) | [Summary](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_summary.txt)

**Graph rendering commands:**

```bash
dot -Tsvg Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_full.dot \
  -o Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_full.svg

dot -Tpdf Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_full.dot \
  -o Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_full.pdf
```

### 2. `BZ2_bzWrite` CFG — Compression Coverage

We mapped source-level coverage information onto the original LLVM CFG, preserving its 54 basic blocks, 80 edges, and LLVM instructions.

**Coverage mapping methodology:**

- LLVM debug metadata (`!dbg` and `!DILocation`) was used to associate LLVM instructions with their original C source lines.
- LCOV source-line execution counts were used to classify basic blocks.
- GCC branch coverage and source-line hits were used to infer LLVM edge coverage.

![Compression Coverage-Mapped CFG](Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage.svg)

| Classification | Basic blocks | CFG edges |
|---|---:|---:|
| Covered / inferred covered | 20 | 19 |
| Not observed / inferred not observed | 34 | 61 |
| Total | 54 | 80 |
| Estimated coverage | 37.0% | 23.75% |

**Notable observations:**

- Green represents elements classified as covered, while red represents elements classified as not observed.
- Despite achieving **61.5% source-line coverage**, only 19 of the 80 LLVM CFG edges were classified as covered.
- Despite 3,349 entries into `BZ2_bzWrite`, the `fwrite()` path at source lines **4397–4401** remained uncovered.
- The following condition was evaluated, but its true branch was not exercised during the coverage replay:

```c
if (bzf->strm.avail_out < BZ_MAX_UNUSED)
```

- A possible improvement is to introduce larger or less-compressible seed inputs to increase the likelihood of producing compressed output during `BZ2_bzWrite`, rather than only during compression finalization. This improvement remains untested.
- Uncovered paths are potential targets for additional testing. Not observed does not necessarily mean unreachable.
- Since GCC and LLVM may produce different control-flow structures, the CFG coverage mapping is inferred from source-level evidence rather than directly measured at the LLVM level.

**Artifacts:** [Full PDF](Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage.pdf) | [SVG](Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage.svg) | [DOT](Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage.dot) | [Mapping summary](Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage_summary.txt) | [LCOV source coverage](Compression-BZ2_bzWrite/Task3-Coverage/web/compression/bzip2.c.gcov.html)

**Graph rendering commands:**

```bash
dot -Tsvg Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage.dot \
  -o Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage.svg

dot -Tpdf Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage.dot \
  -o Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage.pdf
```

### 3. Whole-Program Call Graph — Decompression Coverage

The same Task 1 call graph, coloured with the function counts from the decompression LCOV data.

![Decompression Coverage-Mapped Call Graph](Shared/Task4-Annotated-CallGraph-Decompression/callgraph_decompression_coverage_full.svg)

| Function classification | Count |
|---|---:|
| Green — executed | 32 |
| Red — zero recorded hits | 74 |
| Gray — library / not measured | 40 |
| Total functions | 146 |

**Combined view — compression vs. decompression:**

![Compression vs Decompression Call Graph](Shared/Task4-Compression-vs-Decompression/callgraph_compression_vs_decompression.svg)

| Executed by | Functions |
|---|---:|
| Both campaigns | 10 |
| Compression only | 37 |
| Decompression only | 22 |
| Neither | 37 |

**Notable observations:**

- `uncompressStream`, `BZ2_bzRead`, `BZ2_decompress` and the unRLE functions are executed; `compressStream`, `BZ2_bzWrite` and `BZ2_compressBlock` are not.
- Only 10 functions are shared (mainly startup, memory allocation and file-name handling); the two campaigns test mostly separate code.
- Edges are static possible calls, not measured calls.

**Artifacts:** [Decompression PDF](Shared/Task4-Annotated-CallGraph-Decompression/callgraph_decompression_coverage_full.pdf) | [SVG](Shared/Task4-Annotated-CallGraph-Decompression/callgraph_decompression_coverage_full.svg) | [DOT](Shared/Task4-Annotated-CallGraph-Decompression/callgraph_decompression_coverage_full.dot) | [Combined PDF](Shared/Task4-Compression-vs-Decompression/callgraph_compression_vs_decompression.pdf) | [Combined DOT](Shared/Task4-Compression-vs-Decompression/callgraph_compression_vs_decompression.dot)

### 4. `uncompressStream` CFG — Decompression Coverage

Here block coverage is **measured directly**, not inferred: we added a counter to the start of every LLVM basic block of `uncompressStream`, built it, and replayed all 475 queue inputs.

![uncompressStream Coverage-Mapped CFG](Decompression-uncompressStream/Task4-Mapping/uncompressStream_CFG_coverage.svg)

| Classification | Basic blocks | CFG edges |
|---|---:|---:|
| Executed | 49 | 54 |
| Never executed | 31 | 55 |
| Total | 80 | 109 |
| Coverage | 61.25% | 49.5% |

**Commands:**

```bash
python3 cfg_tools.py instrument bzip2.ll bzip2_bb.ll uncompressStream blocks.txt
clang -O0 -g -w bzip2_bb.ll bbcov.c -o bzip2-bb
for f in out/default/queue/id*; do
  BBCOV_OUT=hits.txt ./bzip2-bb -d -c -f "$f" > /dev/null 2>&1
done
python3 cfg_tools.py cfg .uncompressStream.dot bzip2.ll uncompressStream blocks.txt hits.txt \
  cfg_labeled.dot uncompressStream_CFG_coverage.dot "..."
dot -Tsvg uncompressStream_CFG_coverage.dot -o uncompressStream_CFG_coverage.svg
```

**Notable observations:**

- Line coverage is 70.6%, but only 49.5% of CFG edges were taken.
- Line 5440 ran 718 times, yet block `if.then9` (its `goto errhandler`) never executed. Line coverage hides this.
- Many never-executed blocks belong to the I/O, memory and panic error handlers, which cannot be reached by changing the input file alone.

**Artifacts:** [Full PDF](Decompression-uncompressStream/Task4-Mapping/uncompressStream_CFG_coverage.pdf) | [SVG](Decompression-uncompressStream/Task4-Mapping/uncompressStream_CFG_coverage.svg) | [DOT](Decompression-uncompressStream/Task4-Mapping/uncompressStream_CFG_coverage.dot) | [Block list](Decompression-uncompressStream/Task4-Mapping/blocks.txt) | [Executed blocks](Decompression-uncompressStream/Task4-Mapping/hits.txt)

---

## Comparative Analysis and Key Findings

### Compression vs. Decompression

| Metric | Compression | Decompression |
|---|---:|---:|
| Target function | `BZ2_bzWrite` | `uncompressStream` |
| Fuzzing duration | 25 hours | 24 h 08 m (2 sessions) |
| Initial seeds | 4 | 5 |
| Total executions | 25,105,223 | 116,713,924 |
| Average executions/sec | 278.95 | ~1,343 |
| Final corpus size | 956 | 475 |
| Saved crashes | 0 | 67 (2 bugs) |
| Saved hangs | 0 | 0 |
| AFL++ bitmap density | 29.53% | 18.66% |
| Stability | 100% | 100% |
| Overall source-line coverage | 43.6% | 29.4% |
| Overall function coverage | 44.3% | 30.2% |
| Target function line coverage | 61.5% | 70.6% |
| Executed functions in call graph | 47 / 106 | 32 / 106 |
| CFG node coverage | 37.0% (inferred) | 61.25% (measured) |
| CFG edge coverage | 23.75% (inferred) | 49.5% (measured) |

### Notable Comparative Observations

- **Seed selection:** Compression accepts any bytes, so simple text and binary seeds work. Decompression rejects anything without a valid header, so its seeds had to be real `.bz2` files. The seed experiment confirmed this: valid seeds reached 471 edges in 1 hour versus 416 for a single `a`.
- **Fuzzing effectiveness:** Decompression ran about 5× faster (~1,343 vs 279 exec/s) because most mutated inputs are rejected early. It plateaued sooner (472 edges after ~9 h) with a smaller corpus (475 vs 956). Both had 100% stability.
- **Crashes and hangs:** Compression found nothing in 25 h. Decompression found 67 crashes in 2 bugs: the `obuf` stack overflow caused by line 5444 (`6000` instead of `5000`), and the heap read before `tt[]` at line 3369. The decompressor parses untrusted data, so that is where the bugs are.
- **Source coverage:** Compression covered more of the program (43.6% vs 29.4%) because compressing touches more code (sorting, Huffman coding). Decompression covered more of its target function (70.6% vs 61.5%).
- **Call graph coverage:** Only 10 functions were executed by both campaigns; 37 only by compression and 22 only by decompression. The two campaigns are complementary.
- **CFG coverage:** In `BZ2_bzWrite` the `fwrite()` path (lines 4397–4401) was never reached. In `uncompressStream` the I/O, memory and panic handlers and the `goto errhandler` at line 5440 were never reached.

### Limitations and Possible Improvements

- Coverage-guided fuzzing does not guarantee complete path coverage.
- No saved crashes or hangs does not establish that the program is bug-free.
- For compression, LLVM CFG coverage was inferred from GCC source-level coverage; for decompression it was measured with a per-block counter.
- For compression, larger or less-compressible inputs could be investigated to exercise the uncovered `fwrite()` path in `BZ2_bzWrite`.
- **Decompression-specific improvements:**
  - Fix line 5444 (pass `5000` / `sizeof(obuf)`) and fuzz again, so AFL++ stops hitting the same overflow and can go deeper.
  - Add a dictionary with bzip2 magic values (`BZh`, block header `0x314159265359`, end-of-stream `0x177245385090`) to help mutations pass the header checks.
  - Fault injection (failing `fread`/`malloc`) to reach the error handlers that input files alone cannot reach.
  - Replay crashes with `symbolize=0` for speed; enable symbolize only for the few crashes that are inspected in detail.
