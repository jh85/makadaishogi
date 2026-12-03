// Self-consistency checks of the move generator under all four combinations
// of the rule options:
//
//  * perft from the initial position, with the slow generator compared at
//    the root and at every node of depth 1;
//  * random games from the initial position, random dense positions packed
//    with lion-types, spirit pieces, go-betweens, emperors, odori and hook
//    pieces, and random sparse positions. At every position:
//      - the engine's moves equal the slow generator's (tests/slow_movegen);
//      - SFEN and every move round-trip through text;
//      - rotating the board by 180 degrees with colours swapped maps the
//        move list onto itself (the order of a two-piece lion igui is
//        canonical, so it is compared as a set), and applying a move
//        commutes with the rotation;
//      - "can capture" (9.4) equals the literal definition (every move of
//        that side played out) on every occupied square, with and without
//        emperors, and the slow generator's definition on a sample;
//      - hasLegalMove agrees with the move list;
//      - the moved piece stands on the final square, every captured square
//        is empty, and the piece changed kind exactly when `+` is written.
//
// Usage: selfcheck [--seed N] [--games N] [--scatter N] [--max-plies N]

#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <cstring>

#include "check.h"
#include "positions.h"
#include "slow_movegen.h"

using namespace maka;
using namespace maka::test;

namespace {

long positionsChecked = 0, movesChecked = 0;

// The canonical identity of a move: a two-piece lion igui of two pieces
// both adjacent to the lion (and of the same spirit group or none) is a set.
std::string canon(const Position& pos, const Move& m) {
  Move c = m;
  c.promote = false;
  if (c.isIgui() && c.ncap == 2 && dist(c.from, c.caps[0]) == 1 && dist(c.from, c.caps[1]) == 1 &&
      info(pos.board[c.from]).move.lion) {
    const int ga = info(pos.board[c.caps[0]]).group, gb = info(pos.board[c.caps[1]]).group;
    if (!(ga >= 0 && gb >= 0 && ga != gb) && sfenKey(c.caps[1]) < sfenKey(c.caps[0])) std::swap(c.caps[0], c.caps[1]);
  }
  return moveToString(c) + (m.promote ? "+" : "");
}

// The squares on which side x can capture, by the literal definition: every
// move of x (as if it were x's turn) played out.
std::vector<bool> literalCaptures(const Position& pos, Color x, bool emperors) {
  std::vector<bool> out(kSquares, false);
  Position q = pos;
  q.sideToMove = x;
  for (const Move& m : generateLegal(q)) {
    if (!emperors && info(q.board[m.from]).move.emperor) continue;
    int caps[4];
    const int n = capturedSquares(q, m, caps);
    for (int i = 0; i < n; ++i) out[caps[i]] = true;
  }
  return out;
}

void report(const Position& pos, const std::string& what) {
  std::printf("FAIL %s in %s (%s)\n", what.c_str(), toSfen(pos).c_str(), optionsSummary().c_str());
  ++failures;
}

void checkPosition(const Position& pos, Rng& rng, bool slow) {
  ++positionsChecked;
  const std::vector<Move> moves = generateLegal(pos);
  movesChecked += static_cast<long>(moves.size());
  if (slow) {
    const std::vector<Move> ref = slowGenerateLegal(pos);
    ++checks;
    if (moves != ref) {
      const auto a = moveSet(moves), b = moveSet(ref);
      report(pos, "engine/slow differ: engine only [" + missing(a, b) + "] slow only [" + missing(b, a) + "]");
    }
  }
  ++checks;
  if (hasLegalMove(pos) != !moves.empty()) report(pos, "hasLegalMove");
  // SFEN round trip.
  {
    Position back;
    ++checks;
    if (!parseSfen(toSfen(pos), back) || !back.sameState(pos)) report(pos, "SFEN round trip");
  }
  // Moves: text round trip, sortedness, uniqueness.
  for (size_t i = 0; i < moves.size(); ++i) {
    const Move& m = moves[i];
    Move parsed, c;
    ++checks;
    if (!parseMove(moveToString(m), parsed) || !findLegal(pos, parsed, c) || c != m)
      report(pos, "move round trip " + moveToString(m));
    if (i > 0) {
      ++checks;
      if (!(moves[i - 1] < m) || moves[i - 1].sameIdentity(m)) report(pos, "move list order " + moveToString(m));
    }
  }
  // Rotation.
  const Position rot = pos.flipped();
  {
    std::set<std::string> a, b;
    for (const Move& m : moves) a.insert(canon(rot, flipMove(m)));
    for (const Move& m : generateLegal(rot)) b.insert(canon(rot, m));
    ++checks;
    if (a != b) report(pos, "rotation: [" + missing(a, b) + "] vs [" + missing(b, a) + "]");
  }
  // Every move: apply, rotation commutes, the moved piece, `+`.
  for (const Move& m : moves) {
    Position next = pos;
    next.apply(m);
    Position r1 = rot;
    r1.apply(flipMove(m));
    ++checks;
    if (!r1.sameState(next.flipped())) report(pos, "apply/rotation " + moveToString(m));
    const Piece q = pos.board[m.from], after = next.board[m.to];
    ++checks;
    if (!after || colorOf(after) != colorOf(q) || (after != q) != m.promote || next.sideToMove != ~colorOf(q))
      report(pos, "moved piece " + moveToString(m));
    for (int i = 0; i < m.ncap; ++i) {
      ++checks;
      if (next.board[m.caps[i]]) report(pos, "captured square not empty " + moveToString(m));
    }
    if (!m.isIgui()) {
      ++checks;
      if (next.board[m.from]) report(pos, "start square not empty " + moveToString(m));
    }
  }
  // "Can capture" (9.4).
  std::vector<bool> lit[2][2];
  for (Color x : {Sente, Gote})
    for (int e = 0; e < 2; ++e) lit[x][e] = literalCaptures(pos, x, e);
  for (int d = 0; d < kSquares; ++d) {
    if (!pos.board[d]) continue;
    const Color x = ~colorOf(pos.board[d]);
    for (bool emp : {true, false}) {
      ++checks;
      if (canCapture(pos, x, d, emp) != lit[x][emp][d])
        report(pos, std::string("canCapture ") + squareName(d) + (emp ? "" : " (no emperors)"));
    }
    if (slow && rng.below(8) == 0) {
      ++checks;
      if (canCapture(pos, x, d) != slowCanCapture(pos, x, d)) report(pos, "slowCanCapture " + squareName(d));
    }
  }
}

}  // namespace

int main(int argc, char** argv) {
  uint64_t seed = 1;
  int games = 4, scatterN = 400;
  long maxPlies = 300;
  for (int i = 1; i < argc; ++i) {
    auto next = [&]() { return i + 1 < argc ? argv[++i] : "0"; };
    if (!std::strcmp(argv[i], "--seed")) seed = std::strtoull(next(), nullptr, 10);
    else if (!std::strcmp(argv[i], "--games")) games = std::atoi(next());
    else if (!std::strcmp(argv[i], "--scatter")) scatterN = std::atoi(next());
    else if (!std::strcmp(argv[i], "--max-plies")) maxPlies = std::atol(next());
    else {
      std::printf("unknown option %s\n", argv[i]);
      return 2;
    }
  }
  const auto t0 = std::chrono::steady_clock::now();
  for (const Options& opt : allOptions()) {
    setOptions(opt);
    Rng rng(seed);
    // Perft with the slow generator at the root and at depth 1.
    Position start;
    parseSfen(kStartSfen, start);
    checkPosition(start, rng, true);
    for (const Move& m : generateLegal(start)) {
      Position next = start;
      next.apply(m);
      ++checks;
      if (generateLegal(next) != slowGenerateLegal(next)) report(next, "perft depth 1: engine/slow differ");
    }
    // Random games from the initial position.
    for (int g = 0; g < games; ++g) {
      Position pos = start;
      for (long ply = 0; ply < maxPlies; ++ply) {
        checkPosition(pos, rng, ply % 3 == 0);
        const std::vector<Move> moves = legalIn(pos);
        if (moves.empty()) break;
        const Move m = moves[rng.below(moves.size())];
        Position next = pos;
        next.apply(m);
        if (moveResult(pos, m, next) != Outcome::Ongoing) {
          checkPosition(next, rng, true);
          break;
        }
        pos = next;
      }
    }
    // Random dense and sparse positions.
    for (int i = 0; i < scatterN; ++i) {
      checkPosition(scatter(rng), rng, true);
      if (i % 4 == 0) checkPosition(sparse(rng), rng, true);
    }
    std::printf("%s: done\n", optionsName(opt).c_str());
  }
  const double sec = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
  std::printf("selfcheck: %ld positions, %ld moves, %.1f s\n", positionsChecked, movesChecked, sec);
  return finish("selfcheck");
}
