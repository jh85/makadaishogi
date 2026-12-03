// Tests of the mate solver (src/mate.h) under all four option settings.
//
//  1. The fast predicates (canWinAtOnce, fastInCheck, isMated) equal the
//     definitions of docs/FORMAT.md applied literally (every legal move
//     played out and its result taken from moveResult) on dense, sparse and
//     random-game positions and on "nets" (positions built so that checks
//     and mates are common).
//  2. The solver's verdict equals an exhaustive search of the same model
//     (plain recursion over every legal move, no table, no thresholds;
//     the predicates are the fast ones, which part 1 compares with the
//     literal definitions, because the literal ones nested three plies deep
//     take minutes where emperors stand), with a fresh and a reused solver: at ply limit 3 on the last plies of random games, sparse
//     positions and nets, and at ply limit 5 on nets.
//  3. Every proved mate's line is checked against the model step by step,
//     and the proof is replayed under the full game rules: after A's move,
//     every legal reply of D (not only the escapes) either lets A win at
//     once or leads to a position where the solver proves the mate again
//     within the remaining plies; no reply wins for D.
//
// Usage: mate_test [--seed N] [--games N] [--positions N] [--deep N]

#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <cstring>

#include "check.h"
#include "game.h"
#include "mate.h"
#include "positions.h"

using namespace maka;
using namespace maka::test;

namespace {

void fail(const std::string& what, const Position& p) {
  std::printf("FAIL %s [%s]\n  %s\n", what.c_str(), optionsSummary().c_str(), toSfen(p).c_str());
  ++failures;
}

// ---- The definitions, applied literally ----

bool over(const Position& pos) { return noRoyalResult(pos) != Outcome::Ongoing; }

int countRoyals(const Position& p, Color c) {
  int n = 0;
  for (Piece x : p.board)
    if (x && colorOf(x) == c) {
      const std::string code = info(x).code;
      n += code == "KI" || code == "+KI" || code == "+DE";
    }
  return n;
}

// 9.1 and 9.2 as written, without moveResult, escapes or canCapture: an
// escape is safe if no legal move of the opponent (as if on move) captures
// the piece on its final square.
bool literalWinMove(const Position& pos, const Move& m, const Position& after) {
  const Piece q = pos.board[m.from];
  const Color c = colorOf(q);
  if (royalRule()) return countRoyals(after, ~c) == 0 && countRoyals(after, c) > 0;
  if (!deciding(q) || !inCamp(m.from, c) || inCamp(m.to, c) || !deciding(after.board[m.to])) return false;
  Position t = after;
  t.sideToMove = ~c;
  for (const Move& r : generateLegal(t)) {
    int caps[4];
    const int n = capturedSquares(t, r, caps);
    for (int i = 0; i < n; ++i)
      if (caps[i] == m.to) return false;
  }
  return true;
}

bool literalWin(const Position& pos) {
  if (over(pos)) return false;
  for (const Move& m : generateLegal(pos)) {
    Position c = pos;
    c.apply(m);
    if (literalWinMove(pos, m, c)) return true;
  }
  return false;
}

bool literalInCheck(const Position& pos, Color c) {
  Position q = pos;
  q.sideToMove = ~c;
  return literalWin(q);
}

bool literalMated(const Position& pos) {
  const Color us = pos.sideToMove;
  if (!literalInCheck(pos, us)) return false;
  for (const Move& m : generateLegal(pos)) {
    Position c = pos;
    c.apply(m);
    if (literalWinMove(pos, m, c) || !literalInCheck(c, us)) return false;
  }
  return true;
}

struct Coverage {
  long checks = 0, twoRoyalChecks = 0, mated = 0, positions = 0;
  long stalemateWins = 0, refutations = 0;
};
Coverage coverage;

void checkPredicates(const Position& p) {
  ++coverage.positions;
  for (Color c : {Sente, Gote}) {
    ++checks;
    const bool lit = literalInCheck(p, c);
    if (fastInCheck(p, c) != lit) fail(std::string("fastInCheck ") + (c == Sente ? "sente" : "gote"), p);
    coverage.checks += lit;
    coverage.twoRoyalChecks += lit && royalRule() && p.royals(c) >= 2;
  }
  ++checks;
  if (canWinAtOnce(p) != literalWin(p)) fail("canWinAtOnce", p);
  ++checks;
  const bool mated = literalMated(p);
  if (isMated(p) != mated) fail("isMated", p);
  coverage.mated += mated;
}

// ---- Exhaustive search of the solver's model (mate.h) ----

bool andNode(const Position& pos, int ply, int maxPly, std::vector<uint64_t>& path);

bool orNode(const Position& pos, int ply, int maxPly, std::vector<uint64_t>& path) {
  const Color d = ~pos.sideToMove;
  if (canWinAtOnce(pos)) return true;
  std::vector<Position> checksTo;
  const bool last = ply + 1 >= maxPly;
  for (const Move& m : generateLegal(pos)) {
    Position c = pos;
    c.apply(m);
    if (generateLegal(c).empty()) {
      ++coverage.stalemateWins;
      return true;
    }
    if (!last && fastInCheck(c, d)) checksTo.push_back(c);
  }
  if (last) return false;
  for (const Position& c : checksTo) {
    if (std::find(path.begin(), path.end(), c.key()) != path.end()) continue;
    path.push_back(c.key());
    const bool win = andNode(c, ply + 1, maxPly, path);
    path.pop_back();
    if (win) return true;
  }
  return false;
}

bool andNode(const Position& pos, int ply, int maxPly, std::vector<uint64_t>& path) {
  const Color d = pos.sideToMove;
  std::vector<Position> escapes;
  for (const Move& m : generateLegal(pos)) {
    Position c = pos;
    c.apply(m);
    if (winsAtOnce(pos, m, c)) {
      ++coverage.refutations;
      return false;
    }
    if (!fastInCheck(c, d)) escapes.push_back(c);
  }
  if (escapes.empty()) return true;  // mated, or no legal move
  if (ply + 1 >= maxPly) return false;
  for (const Position& c : escapes) {
    if (std::find(path.begin(), path.end(), c.key()) != path.end()) return false;
    path.push_back(c.key());
    const bool win = orNode(c, ply + 1, maxPly, path);
    path.pop_back();
    if (!win) return false;
  }
  return true;
}

bool bruteMate(const Position& root, int maxPly) {
  if (over(root) || generateLegal(root).empty()) return false;
  std::vector<uint64_t> path{root.key()};
  return orNode(root, 0, maxPly, path);
}

// ---- Checks of a proved mate ----

std::string text(const Move& m) { return moveToString(m); }

// The line against the model, step by step, with the literal predicates.
void checkPv(const Position& root, const std::vector<Move>& pv, int maxPly) {
  const Color d = ~root.sideToMove;
  ++checks;
  if (pv.empty() || static_cast<int>(pv.size()) > mateHorizon(maxPly)) {
    fail("PV length " + std::to_string(pv.size()), root);
    return;
  }
  Position p = root;
  for (size_t i = 0; i < pv.size(); ++i) {
    Move c;
    if (!findLegal(p, pv[i], c) || !(c == pv[i])) {
      fail("PV move " + text(pv[i]) + " illegal", root);
      return;
    }
    Position next = p;
    next.apply(pv[i]);
    if (i % 2 == 0) {
      if (literalWinMove(p, pv[i], next) || generateLegal(next).empty()) {
        if (i + 1 != pv.size()) fail("PV continues after the game ended", root);
        return;
      }
      if (!literalInCheck(next, d)) {
        fail("PV move " + text(pv[i]) + " is not check", root);
        return;
      }
    } else if (literalWinMove(p, pv[i], next) || literalInCheck(next, d)) {
      fail("PV reply " + text(pv[i]) + " is not an escape", root);
      return;
    }
    p = next;
  }
  if (!(p.sideToMove == d && literalMated(p))) fail("PV does not end in mate", root);
}

// The proof under the full rules: A (to move in `pos`) wins within maxPly
// plies against every reply. Returns false (and reports) otherwise.
bool forcedWin(const Position& root, const Position& pos, int maxPly) {
  MateSolver s(4);
  s.setMaxPly(maxPly);
  const MateAnswer ans = s.solve(pos, 2000000);
  ++checks;
  if (ans.pvRejected) fail("mate line failed self-validation", pos);
  if (ans.result != MateResult::kMate) {
    fail("full rules: no mate proved again within " + std::to_string(maxPly) + " plies in " + toSfen(pos), root);
    return false;
  }
  const Color a = pos.sideToMove;
  Position p = pos;
  p.apply(ans.pv[0]);
  if (literalWinMove(pos, ans.pv[0], p) || generateLegal(p).empty()) return true;
  for (const Move& r : generateLegal(p)) {
    Position q = p;
    q.apply(r);
    ++checks;
    if (literalWinMove(p, r, q)) {
      fail("full rules: " + text(ans.pv[0]) + " is refuted by " + text(r) + " (wins for the defender)", root);
      return false;
    }
    if (canWinAtOnce(q)) continue;
    if (generateLegal(q).empty()) {
      fail("full rules: after " + text(ans.pv[0]) + " " + text(r) + " the attacker has no move", root);
      return false;
    }
    if (maxPly <= 2 || q.sideToMove != a) {
      fail("full rules: " + text(ans.pv[0]) + " is refuted by " + text(r), root);
      return false;
    }
    if (!forcedWin(root, q, maxPly - 2)) return false;
  }
  return true;
}

struct Tally {
  int mates[6] = {0}, longer[6] = {0}, positions[6] = {0}, skipped = 0;
};

// Positions with very many moves (hook movers, emperors) cost up to 20 ms
// per node of the exhaustive search; they are left out to keep the test
// short (the predicates are still compared on them).
bool tooWide(const Position& p) {
  Position q = p;
  q.sideToMove = ~p.sideToMove;
  return generateLegal(p).size() > 250 || generateLegal(q).size() > 250;
}

void compare(const Position& p, int maxPly, MateSolver& reused, Tally& t) {
  if (tooWide(p)) {
    ++t.skipped;
    return;
  }
  const auto t0 = std::chrono::steady_clock::now();
  const bool want = bruteMate(p, maxPly);
  ++t.positions[maxPly];
  t.mates[maxPly] += want;
  MateSolver fresh(4);
  for (MateSolver* s : {&fresh, &reused}) {
    s->setMaxPly(maxPly);
    const MateAnswer ans = s->solve(p, 5000000);
    ++checks;
    if (ans.pvRejected) fail("mate line failed self-validation", p);
    if (ans.result == MateResult::kUnknown && ans.nodeLimitReached) {
      fail("node limit", p);
      continue;
    }
    if ((ans.result == MateResult::kMate) != want) {
      fail(std::string(s == &fresh ? "" : "(reused) ") + "ply " + std::to_string(maxPly) + ": solver " +
               (ans.result == MateResult::kMate ? "mate" : "no mate") + ", exhaustive " + (want ? "mate" : "no mate"),
           p);
      continue;
    }
    if (ans.result == MateResult::kMate) {
      checkPv(p, ans.pv, maxPly);
      if (s == &fresh) {
        // Ply 3: mates that are not a win at once; ply 5: lines of three
        // moves or more (a mate in 3).
        t.longer[maxPly] += maxPly <= 3 ? !canWinAtOnce(p) : ans.matePly >= 3;
        forcedWin(p, p, maxPly);
      }
    }
  }
  const double sec = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
  if (sec > 2) std::printf("note: slow comparison (%.1f s, ply %d): %s\n", sec, maxPly, toSfen(p).c_str());
}

// ---- Hand-made positions ----

Position fromSfen(const std::string& s) {
  Position p;
  std::string err;
  if (!parseSfen(s, p, &err)) fail("bad test SFEN: " + err, p);
  return p;
}

MateAnswer solveAt(const Position& p, int ply, size_t nodes = 2000000) {
  MateSolver s(4);
  s.setMaxPly(ply);
  const MateAnswer a = s.solve(p, nodes);
  ++checks;
  if (a.pvRejected) fail("mate line failed self-validation", p);
  return a;
}

void handMade() {
  for (const Options& o : allOptions()) {
    setOptions(o);
    // A move that leaves the defender without a legal move wins (9.3),
    // though it is not check: 10a10h takes Gote's last mobile piece.
    const Position st = fromSfen("9RO9/19/19/19/19/19/19/9pa9/19/19/19/19/19/17papa/17paki/KI16papa b - 1");
    checkPredicates(st);
    const MateAnswer a = solveAt(st, 3);
    CHECK(!canWinAtOnce(st) && a.result == MateResult::kMate && a.matePly == 1 &&
          moveToString(a.pv[0]).rfind("10a10h", 0) == 0);
    // Mates in 3 (ply limit 5), none within ply limit 3.
    const Position m3 = fromSfen(royalRule() ? "18DK/16ki2/18BI/14DK4/19/19/19/19/19/19/19/19/19/19/KI18/19 b - 1"
                                             : "19/16ki2/19/19/19/14fk4/19/10ro8/13DK5/10kr4gu3/19/14si4/19/19/12KI6/19 b - 1");
    checkPredicates(m3);
    CHECK(solveAt(m3, 3).result != MateResult::kMate);
    const MateAnswer b = solveAt(m3, 5);
    CHECK(b.result == MateResult::kMate && b.matePly == 3);
    if (b.result == MateResult::kMate) {
      checkPv(m3, b.pv, 5);
      forcedWin(m3, m3, 5);
    }
    if (!royalRule()) continue;
    // No mate at any length, proved only because the checking lines
    // return to positions on their own route (cycles are not mates): the
    // answer is nomate, not unknown.
    if (!captureRule()) {
      const Position cy = fromSfen("19/8ki10/19/19/19/19/19/19/19/19/19/19/14dk4/9bi9/10PA8/12KI6 w - 1");
      CHECK(solveAt(cy, 41, 200000).result == MateResult::kNoMate);
    }
    // A check whose only escape is the defender's win at once (the lance
    // takes Sente's king): not a mate. (Under capture promotion Sente's king
    // takes the lance, becomes an emperor and mates.)
    if (!captureRule()) {
      const Position rf = fromSfen("18ki/19/19/19/19/19/19/9RO9/19/19/19/19/19/19/9la9/9KI7RO1 b - 1");
      checkPredicates(rf);
      CHECK(solveAt(rf, 3).result != MateResult::kMate && solveAt(rf, 5).result != MateResult::kMate);
      Move m, c;
      CHECK(parseMove("10h1h", m) && findLegal(rf, m, c));
      Position after = rf;
      after.apply(c);
      checkPredicates(after);
      CHECK(fastInCheck(after, Gote) && !isMated(after));
    }
    // Not in check, though every move would leave Gote in check: not mated.
    const Position zz = fromSfen("18ki/RO18/19/19/19/19/19/19/19/19/19/19/19/19/19/9KI7RO1 w - 1");
    checkPredicates(zz);
    CHECK(!fastInCheck(zz, Gote) && !isMated(zz));
  }
}

// ---- Nets: positions where checks and mates are common ----

const Kind kDeciding[] = {FreeKing, Lion, LionDog, DragonKing, DragonHorse, HookMover, Capricorn};
const Kind kGuards[] = {Gold, Silver, Rook, Bishop, DragonKing, Lance, Pawn, GoBetween,
                        FreeKing, Kirin, Phoenix, Wrestler, Guardian, ViolentOx, Knight, SideMover};

// A square in a's view: x 0..18, y counted from a's far side (y = 0 is the
// enemy back rank, y < 6 the enemy camp).
int viewSq(Color a, int x, int y) { return a == Sente ? makeSq(x, y) : flipSquare(makeSq(x, y)); }

Position net(Rng& rng) {
  Position p;
  p.board.fill(0);
  const Color a = rng.below(2) ? Sente : Gote, d = ~a;
  auto put = [&](int s, Kind k, Color c) {
    if (s >= 0 && s < kSquares && !p.board[s] && validKind(k)) p.board[s] = makePiece(k, c);
  };
  auto near = [&](int s, int r) {
    const int x = std::clamp(sqX(s) + static_cast<int>(rng.below(2 * r + 1)) - r, 0, kFiles - 1);
    const int y = std::clamp(sqY(s) + static_cast<int>(rng.below(2 * r + 1)) - r, 0, kRanks - 1);
    return makeSq(x, y);
  };
  // Both sides have a royal piece (under escape it is an ordinary piece).
  const int dk = viewSq(a, static_cast<int>(rng.below(kFiles)), static_cast<int>(rng.below(3)));
  put(dk, rng.below(5) ? King : PromKing, d);
  if (rng.below(4) == 0) put(near(dk, 1), PromDrunkElephant, d);
  put(viewSq(a, static_cast<int>(rng.below(kFiles)), kRanks - 1 - static_cast<int>(rng.below(2))), King, a);
  if (royalRule()) {
    const int n = 2 + static_cast<int>(rng.below(3));
    for (int i = 0; i < n; ++i) put(near(dk, 4), kGuards[rng.below(std::size(kGuards))], a);
    const int m = static_cast<int>(rng.below(4));
    for (int i = 0; i < m; ++i) put(near(dk, 2), kGuards[rng.below(std::size(kGuards))], d);
  } else {
    // Deciding pieces of A near the border of A's enemy camp (rows 3..8 in
    // A's view), defenders of D around them.
    const int n = 1 + static_cast<int>(rng.below(2));
    for (int i = 0; i < n; ++i) {
      const int s = viewSq(a, static_cast<int>(rng.below(kFiles)), 3 + static_cast<int>(rng.below(6)));
      put(s, kDeciding[rng.below(std::size(kDeciding))], a);
      const int m = 2 + static_cast<int>(rng.below(5));
      for (int j = 0; j < m; ++j) put(near(s, 3), kGuards[rng.below(std::size(kGuards))], d);
      if (rng.below(2)) put(near(s, 2), kGuards[rng.below(std::size(kGuards))], a);
    }
  }
  p.sideToMove = a;
  return p;
}

}  // namespace

int main(int argc, char** argv) {
  uint64_t seed = 1;
  int games = 6, positions = 150, deep = 10;
  for (int i = 1; i + 1 < argc; i += 2) {
    const std::string a = argv[i];
    const long v = std::atol(argv[i + 1]);
    if (a == "--seed") seed = static_cast<uint64_t>(v);
    else if (a == "--games") games = static_cast<int>(v);
    else if (a == "--positions") positions = static_cast<int>(v);
    else if (a == "--deep") deep = static_cast<int>(v);
    else {
      std::fprintf(stderr, "unknown option %s\n", a.c_str());
      return 2;
    }
  }
  const auto t0 = std::chrono::steady_clock::now();
  handMade();
  for (const Options& o : allOptions()) {
    setOptions(o);
    Position start;
    parseSfen(kStartSfen, start);
    Rng rng(seed * 7919 + 5);

    // 1. Predicates.
    for (int i = 0; i < positions; ++i) {
      checkPredicates(scatter(rng));
      checkPredicates(sparse(rng));
      checkPredicates(net(rng));
    }

    // 2. and 3. The solver on the last plies of random games, on sparse
    // positions and on nets.
    std::vector<Position> nearEnd;
    PlaySettings ps;
    for (int g = 0; g < games; ++g) {
      const PlayedGame pg = playGame(start, seed * 1000 + static_cast<uint64_t>(g), ps);
      const auto& h = pg.game.history();
      for (size_t k = 1; k <= 8 && k < h.size(); ++k) {
        checkPredicates(h[h.size() - 1 - k]);
        nearEnd.push_back(h[h.size() - 1 - k]);
      }
    }
    for (int i = 0; i < games * 3; ++i) nearEnd.push_back(sparse(rng));
    std::vector<Position> nets;
    // Half of the nets at random; half chosen so that A cannot win at
    // once but the solver proves a mate (longer lines). The comparison
    // with the exhaustive search covers both.
    MateSolver pick(4);
    auto longMate = [&](const Position& p, int ply) {
      if (canWinAtOnce(p)) return false;
      pick.setMaxPly(ply);
      return pick.solve(p, 20000, false).result == MateResult::kMate;
    };
    for (int i = 0, tried = 0; i < positions / 3 && tried < positions * 200; ++tried) {
      const Position p = net(rng);
      if (i % 2 == 0 || longMate(p, 3)) {
        nets.push_back(p);
        ++i;
      }
    }
    MateSolver reused(16);
    Tally t;
    for (const Position& p : nearEnd) compare(p, 3, reused, t);
    for (const Position& p : nets) compare(p, 3, reused, t);
    for (int i = 0, tried = 0; i < deep && tried < deep * 400; ++tried) {
      const Position p = net(rng);
      if (i % 2 == 0 ? canWinAtOnce(p) : !longMate(p, 5)) continue;
      compare(p, 5, reused, t);
      ++i;
    }
    std::printf("[%s] ply 3: %d/%d mates (%d not a win at once); ply 5: %d/%d (%d mates in 3); %d wide positions skipped\n",
                optionsName(o).c_str(), t.mates[3], t.positions[3], t.longer[3], t.mates[5], t.positions[5],
                t.longer[5], t.skipped);
  }
  std::printf("coverage: %ld positions, %ld in check, %ld two-royal checks, %ld mated, %ld wins by leaving no "
              "move, %ld refutations by a defender's win\n",
              coverage.positions, coverage.checks, coverage.twoRoyalChecks, coverage.mated, coverage.stalemateWins,
              coverage.refutations);
  ++checks;
  if (!coverage.checks || !coverage.twoRoyalChecks || !coverage.mated || !coverage.refutations) {
    std::printf("FAIL coverage: a case never occurred\n");
    ++failures;
  }
  const double sec = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
  std::printf("mate_test: %.1f s\n", sec);
  return finish("mate_test");
}
