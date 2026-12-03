// Maka dai shogi mate solver: BNS (branch number search). The search engine
// (branch number arithmetic, transposition table, cycle handling, PV
// extraction and its fallback) is ported from tenjikushogi's src/mate.cpp
// (itself from daishogi and chushogi); the check and mate model is defined
// by game results, as in docs/FORMAT.md.
//
// Model. The side to move at the root is the attacker A, the other side the
// defender D. A move "wins at once" if it ends the game as a win for the
// mover under 9.1 (escape) or 9.2 (capture of the last royal piece).
// Player c is "in check" if the opponent, were it their turn, would have a
// move that wins at once.
//  * A node where A is to move (OR node) is proved if A has a move that
//    wins at once, or a move after which D has no legal move (D loses,
//    9.3). Otherwise A's candidate moves are the checking moves: those
//    after which D is in check. Without one the node is not a mate.
//  * A node where D is to move (AND node) is proved if D has no legal move
//    (9.3) or is mated: in check, and every legal move leaves D in check.
//    A move of D that wins at once for D refutes the mate (A, if it were
//    left without a legal move, would also lose; such a move of D does not
//    leave D in check, so it is an escape and the A node after it has no
//    candidate). The escapes are the moves after which D is not in check.
//
// A proved root therefore means: A checks on every move and wins within
// the ply limit, whatever D does: a forced win under section 9, repetition
// aside. The predicates are exact (tests/mate_test compares them with the
// definitions played out move by move).
//
// Not modelled: repetition (9.3) and the game history before the root. A
// line that returns to a position on the current route is not a mate (a
// proof is acyclic); such results are not stored in the transposition
// table. A disproof that met the ply limit is reported as kUnknown, one
// that met only cycles as kNoMate.
//
// Line length. The root is ply 0; nodes are searched up to ply maxPly - 1.
// A proved mate wins within mateHorizon(maxPly) plies (moves), the winning
// move included: --ply 3 finds a win at once and the shogi "mate in 1"
// (a move after which D is mated), --ply 5 also the mate in 3.

#pragma once

#include <cstdint>
#include <vector>

#include "game.h"
#include "position.h"

namespace maka {

enum class MateResult { kMate, kNoMate, kUnknown };

inline int mateHorizon(int maxPly) { return maxPly % 2 ? maxPly : maxPly + 1; }

// Does the move (legal in `before`, giving `after`) win at once for the mover?
bool winsAtOnce(const Position& before, const Move& m, const Position& after);
// Can the side to move play a legal move that wins at once?
bool canWinAtOnce(const Position& pos);
// Is player c in check in `pos` (whoever is to move)?
bool fastInCheck(const Position& pos, Color c);
// Is the side to move mated: in check, and every legal move leaves it in
// check (none wins at once)? A side without a legal move is mated if in
// check (and loses by 9.3 either way).
bool isMated(const Position& pos);

struct MateAnswer {
  MateResult result = MateResult::kUnknown;
  std::vector<Move> pv;  // winning line when kMate (and the PV was requested)
  uint64_t nodes = 0;
  int matePly = 0;       // pv length
  int proofDepth = 0;    // deepest ply the search reached
  // kUnknown only: true if the node limit stopped the search; false if the
  // search finished and found no mate within the ply limit (or the game
  // was already over at the root).
  bool nodeLimitReached = false;
  // The search proved a mate but no line could be extracted that passes
  // pvValidates; the answer is then kUnknown. Never expected (a solver
  // bug); the tests fail on it.
  bool pvRejected = false;
};

class MateSolver {
 public:
  explicit MateSolver(size_t ttMb = 16);

  void setMaxPly(int p) { maxPly_ = p; }
  int maxPly() const { return maxPly_; }

  // kMate: proved (see the model above). kNoMate: no checking sequence
  // wins at any length (A may still win by other means). kUnknown: the
  // node or ply limit was reached first, or the game is already over at
  // the root (no legal move, or under the royal rule a side without a
  // royal piece).
  MateAnswer solve(const Position& root, size_t nodeLimit, bool wantPv = true);

  // Does `pv` replay legally from `root`, following the model, and end
  // with a win for A or D mated (or without a legal move), within the ply
  // limit?
  bool pvValidates(const Position& root, const std::vector<Move>& pv) const;

 private:
  int maxPly_ = 41;
  size_t ttMask_ = 0;
  uint32_t gen_ = 0;

  struct TTEntry {
    uint64_t tag = 0;
    uint32_t abn = 1, obn = 1;
    uint32_t gen = 0;
  };
  std::vector<TTEntry> tt_;

  size_t nodes_ = 0, nodeLimit_ = 0;
  int maxPlySeen_ = 0;
  std::vector<uint64_t> path_;  // keys along the current route
  bool extractPv_ = true;

  template <bool kOrRoot>
  MateAnswer solveRooted(const Position& root, size_t nodeLimit);

  TTEntry* probe(uint64_t hash, int ply);
  TTEntry* store(uint64_t hash, int ply);

  template <bool kOrNode>
  void searchImpl(const Position& pos, uint64_t hash, int ply, uint32_t abnTh, uint32_t obnTh,
                  uint32_t& outAbn, uint32_t& outObn, uint8_t& outTaint);

  void extractPv(const Position& root, MateAnswer& out);
  // Fallback when the TT walk cannot reproduce a line: re-solve each child.
  void extractPvByResolve(const Position& root, MateAnswer& out, size_t budget);
};

// The move chooser of `maka play` (stage 3), for game.h's playGame:
//  1. with s.mateNodes > 0, the mate search (ply limit s.matePly, node
//     budget s.mateNodes) runs first and the first move of a proved mate
//     is played; a move that wins at once is always found (one node);
//  2. with s.avoidMate = 1 or 3, the moves after which the opponent can win
//     at once or has a mate in 1 or in 3 (ply limits 3 and 5, node budget
//     s.avoidNodes for each move) are left out; with s.avoidMate = -1 only
//     those after which the opponent can win at once; if no move is left,
//     all legal moves are candidates;
//  3. a candidate is drawn uniformly at random.
// The chooser owns a solver (and its table); one per game or per thread.
MoveChooser mateChooser(const PlaySettings& s);

}  // namespace maka
