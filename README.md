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

*Pending teammate's final graph.*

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

*Pending teammate's final fuzzing results.*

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

*Pending teammate's final coverage report.*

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

*Pending teammate's decompression coverage results and annotated call graph.*

### 4. `uncompressStream` CFG — Decompression Coverage

*Pending teammate's decompression coverage results and annotated CFG.*

---

## Comparative Analysis and Key Findings

### Compression vs. Decompression

| Metric | Compression | Decompression |
|---|---:|---:|
| Target function | `BZ2_bzWrite` | `uncompressStream` |
| Fuzzing duration | 25 hours | TBD |
| Initial seeds | 4 | TBD |
| Total executions | 25,105,223 | TBD |
| Average executions/sec | 278.95 | TBD |
| Final corpus size | 956 | TBD |
| Saved crashes | 0 | TBD |
| Saved hangs | 0 | TBD |
| AFL++ bitmap density | 29.53% | TBD |
| Stability | 100% | TBD |
| Overall source-line coverage | 43.6% | TBD |
| Overall function coverage | 44.3% | TBD |
| Target function line coverage | 61.5% | TBD |
| Executed functions in call graph | 47 / 106 | TBD |
| Inferred CFG node coverage | 37.0% | TBD |
| Inferred CFG edge coverage | 23.75% | TBD |

### Notable Comparative Observations

<!-- Complete after the decompression results are finalized. -->

- **Seed selection:** Compare the initial inputs and their suitability for each functionality.
- **Fuzzing effectiveness:** Compare execution speed, corpus growth, coverage discoveries, and stability.
- **Crashes and hangs:** Compare observed failures and investigate their root causes, if any.
- **Source coverage:** Explain differences in overall and target-function coverage.
- **Call graph coverage:** Identify shared functions and functions exercised exclusively by each campaign.
- **CFG coverage:** Identify important uncovered branches in both target functions.

### Limitations and Possible Improvements

- Coverage-guided fuzzing does not guarantee complete path coverage.
- No saved crashes or hangs does not establish that the program is bug-free.
- LLVM CFG coverage was inferred from GCC source-level coverage rather than directly measured.
- For compression, larger or less-compressible inputs could be investigated to exercise the uncovered `fwrite()` path in `BZ2_bzWrite`.
- **Decompression-specific improvements:** TBD.
