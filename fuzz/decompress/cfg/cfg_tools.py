#!/usr/bin/env python3
"""Helpers for the decompression CFG / call-graph coverage figures.

Subcommands
  instrument <in.ll> <out.ll> <func> <blocks.txt>
      Insert `call void @__bbcov(i32 N)` at the top of every basic block of
      <func>; write the block-id -> block-name table to <blocks.txt>.

  cfg <cfg.dot> <in.ll> <func> <blocks.txt> <hits.txt> <out_labeled.dot> <out_cov.dot> <title>
      Take LLVM's `opt -passes=dot-cfg` output and produce
        - a neutral labeled CFG (C line numbers added, no heat colours)
        - a coverage CFG: green = executed, red = never executed,
          solid green edge = taken, dashed red edge = never taken.

  callgraph <callgraph.dot> <lcov.info> <out.dot> <title> [partner_func.html <out_combined.dot>]
      Colour LLVM's `opt -passes=dot-callgraph` output with afl-cov/lcov
      function hit counts. Optionally compare with the compression report.
"""
import re
import sys
from collections import defaultdict, OrderedDict

LABEL_RE = re.compile(r'^([A-Za-z0-9_.$-]+):')
DBG_RE = re.compile(r'!dbg !(\d+)')
DILOC_RE = re.compile(r'^!(\d+) = !DILocation\(line: (\d+)')
TARGETS = ('uncompressStream', 'BZ2_bzWrite')


# --------------------------------------------------------------------------- IR
def read_function(ll_lines, func):
    """Return (start, end) line indexes of the function body in the .ll file."""
    start = None
    for i, line in enumerate(ll_lines):
        if line.startswith('define ') and ('@%s(' % func) in line:
            start = i
        elif start is not None and line.startswith('}'):
            return start, i
    raise SystemExit('function %s not found' % func)


def block_lines(ll_lines, func):
    """Map block name -> sorted C line numbers (from !dbg, ignoring dbg.declare)."""
    diloc = {}
    for line in ll_lines:
        m = DILOC_RE.match(line)
        if m:
            diloc[m.group(1)] = int(m.group(2))
    s, e = read_function(ll_lines, func)
    blocks = OrderedDict()
    cur = 'entry'
    blocks[cur] = set()
    for line in ll_lines[s + 1:e]:
        m = LABEL_RE.match(line)
        if m:
            cur = m.group(1)
            blocks.setdefault(cur, set())
            continue
        if 'llvm.dbg.' in line:
            continue
        for d in DBG_RE.findall(line):
            if d in diloc and diloc[d] > 0:
                blocks[cur].add(diloc[d])
    return OrderedDict((k, sorted(v)) for k, v in blocks.items())


def cmd_instrument(inp, out, func, blocks_txt):
    lines = open(inp).read().split('\n')
    s, e = read_function(lines, func)
    names = []
    new = lines[:s + 1]
    body = lines[s + 1:e]
    # first block may be implicit or explicitly labelled "entry:"
    if not body or not LABEL_RE.match(body[0]):
        names.append('entry')
        new.append('  call void @__bbcov(i32 0)')
    for line in body:
        new.append(line)
        m = LABEL_RE.match(line)
        if m:
            names.append(m.group(1))
            new.append('  call void @__bbcov(i32 %d)' % (len(names) - 1))
    new += lines[e:]
    new.append('declare void @__bbcov(i32)')
    open(out, 'w').write('\n'.join(new) + '\n')
    with open(blocks_txt, 'w') as f:
        for i, n in enumerate(names):
            f.write('%d %s\n' % (i, n))
    print('instrumented %d blocks of %s' % (len(names), func))


# -------------------------------------------------------------------------- CFG
NODE_RE = re.compile(r'^(\s*)(Node0x[0-9a-f]+) \[(.*)label="(.*)"\];\s*$')
EDGE_RE = re.compile(r'^(\s*)(Node0x[0-9a-f]+)(:s\d+)? -> (Node0x[0-9a-f]+)(.*);\s*$')

GREEN_FILL, GREEN_LINE = '#dff3e3', '#2e7d32'
RED_FILL, RED_LINE = '#fde4e2', '#c62828'


def clean_label(label, name, clines, status=None):
    """Drop llvm.dbg.declare noise and add C line numbers under the block name."""
    parts = label.split('\\l')
    out, skip = [], False
    for p in parts:
        if 'llvm.dbg.' in p:
            skip = True
            continue
        if skip and p.startswith('... '):
            continue
        skip = False
        out.append(p)
    lab = '\\l'.join(out)
    extra = 'C lines: ' + (', '.join(map(str, clines)) if clines else '-')
    if status:
        extra += '\\l' + status
    head = '{' + name + ':'
    if lab.startswith(head):
        lab = head + '\\l' + extra + lab[len(head):]
    return lab


def legend_html(title, stats):
    return ('<<table border="0" cellborder="1" cellspacing="0" cellpadding="6">'
            '<tr><td colspan="3" border="0"><font point-size="22"><b>%s</b></font></td></tr>'
            '<tr><td colspan="3" border="0"><font point-size="14">%s</font></td></tr>'
            '<tr><td bgcolor="%s" color="%s"><b>Executed block</b><br/>solid green edge = edge taken</td>'
            '<td bgcolor="%s" color="%s"><b>Never executed</b><br/>dashed red edge = edge never taken</td>'
            '<td border="0"><font point-size="11">Measured by replaying all AFL++ queue inputs through<br/>'
            'a build with a counter at the start of every basic block</font></td></tr>'
            '</table>>') % (title, stats, GREEN_FILL, GREEN_LINE, RED_FILL, RED_LINE)


def cmd_cfg(dot_in, ll, func, blocks_txt, hits_txt, out_labeled, out_cov, title):
    ll_lines = open(ll).read().split('\n')
    clines = block_lines(ll_lines, func)
    id2name = {}
    for line in open(blocks_txt):
        i, n = line.split()
        id2name[int(i)] = n
    hitB, hitE = set(), set()
    for line in open(hits_txt):
        p = line.split()
        if p and p[0] == 'B':
            hitB.add(id2name[int(p[1])])
        elif p and p[0] == 'E':
            hitE.add((id2name[int(p[1])], id2name[int(p[2])]))

    src = open(dot_in).read().split('\n')
    node2name = {}
    for line in src:
        m = NODE_RE.match(line)
        if m:
            node2name[m.group(2)] = m.group(4)[1:].split(':')[0].split('\\l')[0]

    n_edges = sum(1 for l in src if EDGE_RE.match(l))
    n_edges_hit = 0
    for l in src:
        m = EDGE_RE.match(l)
        if m and (node2name[m.group(2)], node2name[m.group(4)]) in hitE:
            n_edges_hit += 1
    n_blocks = len(node2name)
    n_blocks_hit = sum(1 for n in node2name.values() if n in hitB)

    for mode, path in (('plain', out_labeled), ('cov', out_cov)):
        out = []
        for line in src:
            if line.startswith('digraph'):
                out.append(line)
                out.append('\tlabelloc="t"; fontname="Helvetica"; nodesep=0.35; ranksep=0.45;')
                continue
            if line.strip().startswith('label="CFG for'):
                if mode == 'plain':
                    out.append('\tlabel=<<font point-size="22"><b>%s</b></font><br/>'
                               '<font point-size="14">Generated with clang -O0 -g + opt -passes=dot-cfg; '
                               'C line numbers from debug info (!dbg)</font>>;'
                               % ("CFG for '%s' (bzip2.c line 5416)" % func))
                else:
                    stats = ('Basic blocks executed: %d / %d (%.1f%%)  |  CFG edges taken: %d / %d (%.1f%%)'
                             % (n_blocks_hit, n_blocks, 100.0 * n_blocks_hit / n_blocks,
                                n_edges_hit, n_edges, 100.0 * n_edges_hit / n_edges))
                    out.append('\tlabel=%s;' % legend_html(title, stats))
                continue
            m = NODE_RE.match(line)
            if m:
                ind, nid, attrs, label = m.groups()
                name = node2name[nid]
                if mode == 'plain':
                    lab = clean_label(label, name, clines.get(name, []))
                    out.append('%s%s [shape=record, style=filled, fillcolor="#f7f7f7", color="#455a64", '
                               'fontname="Courier", fontsize=10, label="%s"];' % (ind, nid, lab))
                else:
                    hit = name in hitB
                    lab = clean_label(label, name, clines.get(name, []),
                                      'EXECUTED' if hit else 'NEVER EXECUTED')
                    out.append('%s%s [shape=record, style=filled, fillcolor="%s", color="%s", penwidth=%s, '
                               'fontname="Courier", fontsize=10, label="%s"];'
                               % (ind, nid, GREEN_FILL if hit else RED_FILL,
                                  GREEN_LINE if hit else RED_LINE, '2' if hit else '1.5', lab))
                continue
            m = EDGE_RE.match(line)
            if m:
                ind, a, port, b, rest = m.groups()
                port = port or ''
                if mode == 'plain':
                    out.append('%s%s%s -> %s [color="#455a64"];' % (ind, a, port, b))
                else:
                    taken = (node2name[a], node2name[b]) in hitE
                    if taken:
                        out.append('%s%s%s -> %s [color="%s", penwidth=2.2];' % (ind, a, port, b, GREEN_LINE))
                    else:
                        out.append('%s%s%s -> %s [color="%s", style=dashed, penwidth=1.4];'
                                   % (ind, a, port, b, RED_LINE))
                continue
            out.append(line)
        open(path, 'w').write('\n'.join(out))
    print('%s: blocks %d/%d, edges %d/%d' % (func, n_blocks_hit, n_blocks, n_edges_hit, n_edges))
    print('never-executed blocks:', ', '.join(
        '%s[%s]' % (n, ','.join(map(str, clines.get(n, [])))) for n in node2name.values() if n not in hitB))


# ------------------------------------------------------------------- call graph
CG_NODE_RE = re.compile(r'^(\s*)(Node0x[0-9a-f]+) \[shape=record,label="\{(.*)\}"\];\s*$')


def read_lcov_fn(path):
    hits = {}
    for line in open(path):
        if line.startswith('FNDA:'):
            c, n = line[5:].strip().split(',', 1)
            hits[n] = int(c)
    return hits


def read_partner_html(path):
    h = open(path, encoding='utf8', errors='ignore').read()
    return {m.group(1): int(m.group(2)) for m in re.finditer(
        r'gcov\.html#L\d+">([^<]+)</a></td>\s*<td class="\w+">(\d+)</td>', h)}


def write_cg(src, out_path, colour_of, legend, edge_note):
    out = []
    for line in src:
        if line.startswith('digraph'):
            out.append(line)
            out.append('\trankdir=LR; labelloc="t"; fontname="Helvetica"; ranksep=1.2; nodesep=0.12; '
                       'concentrate=true;')
            out.append('\tedge [color="#90a4ae", arrowsize=0.6];')
            continue
        if line.strip().startswith('label="Call graph'):
            out.append('\tlabel=%s;' % legend)
            continue
        m = CG_NODE_RE.match(line)
        if m:
            ind, nid, name = m.groups()
            fill, border, extra = colour_of(name)
            if name in TARGETS:
                out.append('%s%s [shape=box, style="filled,bold", fillcolor="%s", color="#1a237e", penwidth=4, '
                           'fontname="Helvetica-Bold", fontsize=18, label="%s\\n(target function)"];'
                           % (ind, nid, fill, name))
            else:
                out.append('%s%s [shape=box, style=filled, fillcolor="%s", color="%s", fontname="Helvetica", '
                           'fontsize=11, label="%s"%s];' % (ind, nid, fill, border, name or 'external', extra))
            continue
        out.append(line)
    open(out_path, 'w').write('\n'.join(out))


def cmd_callgraph(dot_in, lcov, out_dot, title, partner_html=None, out_combined=None):
    src = open(dot_in).read().split('\n')
    dec = read_lcov_fn(lcov)

    def colour_dec(name):
        if name not in dec:
            return '#eceff1', '#90a4ae', ''
        return ('#dff3e3', '#2e7d32', '') if dec[name] > 0 else ('#fde4e2', '#c62828', '')

    hit = sum(1 for v in dec.values() if v > 0)
    legend = ('<<table border="0" cellborder="1" cellspacing="0" cellpadding="6">'
              '<tr><td colspan="4" border="0"><font point-size="26"><b>%s</b></font></td></tr>'
              '<tr><td colspan="4" border="0"><font point-size="16">bzip2.c functions executed: %d / %d '
              '(afl-cov / gcov function counts)</font></td></tr>'
              '<tr><td bgcolor="#dff3e3" color="#2e7d32"><b>Executed</b></td>'
              '<td bgcolor="#fde4e2" color="#c62828"><b>Never executed</b></td>'
              '<td bgcolor="#eceff1" color="#90a4ae"><b>Library / not measured</b></td>'
              '<td color="#1a237e"><b>Thick blue border = task 1 target functions</b></td></tr>'
              '<tr><td colspan="4" border="0"><font point-size="12">Edges: static possible calls from LLVM '
              '(opt -passes=dot-callgraph), not measured calls</font></td></tr></table>>'
              % (title, hit, len(dec)))
    write_cg(src, out_dot, colour_dec, legend, '')
    print('callgraph: %d/%d functions executed' % (hit, len(dec)))

    if partner_html and out_combined:
        comp = read_partner_html(partner_html)

        def colour_both(name):
            if name not in dec:
                return '#eceff1', '#90a4ae', ''
            c, d = comp.get(name, 0) > 0, dec[name] > 0
            if c and d:
                return '#c8e6c9', '#2e7d32', ''
            if c:
                return '#bbdefb', '#1565c0', ''
            if d:
                return '#ffe0b2', '#e65100', ''
            return '#fde4e2', '#c62828', ''

        groups = defaultdict(int)
        for n in dec:
            c, d = comp.get(n, 0) > 0, dec[n] > 0
            groups[(c, d)] += 1
        legend2 = ('<<table border="0" cellborder="1" cellspacing="0" cellpadding="6">'
                   '<tr><td colspan="5" border="0"><font point-size="26"><b>Function coverage: compression vs '
                   'decompression campaigns</b></font></td></tr>'
                   '<tr><td bgcolor="#c8e6c9" color="#2e7d32"><b>Both</b>: %d</td>'
                   '<td bgcolor="#bbdefb" color="#1565c0"><b>Compression only</b>: %d</td>'
                   '<td bgcolor="#ffe0b2" color="#e65100"><b>Decompression only</b>: %d</td>'
                   '<td bgcolor="#fde4e2" color="#c62828"><b>Neither</b>: %d</td>'
                   '<td bgcolor="#eceff1" color="#90a4ae"><b>Library / not measured</b></td></tr>'
                   '<tr><td colspan="5" border="0"><font point-size="14">Union: %d / %d bzip2.c functions executed. '
                   'Compression data: partner afl-cov report (956 inputs, 25 h); decompression: 475 inputs, 24 h. '
                   'Edges are static possible calls.</font></td></tr></table>>'
                   % (groups[(True, True)], groups[(True, False)], groups[(False, True)], groups[(False, False)],
                      groups[(True, True)] + groups[(True, False)] + groups[(False, True)], len(dec)))
        write_cg(src, out_combined, colour_both, legend2, '')
        print('combined: both=%d comp_only=%d dec_only=%d neither=%d' % (
            groups[(True, True)], groups[(True, False)], groups[(False, True)], groups[(False, False)]))


if __name__ == '__main__':
    cmd, args = sys.argv[1], sys.argv[2:]
    {'instrument': cmd_instrument, 'cfg': cmd_cfg, 'callgraph': cmd_callgraph}[cmd](*args)
