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

### Compression — `BZ2_bzWrite`

We fuzzed the bzip2 compression path using AFL++ for 25 hours.

![Final AFL++ Compression Dashboard](Compression-BZ2_bzWrite/Task2-Fuzzing/final_afl_dashboard.png)

| Campaign metric | Result |
|---|---:|
| Duration | 25 hours |
| Total executions | 25,105,223 |
| Saved corpus inputs | 956 |
| Completed cycles | 113 |
| Saved crashes | 0 |
| Saved hangs | 0 |

**Notable observations:**

- AFL++ completed **25,105,223 executions** and retained **956 corpus inputs** for further testing.
- The campaign completed **113 cycles** with **100% reported stability**.
- AFL++ reported **29.53% bitmap coverage**; this is not the same metric as source-line coverage.
- **No crashes or hangs were saved** during the 25-hour campaign. This does not establish that the program is bug-free.

**Original AFL++ command:**

```bash
afl-fuzz -i campaign_seeds -o official_results -V 90000 -- ./bzip2_afl -z -c
```

**Original AFL++ `fuzzer_stats`:**

<details>
<summary>Show the complete fuzzer_stats file</summary>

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

**Artifacts:**

- [Final AFL++ dashboard](Compression-BZ2_bzWrite/Task2-Fuzzing/final_afl_dashboard.png)
- [Original fuzzer_stats](Compression-BZ2_bzWrite/Task2-Fuzzing/fuzzer_stats)
- [Fuzzing progress data](Compression-BZ2_bzWrite/Task2-Fuzzing/plot_data)
- [Recorded command](Compression-BZ2_bzWrite/Task2-Fuzzing/cmdline)
- [Full campaign archive](Compression-BZ2_bzWrite/Task2-Fuzzing/compression_25h_results.tar.gz)
- [Run details](Compression-BZ2_bzWrite/Task2-Fuzzing/run_details.txt)

The 956 saved corpus inputs were reused for the source-coverage replay in Task 3. No crashes or hangs were saved by AFL++ during this campaign.

### Decompression — `uncompressStream`

*Pending teammate's final fuzzing results.*

---

## Task 3 — Source Code Coverage

### Compression — `BZ2_bzWrite`

We replayed the 956 saved AFL++ corpus inputs against a GCC coverage-instrumented build of bzip2. LCOV and genhtml were used to generate the source coverage report.

**Overall LCOV coverage report:**

![Overall LCOV Coverage](Compression-BZ2_bzWrite/Task3-Coverage/overall_coverage.png)

| Coverage metric | Covered / Total | Percentage |
|---|---:|---:|
| Overall source lines | 1,198 / 2,747 | 43.6% |
| Overall functions | 47 / 106 | 44.3% |
| `BZ2_bzWrite` source lines | 16 / 26 | 61.5% |

**Source-level coverage of BZ2_bzWrite:**

![BZ2_bzWrite Coverage](Compression-BZ2_bzWrite/Task3-Coverage/BZ2_bzWrite_coverage.png)

**Key observations:**

- `BZ2_bzWrite` was entered 3,349 times during coverage replay.
- The `fwrite()` path at source lines 4397–4401 recorded zero hits.
- These uncovered lines identify a testing gap that we discuss in Task 4.

**Artifacts:**

- [LCOV HTML coverage report](Compression-BZ2_bzWrite/Task3-Coverage/web/index.html)
- [Annotated bzip2 source code](Compression-BZ2_bzWrite/Task3-Coverage/web/compression/bzip2.c.gcov.html)
- [Overall coverage screenshot](Compression-BZ2_bzWrite/Task3-Coverage/overall_coverage.png)
- [BZ2_bzWrite coverage screenshot](Compression-BZ2_bzWrite/Task3-Coverage/BZ2_bzWrite_coverage.png)
- [Coverage summary](Compression-BZ2_bzWrite/Task3-Coverage/coverage_summary.txt)
- [LCOV trace data](Compression-BZ2_bzWrite/Task3-Coverage/trace.lcov_total)

**Live demonstration:** Open `Compression-BZ2_bzWrite/Task3-Coverage/web/index.html` locally in a browser to navigate the HTML report and inspect covered and uncovered source lines.

### Decompression — `uncompressStream`

*Pending teammate's final coverage report.*

---

## Task 4 — Coverage Mapping and Analysis

### Compression — Annotated Whole-Program Call Graph

The original whole-program call graph was annotated using function execution counts from the compression coverage replay.

| Function classification | Count |
|---|---:|
| Green — executed | 47 |
| Red — zero recorded hits | 59 |
| Gray — unmeasured | 40 |
| Total functions | 146 |

The graph retains all 322 original static call edges. These edges represent possible calls, **not directly measured call executions**.

**Evidence:**

- [Full annotated call graph (PDF)](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_full.pdf)
- [Annotated call graph overview (PDF)](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_overview.pdf)
- [Full annotated call graph (DOT)](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_full.dot)
- [Function execution counts (CSV)](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_function_counts.csv)
- [Call graph coverage summary](Shared/Task4-Annotated-CallGraph-Compression/callgraph_compression_coverage_summary.txt)

### Compression — Annotated `BZ2_bzWrite` CFG

We mapped source-level coverage evidence onto the original LLVM control flow graph, preserving its basic blocks, instructions, and control-flow edges.

| Classification | Basic blocks | CFG edges |
|---|---:|---:|
| Covered / inferred covered | 20 | 19 |
| Not observed / inferred not observed | 34 | 61 |
| Total | 54 | 80 |

**Interpretation:**

- Green marks blocks and edges classified as covered.
- Red marks blocks and edges classified as not observed.
- LLVM CFG edge coverage was **inferred from C source-line hits and GCC branch coverage**, not measured directly at the LLVM edge level.
- The `fwrite()` path at source lines 4397–4401 received zero hits during the compression coverage replay.
- A path that was not observed is not necessarily unreachable.

**Evidence:**

- [Annotated compression CFG (PDF)](Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage.pdf)
- [Annotated compression CFG (DOT)](Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage.dot)
- [CFG coverage mapping summary](Compression-BZ2_bzWrite/Task4-Mapping/BZ2_bzWrite_CFG_coverage_summary.txt)

### Decompression — Coverage Mapping

*Pending teammate's annotated call graph and `uncompressStream` CFG.*

---
