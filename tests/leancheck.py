#!/usr/bin/env python3
"""Compare the engine with the Lean model (lean/.lake/build/bin/maka-lean).

1. Sample positions (lean/results/sample_positions_*.txt): for every
   position, the legal move set, the position after every legal move and
   the result of that move ("transitions"), and the status.
2. Random games of the engine (maka play, half of them with the mate
   search of stage 3 and half without), replayed move by move through
   both programs: the canonical text of every move, the position after it,
   the status after it, and the legal move set every --legal-every plies;
   the final status is also compared with the result maka play reported.

Every difference is printed with its SFEN and move. Both programs speak
the line protocol of docs/FORMAT.md; the work is split over processes.

Usage: tests/leancheck.py [--jobs N] [--positions N] [--games N]
                          [--max-plies N] [--legal-every N]
"""

import argparse
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENGINE = os.path.join(ROOT, "maka")
LEAN = os.path.join(ROOT, "lean", ".lake", "build", "bin", "maka-lean")
SAMPLES = [os.path.join(ROOT, "lean", "results", f)
           for f in ("sample_positions_start.txt", "sample_positions_rich.txt")]
SETTINGS = [("escape", "camp"), ("escape", "capture"), ("royal", "camp"), ("royal", "capture")]


def run(program, lines):
    """Feeds the lines to `program batch` (or maka-lean) and returns its output lines."""
    cmd = [ENGINE, "batch"] if program == "engine" else [LEAN]
    out = subprocess.run(cmd, input="\n".join(lines + ["quit"]) + "\n", capture_output=True,
                         text=True, check=True).stdout
    return out.splitlines()


def sfen3(s):
    return " ".join(s.split()[:3])


class Reader:
    def __init__(self, lines):
        self.lines, self.i = lines, 0

    def next(self):
        line = self.lines[self.i]
        self.i += 1
        return line

    def block(self):
        out = []
        while True:
            line = self.next()
            if line == "end":
                return out
            out.append(line)


# ---------------------------------------------------------------- positions

def position_commands(items):
    lines, last = [], None
    for opt, board, side in items:
        if opt != last:
            lines.append("options %s %s" % opt)
            last = opt
        lines += ["position sfen %s %s -" % (board, side), "legal", "transitions", "status"]
    return lines


def parse_positions(program, items, out):
    r = Reader(out)
    res, last = [], None
    for opt, _, _ in items:
        if opt != last:
            assert r.next() == "ok", program
            last = opt
        assert r.next() == "ok", program
        legal = set(r.next().split()[1:])
        trans = {}
        for line in r.block():
            f = line.split()
            trans[f[0]] = (" ".join(f[1:4]), " ".join(f[4:]))
        res.append((legal, trans, r.next()))
    return res


def check_positions(items, jobs):
    chunks = [items[i::jobs] for i in range(jobs)]

    def work(chunk):
        chunk = sorted(chunk)
        cmds = position_commands(chunk)
        e = parse_positions("engine", chunk, run("engine", cmds))
        lean = parse_positions("lean", chunk, run("lean", cmds))
        return chunk, e, lean

    diffs, positions, moves = [], 0, 0
    with ThreadPoolExecutor(jobs) as pool:
        for chunk, e, lean in pool.map(work, chunks):
            for (opt, board, side), a, b in zip(chunk, e, lean):
                positions += 1
                moves += len(b[0])
                where = "%s/%s %s %s -" % (opt[0], opt[1], board, side)
                if a[0] != b[0]:
                    diffs.append("%s: legal: engine only %s; lean only %s"
                                 % (where, sorted(a[0] - b[0]), sorted(b[0] - a[0])))
                for m in sorted(set(a[1]) & set(b[1])):
                    if a[1][m] != b[1][m]:
                        diffs.append("%s: after %s: engine %s; lean %s" % (where, m, a[1][m], b[1][m]))
                if set(a[1]) != set(b[1]) and a[0] == b[0]:
                    diffs.append("%s: transition moves differ" % where)
                if a[2] != b[2]:
                    diffs.append("%s: status: engine %s; lean %s" % (where, a[2], b[2]))
    return positions, moves, diffs


# ---------------------------------------------------------------- games

def engine_games(opt, seed, games, max_plies, mate_nodes):
    out = subprocess.run([ENGINE, "play", "--win-rule", opt[0], "--promotion", opt[1], "--seed", str(seed),
                          "--games", str(games), "--max-plies", str(max_plies), "--mate-nodes", str(mate_nodes)],
                         capture_output=True, text=True, check=True).stdout.splitlines()
    res, cur = [], None
    for line in out:
        if line.startswith("game "):
            cur = {"head": line}
            res.append(cur)
        elif line.startswith("moves ") and not line.startswith("moves from the mate search"):
            cur["moves"] = line.split()[1:]
    return res


def check_game(opt, game, legal_every):
    def cmds(play):
        lines = ["options %s %s" % opt, "position startpos", "status", "legal"]
        for i, m in enumerate(game["moves"]):
            lines += ["%s %s" % (play, m), "sfen", "status"]
            if (i + 1) % legal_every == 0:
                lines.append("legal")
        return lines

    outs = {"engine": run("engine", cmds("move")), "lean": run("lean", cmds("play"))}
    recs = {}
    for prog, out in outs.items():
        r = Reader(out)
        assert r.next() == "ok" and r.next() == "ok"
        rec = [(None, None, r.next(), set(r.next().split()[1:]))]
        for i, m in enumerate(game["moves"]):
            played = r.next()
            s = sfen3(r.next()[5:])
            st = r.next()
            lg = set(r.next().split()[1:]) if (i + 1) % legal_every == 0 else None
            rec.append((played, s, st, lg))
        recs[prog] = rec
    diffs = []
    prev = "startpos"
    for i, (a, b) in enumerate(zip(recs["engine"], recs["lean"])):
        m = game["moves"][i - 1] if i else "-"
        if a != b:
            diffs.append("%s/%s game [%s] ply %d, %s then %s: engine %s; lean %s"
                         % (opt[0], opt[1], game["head"], i, prev, m, a, b))
            break
        prev = a[1] or prev
    final = recs["lean"][-1][2]
    head = game["head"]
    if "cutoff" not in head and "adjudicated" not in head:
        words = final.split()
        want = {"ongoing": "ongoing"}.get(words[1], None)
        if words[1] == "win":
            want = "%s wins (%s)" % (words[2], words[3])
        elif words[1] == "draw":
            want = "draw (%s)" % words[2]
        if want not in head:
            diffs.append("game [%s]: lean final status %s" % (head, final))
    plies = len(game["moves"])
    return plies, diffs


def check_games(games, max_plies, legal_every, jobs):
    tasks = []
    # Half of the games uniformly random, half with the mate search (the
    # default random player of maka play).
    for k, opt in enumerate(SETTINGS):
        for g in engine_games(opt, 1000 * (k + 1), (games + 1) // 2, max_plies, 0):
            tasks.append((opt, g))
        for g in engine_games(opt, 1000 * (k + 1) + 500, games // 2, max_plies, 30):
            tasks.append((opt, g))
    diffs, plies = [], 0
    with ThreadPoolExecutor(jobs) as pool:
        for n, d in pool.map(lambda t: check_game(t[0], t[1], legal_every), tasks):
            plies += n
            diffs += d
    return len(tasks), plies, diffs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--jobs", type=int, default=max(1, min(30, (os.cpu_count() or 2) - 2)))
    ap.add_argument("--positions", type=int, default=0, help="limit (0 = all sample positions)")
    ap.add_argument("--games", type=int, default=10, help="random games per setting")
    ap.add_argument("--max-plies", type=int, default=600)
    ap.add_argument("--legal-every", type=int, default=5)
    a = ap.parse_args()
    for p in (ENGINE, LEAN):
        if not os.path.exists(p):
            sys.exit("missing %s (build the engine with make; the Lean model with lean/build.sh)" % p)
    items = []
    for f in SAMPLES:
        with open(f) as fh:
            for line in fh:
                w = line.split()
                if len(w) < 5:
                    continue
                win, prom = w[0].split("/")
                items.append(((win, prom), w[3], w[4]))
    if a.positions:
        items = items[:a.positions]
    n, moves, d1 = check_positions(items, a.jobs)
    print("positions: %d compared, %d legal moves (each: position after it and its result), %d differences"
          % (n, moves, len(d1)))
    for d in d1[:50]:
        print("  " + d)
    g, plies, d2 = check_games(a.games, a.max_plies, a.legal_every, a.jobs)
    print("games: %d replayed, %d plies, %d differences" % (g, plies, len(d2)))
    for d in d2[:50]:
        print("  " + d)
    sys.exit(1 if d1 or d2 else 0)


if __name__ == "__main__":
    main()
