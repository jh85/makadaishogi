#!/usr/bin/env python3
"""Break one rule at a time in a copy of the engine and check that the
tests notice. Each mutant is built in a temporary directory together with
the unmodified tests; it is caught if tests/unit_tests or a short
tests/selfcheck, tests/gamecheck or tests/mate_test run fails.

Note what each test can see: the slow generator (tests/slow_movegen.cpp)
shares the piece table (src/types.cpp) and Position::apply (conversion,
promotion) with the engine, so mutants there must be caught by the unit
tests and the invariants of tests/selfcheck, not by the generator
comparison.

Usage: python3 tests/mutation_check.py [-j N] [names...]
"""

import argparse
import concurrent.futures
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# name, file, old text, new text
MUTANTS = [
    # Movement (sections 4-7).
    ("spirit piece captures a spirit piece", "src/movegen.cpp",
     "return e && colorOf(e) != colorOf(q) && !(info(q).spirit && info(e).spirit);",
     "return e && colorOf(e) != colorOf(q);"),
    ("go-between may be displaced", "src/movegen.cpp",
     "return mayCaptureBy(q, e) && !info(e).goBetween;", "return mayCaptureBy(q, e);"),
    ("odori: landing square need not be free", "src/movegen.cpp",
     "    if (!canLand(land)) return;\n", ""),
    ("odori: every jumped enemy piece captured", "src/movegen.cpp",
     "for (int mask = 0; mask < (1 << nm); ++mask) {", "for (int mask = (1 << nm) - 1; mask < (1 << nm); ++mask) {"),
    ("lion igui of a pair: both orders", "src/movegen.cpp",
     "if (dist(s_, b) != 1 || pairEmitted(a, b)) add(s_, {a, b});", "add(s_, {a, b});"),
    ("lion igui of a pair: spirit exception ignored", "src/movegen.cpp",
     "    if (ga >= 0 && gb >= 0 && ga != gb) return true;\n    return sfenKey(a) < sfenKey(b);",
     "    return sfenKey(a) < sfenKey(b);"),
    ("lion: no igui of one piece", "src/movegen.cpp",
     "else if (capturable(t)) add(s_, {t});       // igui of one piece", "else if (false) add(s_, {t});"),
    ("lion dog: igui of leading pieces only", "src/movegen.cpp",
     "for (int mask = 1; mask < (1 << nc); ++mask) {  // igui: a non-empty set",
     "for (int mask = 1; mask < (1 << nc); mask = mask * 2 + 1) {"),
    ("lion dog: no leap over a piece", "src/movegen.cpp",
     "if (empty(t)) add(t);                  // lion-dog move", "if (empty(t) && nc == 0) add(t);"),
    ("hook: second leg after a capture", "src/movegen.cpp",
     "        if (!empty(c)) return;\n", ""),
    ("hook: second leg turns one way only", "src/movegen.cpp",
     "if (d.dx * d2.dx + d.dy * d2.dy != 0) continue;\n          slideFrom(c, d2",
     "if (d.dx * d2.dx + d.dy * d2.dy != 0 || j % 2) continue;\n          slideFrom(c, d2"),
    ("emperor: no safety test", "src/movegen.cpp",
     "if (!canCapture(after, ~us, out[i].to, false)) out[keep++] = out[i];", "out[keep++] = out[i];"),
    ("emperor: safety test counts the enemy emperor", "src/movegen.cpp",
     "if (!canCapture(after, ~us, out[i].to, false)) out[keep++] = out[i];",
     "if (!canCapture(after, ~us, out[i].to, true)) out[keep++] = out[i];"),
    ("hasLegalMove ignores emperors", "src/movegen.cpp",
     "  for (int i = 0; i < ne; ++i) {\n    generatePieceMoves(pos, emperors[i], out);",
     "  for (int i = 0; i < 0; ++i) {\n    generatePieceMoves(pos, emperors[i], out);"),
    # Can capture (9.4) and the result of a move (9.1, 9.2).
    ("can capture: emperor captures always safe", "src/movegen.cpp",
     "if (!canCapture(after, ~x, d, false)) return true;", "return true;"),
    ("can capture: lion igui radius 1", "src/movegen.cpp",
     "if (mv.lion && r <= 2) return true;", "if (mv.lion && r <= 1) return true;"),
    ("can capture: hook movers not in the reach table", "src/movegen.cpp",
     "if (mv.hook || mv.emperor) set(dx, dy);", "if (mv.emperor) set(dx, dy);"),
    ("escape: emperors cannot capture the escaped piece", "src/movegen.cpp",
     "!canCapture(after, ~c, m.to, true);", "!canCapture(after, ~c, m.to, false);"),
    ("escape: a converted piece still decides", "src/movegen.cpp",
     "!inCamp(m.to, c) && deciding(after.board[m.to]) &&", "!inCamp(m.to, c) &&"),
    ("escape: from outside the camp", "src/movegen.cpp",
     "return deciding(q) && inCamp(m.from, c) && !inCamp(m.to, c)", "return deciding(q) && !inCamp(m.to, c)"),
    ("no royal piece: game not over (9.2)", "src/movegen.cpp",
     "  if (!royalRule()) return Outcome::Ongoing;\n  const int s = pos.royals(Sente)",
     "  return Outcome::Ongoing;\n  const int s = pos.royals(Sente)"),
    ("perft expands finished games", "src/movegen.cpp",
     "    if (moveResult(pos, m, next) != Outcome::Ongoing) continue;\n    n += perft", "    n += perft"),
    # Conversion and promotion (7.2, 8).
    ("conversion: the first captured spirit decides", "src/position.cpp",
     "for (int i = n - 1; i >= 0; --i) {", "for (int i = 0; i < n; ++i) {"),
    ("conversion: no exemption under royal", "src/position.cpp",
     "if (!(royalRule() && info(q).exempt))", "if (true)"),
    ("promotion by capture: odori captures do not count", "src/position.cpp",
     "m.to != m.from && n > 0", "m.to != m.from && pos.board[m.to]"),
    ("promotion: exit-type piece promotes on entering", "src/position.cpp",
     "case Timing::Exit: return inCamp(from, c) && !inCamp(to, c);", "case Timing::Exit: return inCamp(to, c);"),
    ("promotion: enter-type piece must enter from outside", "src/position.cpp",
     "case Timing::Enter: return inCamp(to, c);", "case Timing::Enter: return inCamp(to, c) && !inCamp(from, c);"),
    # Piece table (section 3).
    ("prince not royal", "src/types.cpp",
     "i.royal = k == King || k == PromKing || k == PromDrunkElephant;", "i.royal = k == King || k == PromKing;"),
    ("promoted go-between is a go-between", "src/types.cpp",
     "i.goBetween = k == GoBetween;", "i.goBetween = i.base == GoBetween;"),
    ("hook mover promotes under camp", "src/types.cpp",
     "if (k == HookMover || k == Capricorn) return captureRule();", "if (k == Capricorn) return captureRule();"),
    ("kirin odori of 3", "src/types.cpp",
     "{\"KR\", \"kirin\", \"麒麟\", odori(2, kOrth, kDiag)", "{\"KR\", \"kirin\", \"麒麟\", odori(3, kOrth, kDiag)"),
    ("left chariot mirrored", "src/types.cpp",
     "slideStep({F, FR, BL}, {L})", "slideStep({F, FL, BR}, {L})"),
    # Notation (10.1).
    ("SFEN: empty-square count with a leading zero", "src/notation.cpp",
     "if (num[0] == '0') return fail(", "if (false) return fail("),
    ("SFEN: move number with a leading zero", "src/notation.cpp",
     "if (n[0] == '0') return fail(error, \"bad move number \" + n);", "if (false) return fail(error, \"\");"),
    ("SFEN: promoted kinds that do not exist", "src/notation.cpp",
     "    if (!validKind(static_cast<Kind>(k)))\n", "    if (false)\n"),
    # Game (9.3) and the random player.
    ("repetition: threefold", "src/game.cpp", "if (count >= 4)", "if (count >= 3)"),
    ("repetition: start position not counted", "src/game.cpp",
     "  seen_[start.key()].push_back(0);\n", ""),
    ("repetition before the result of the move", "src/game.cpp",
     "  if (!moveEnd_.over()) {\n    int count", "  {\n    int count"),
    ("no legal move: the side to move wins", "src/game.cpp",
     "return status_ = {winner(~p.sideToMove), EndReason::NoMoves};",
     "return status_ = {winner(p.sideToMove), EndReason::NoMoves};"),
    ("random player: one stream for both sides", "src/game.cpp",
     "Rng streams[2] = {Rng(derive.next()), Rng(derive.next())};", "Rng streams[2] = {Rng(seed), Rng(seed)};"),
    # Check, mate and the solver (stage 3).
    ("check: emperors ignored for a single royal", "src/mate.cpp",
     "if (nr == 1) return canCapture(pos, a, royals[0]);", "if (nr == 1) return canCapture(pos, a, royals[0], false);"),
    ("check: one of two royals is enough", "src/mate.cpp",
     "if (hit == nr) return true;", "if (hit > 0) return true;"),
    ("mated without check", "src/mate.cpp",
     "  if (!fastInCheck(pos, us)) return false;\n  for (const Move& m : generateLegal(pos)) {",
     "  for (const Move& m : generateLegal(pos)) {"),
    ("mate: leaving no legal move is not a win", "src/mate.cpp",
     "    if (!hasLegalMove(c)) return true;\n    if (!last", "    if (!last"),
    ("mate: non-checking attacker moves", "src/mate.cpp",
     "if (!last && fastInCheck(c, d)) out.push_back", "if (!last) out.push_back"),
    ("mate: a defender's win does not refute", "src/mate.cpp",
     "      out.push_back(Child{m, c.key(), bns::NoMateView(), true, 0});\n      if (last) break;\n      continue;",
     "      continue;"),
    # (One ply short is nearly equivalent: at the last OR ply a win at once
    # cannot occur after an escape, only a move that leaves no legal move.)
    ("mate: ply limit two short", "src/mate.cpp",
     "const bool atLimit = ply + 1 >= maxPly_;", "const bool atLimit = ply + 3 >= maxPly_;"),
    ("mate: cycles allowed", "src/mate.cpp",
     "if (atLimit || std::find(path_.begin(), path_.end(), ch.hash) != path_.end()) {", "if (atLimit) {"),
]

TESTS = (("unit_tests", []),
         ("selfcheck", ["--games", "2", "--scatter", "150", "--max-plies", "300"]),
         ("gamecheck", ["--games", "8"]),
         ("mate_test", ["--games", "3", "--positions", "90", "--deep", "6"]))


def run(mutant, cxx):
    name, path, old, new = mutant
    with tempfile.TemporaryDirectory() as tmp:
        for d in ("src", "tests"):
            shutil.copytree(os.path.join(ROOT, d), os.path.join(tmp, d),
                            ignore=shutil.ignore_patterns("unit_tests", "selfcheck", "gamecheck", "mate_test", "*.py"))
        target = os.path.join(tmp, path)
        text = open(target).read()
        if text.count(old) != 1:
            return name, "BAD MUTANT (pattern found %d times)" % text.count(old)
        open(target, "w").write(text.replace(old, new))
        src = [os.path.join(tmp, "src", f) for f in
               ("types.cpp", "position.cpp", "notation.cpp", "movegen.cpp", "game.cpp", "mate.cpp")]
        lib = src + [os.path.join(tmp, "tests", "slow_movegen.cpp")]
        caught = []
        for prog, args in TESTS:
            exe = os.path.join(tmp, prog)
            build = subprocess.run([cxx, "-std=c++17", "-O2", "-I", os.path.join(tmp, "src"), "-o", exe]
                                   + lib + [os.path.join(tmp, "tests", prog + ".cpp")],
                                   capture_output=True, text=True)
            if build.returncode != 0:
                return name, "BUILD FAILED\n" + build.stderr[-2000:]
            try:
                r = subprocess.run([exe] + args, capture_output=True, text=True, timeout=900)
                failed = r.returncode != 0
            except subprocess.TimeoutExpired:
                failed = True  # a mutant that makes a test hang is noticed too
            if failed:
                caught.append(prog)
        return name, ("caught by " + ", ".join(caught)) if caught else "NOT CAUGHT"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("-j", type=int, default=max(1, (os.cpu_count() or 4) // 2))
    ap.add_argument("names", nargs="*")
    a = ap.parse_args()
    cxx = os.environ.get("CXX", "g++")
    mutants = [m for m in MUTANTS if not a.names or any(n in m[0] for n in a.names)]
    bad = 0
    with concurrent.futures.ThreadPoolExecutor(a.j) as ex:
        for name, result in ex.map(lambda m: run(m, cxx), mutants):
            ok = result.startswith("caught")
            bad += not ok
            print("%-55s %s" % (name, result), flush=True)
    print("%d/%d mutants caught" % (len(mutants) - bad, len(mutants)))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
