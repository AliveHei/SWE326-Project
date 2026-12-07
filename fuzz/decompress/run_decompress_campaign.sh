#!/usr/bin/env bash
# SWE326 project - Student B - decompression fuzzing campaign (AFL++)
#
# Builds an AFL++/ASan-instrumented bzip2, creates a small seed corpus,
# and starts afl-fuzz in a detached tmux session named "decomp".
#
# Usage (inside WSL):
#   bash run_decompress_campaign.sh [path/to/bzip2.c]
#
# Attach to the fuzzer UI:   tmux attach -t decomp
# Detach (leave it running): Ctrl+b then d
set -euo pipefail

SRC="${1:-/mnt/c/Study/KFUPM/Terms/Term 261/SWE326/Project/bzip2.c}"
WORK="$HOME/fuzz-decompress"

if [ -d "$WORK/out" ]; then
  echo "ERROR: $WORK/out already exists - refusing to overwrite a previous campaign." >&2
  echo "Move or rename it first if you really want to start over." >&2
  exit 1
fi

mkdir -p "$WORK/seeds" "$WORK/seed_src"
cd "$WORK"
cp "$SRC" bzip2.c

# ---------------------------------------------------------------------------
# 1. Build: AFL++ instrumentation + AddressSanitizer.
#    ASan is needed because bzip2 installs its own SIGSEGV handler (lines
#    6772/6775) that would turn crashes into a normal exit, and because the
#    stack overflow at line 5444 often does not segfault on its own.
# ---------------------------------------------------------------------------
echo "[*] Building bzip2-asan ..."
AFL_USE_ASAN=1 afl-clang-fast -g -O1 -w -o bzip2-asan bzip2.c

# ---------------------------------------------------------------------------
# 2. Seeds: small valid .bz2 files. Every seed must decompress to < 5000
#    bytes, otherwise it triggers the planted overflow immediately and
#    afl-fuzz refuses to start.
# ---------------------------------------------------------------------------
echo "[*] Creating seeds ..."
printf 'hello world\n'                       > seed_src/hello.txt
: >                                            seed_src/empty.txt
head -c 4000 /dev/zero | tr '\0' 'A'         > seed_src/repeat_A.txt   # long runs -> RLE paths
head -c 1024 /dev/urandom                    > seed_src/random.bin     # incompressible data
head -c 3000 bzip2.c                         > seed_src/text.txt       # normal text

bzip2 -9 -c seed_src/hello.txt    > seeds/hello.bz2
bzip2 -9 -c seed_src/empty.txt    > seeds/empty.bz2
bzip2 -1 -c seed_src/repeat_A.txt > seeds/repeat_A.bz2
bzip2 -9 -c seed_src/random.bin   > seeds/random.bz2
bzip2 -5 -c seed_src/text.txt     > seeds/text.bz2
cat seeds/hello.bz2 seeds/text.bz2 > seeds/multistream.bz2  # 2 streams -> outer while loop
printf 'this is not a bzip2 file\n' > seeds/not_bzip2.txt    # magic error -> trycat path (-f)

# Leak detection is disabled: the trycat path in uncompressStream never calls
# BZ2_bzReadClose, so every non-bzip2 input "leaks" and LeakSanitizer would
# report it as a crash, drowning out the real memory-corruption bugs.
export ASAN_OPTIONS="detect_leaks=0:abort_on_error=1:symbolize=0"

echo "[*] Checking that no seed crashes the target ..."
for f in seeds/*; do
  if ! ./bzip2-asan -d -c -f "$f" > /dev/null 2> /tmp/seedcheck.err; then
    if grep -q "AddressSanitizer" /tmp/seedcheck.err; then
      echo "ERROR: seed $f crashes the target - remove it." >&2; exit 1
    fi
  fi
done
ls -l seeds

# ---------------------------------------------------------------------------
# 3. Launch afl-fuzz in tmux
# ---------------------------------------------------------------------------
EXTRA_ENV="AFL_SKIP_CPUFREQ=1 ASAN_OPTIONS=$ASAN_OPTIONS"
if grep -q '^|' /proc/sys/kernel/core_pattern; then
  echo "[!] core_pattern is piped (WSL default); setting AFL_I_DONT_CARE_ABOUT_MISSING_CRASHES=1"
  echo "    (better: echo core | sudo tee /proc/sys/kernel/core_pattern)"
  EXTRA_ENV="$EXTRA_ENV AFL_I_DONT_CARE_ABOUT_MISSING_CRASHES=1"
fi

FUZZ_CMD="env $EXTRA_ENV afl-fuzz -i seeds -o out -m none -- ./bzip2-asan -d -c -f @@"

{
  echo "# Decompression campaign - started $(date -Is)"
  echo "# Host: $(uname -a)"
  echo "# CPU:  $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ //') ($(nproc) threads)"
  echo "# RAM:  $(free -h | awk '/Mem:/ {print $2}')"
  echo "# afl-fuzz: $(afl-fuzz -h 2>&1 | head -1)"
  echo "# Build:"
  echo "AFL_USE_ASAN=1 afl-clang-fast -g -O1 -w -o bzip2-asan bzip2.c"
  echo "# Fuzz:"
  echo "$FUZZ_CMD"
} > command_lines.txt

tmux new-session -d -s decomp "$FUZZ_CMD; echo; echo '[afl-fuzz exited]'; bash"

echo
echo "[+] Campaign started in tmux session 'decomp' (workdir: $WORK)"
echo "    View it:   tmux attach -t decomp     (detach: Ctrl+b then d)"
echo "    Commands recorded in $WORK/command_lines.txt"
