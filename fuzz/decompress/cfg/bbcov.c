/* Basic-block / edge recorder for uncompressStream.
 *
 * instrument_ll.py inserts "call void @__bbcov(i32 <id>)" at the top of every
 * basic block of uncompressStream in bzip2.ll. Block 0 is the entry block.
 * Each process appends the blocks and edges it executes (first time only)
 * to the file named by $BBCOV_OUT, so results survive crashes and exit().
 *   B <block>          block executed
 *   E <from> <to>      edge from -> to taken
 */
#include <stdio.h>
#include <stdlib.h>

#define MAXB 1024

static int prev = -1;
static unsigned char seenB[MAXB];
static unsigned char seenE[MAXB][MAXB / 8];

static void rec(const char *kind, int a, int b) {
    const char *path = getenv("BBCOV_OUT");
    if (!path) return;
    FILE *f = fopen(path, "a");
    if (!f) return;
    if (b < 0) fprintf(f, "%s %d\n", kind, a);
    else       fprintf(f, "%s %d %d\n", kind, a, b);
    fclose(f);
}

void __bbcov(int id) {
    if (id < 0 || id >= MAXB) return;
    if (id == 0) prev = -1;                 /* new call of the function */
    if (!seenB[id]) { seenB[id] = 1; rec("B", id, -1); }
    if (prev >= 0 && !(seenE[prev][id >> 3] & (1 << (id & 7)))) {
        seenE[prev][id >> 3] |= (unsigned char)(1 << (id & 7));
        rec("E", prev, id);
    }
    prev = id;
}
