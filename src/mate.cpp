// BNS mate solver; see mate.h for the model. The branch number arithmetic,
// the threshold loop, the cycle and ply-limit taint and the PV fallback
// follow tenjikushogi's src/mate.cpp.

#include "mate.h"

#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <memory>

#include "movegen.h"
#include "notation.h"

namespace maka {

// =====================================================================
// Predicates (docs/FORMAT.md)
// =====================================================================

namespace {

Outcome winOf(Color c) { return c == Sente ? Outcome::SenteWins : Outcome::GoteWins; }

}  // namespace

bool winsAtOnce(const Position& before, const Move& m, const Position& after) {
  return moveResult(before, m, after) == winOf(colorOf(before.board[m.from]));
}

// Royal rule: a move wins at once exactly when it captures all of D's royal
// pieces (A's royals cannot disappear on A's move; a side without one has
// already lost, 9.2). One royal: "can capture" (9.4) decides. Several: one
// move captures at most three pieces, all within distance 2 of each other
// (odori, lion and lion dog moves), and none of them by an emperor; the
// moves of the pieces that can capture the first royal are tried.
//
// Escape rule: only a deciding piece of A in its enemy camp can win (9.1);
// its moves out of the camp are played and tested.
bool canWinAtOnce(const Position& pos) {
  const Color a = pos.sideToMove, d = ~a;
  std::vector<Move> moves;
  if (royalRule()) {
    int royals[4];
    int nr = 0, ar = 0;
    for (int s = 0; s < kSquares; ++s) {
      const Piece p = pos.board[s];
      if (!p || !info(p).royal) continue;
      if (colorOf(p) == d) {
        if (nr == 4) return false;
        royals[nr++] = s;
      } else {
        ++ar;
      }
    }
    if (nr == 0 || ar == 0) return false;  // the game is over (9.2)
    if (nr == 1) return canCapture(pos, a, royals[0]);
    if (nr > 3) return false;
    for (int i = 0; i < nr; ++i)
      for (int j = i + 1; j < nr; ++j)
        if (dist(royals[i], royals[j]) > 2) return false;
    for (int s = 0; s < kSquares; ++s) {
      const Piece p = pos.board[s];
      if (!p || colorOf(p) != a || info(p).move.emperor || !pieceCaptures(pos, s, royals[0])) continue;
      moves.clear();
      generatePieceMoves(pos, s, moves);
      for (const Move& m : moves) {
        int caps[4];
        const int n = capturedSquares(pos, m, caps);
        if (n < nr) continue;
        int hit = 0;
        for (int i = 0; i < nr; ++i)
          hit += std::count(caps, caps + n, royals[i]) > 0;
        if (hit == nr) return true;
      }
    }
    return false;
  }
  for (int s = 0; s < kSquares; ++s) {
    const Piece p = pos.board[s];
    if (!p || colorOf(p) != a || !deciding(p) || !inCamp(s, a)) continue;
    moves.clear();
    generatePieceMoves(pos, s, moves);
    for (const Move& m : moves) {
      if (inCamp(m.to, a)) continue;
      Position c = pos;
      c.apply(m);
      if (escapes(pos, m, c)) return true;
    }
  }
  return false;
}

bool fastInCheck(const Position& pos, Color c) {
  if (pos.sideToMove != c) return canWinAtOnce(pos);
  Position q = pos;
  q.sideToMove = ~c;
  return canWinAtOnce(q);
}

bool isMated(const Position& pos) {
  const Color us = pos.sideToMove;
  if (!fastInCheck(pos, us)) return false;
  for (const Move& m : generateLegal(pos)) {
    Position c = pos;
    c.apply(m);
    if (winsAtOnce(pos, m, c) || !fastInCheck(c, us)) return false;
  }
  return true;
}

// =====================================================================
// Branch-number arithmetic (tenjikushogi src/mate.cpp)
// =====================================================================

namespace bns {

constexpr uint32_t kInf = 1u << 30;

inline uint32_t SatAdd(uint32_t a, uint32_t b) {
  const uint64_t s = static_cast<uint64_t>(a) + b;
  return s >= kInf ? kInf : static_cast<uint32_t>(s);
}

struct ChildView {
  uint32_t abn = 1, obn = 1;
};

struct Summary {
  uint32_t abn = 1, obn = 1;
  int best = -1;
  uint32_t second = kInf;
  uint32_t k = 0;
  bool proved = false, disproved = false;
  bool terminal() const { return proved || disproved; }
};

template <bool kOrNode>
inline Summary Summarize(const ChildView* c, int n) {
  Summary s;
  uint32_t best_rel = kInf, best_opp = kInf, second = kInf, k = 0;
  int best = -1;
  for (int i = 0; i < n; i++) {
    const uint32_t rel = kOrNode ? c[i].abn : c[i].obn;
    const uint32_t opp = kOrNode ? c[i].obn : c[i].abn;
    if (rel == 0) {
      s.best = i;
      s.proved = kOrNode;
      s.disproved = !kOrNode;
      if (kOrNode) {
        s.abn = 0;
        s.obn = kInf;
      } else {
        s.abn = kInf;
        s.obn = 0;
      }
      return s;
    }
    if (rel >= kInf) continue;
    k++;
    if (rel < best_rel) {
      second = best_rel;
      best_rel = rel;
      best_opp = opp;
      best = i;
    } else if (rel < second) {
      second = rel;
    }
  }
  if (k == 0) {
    s.proved = !kOrNode;
    s.disproved = kOrNode;
    if (kOrNode) {
      s.abn = kInf;
      s.obn = 0;
    } else {
      s.abn = 0;
      s.obn = kInf;
    }
    return s;
  }
  const uint32_t node_rel = best_rel;
  const uint32_t node_opp = SatAdd(best_opp, k - 1);
  s.abn = kOrNode ? node_rel : node_opp;
  s.obn = kOrNode ? node_opp : node_rel;
  s.best = best;
  s.second = second;
  s.k = k;
  return s;
}

template <bool kOrNode>
inline void ChildThresholds(const Summary& s, const ChildView& best, uint32_t abn_th, uint32_t obn_th,
                            uint32_t* child_abn_th, uint32_t* child_obn_th) {
  const uint32_t rel_th = kOrNode ? abn_th : obn_th;
  const uint32_t opp_th = kOrNode ? obn_th : abn_th;
  const uint32_t node_opp = kOrNode ? s.obn : s.abn;
  const uint32_t best_opp = kOrNode ? best.obn : best.abn;
  const uint32_t rel_out = rel_th < SatAdd(s.second, 1) ? rel_th : SatAdd(s.second, 1);
  const uint32_t opp_out = opp_th >= kInf ? kInf : opp_th - (node_opp - best_opp);
  *child_abn_th = kOrNode ? rel_out : opp_out;
  *child_obn_th = kOrNode ? opp_out : rel_out;
}

constexpr ChildView NoMateView() { return ChildView{kInf, 0}; }

}  // namespace bns

// =====================================================================
// MateSolver
// =====================================================================

namespace {

struct Child {
  Move move;
  uint64_t hash = 0;
  bns::ChildView view;
  bool pinned = false;  // view fixed locally; never re-probe the TT
  uint8_t taint = 0;    // route-dependent no-mate: kPlyTaint, kCycleTaint
};

constexpr uint64_t kGolden = 0x9E3779B97F4A7C15ull;
constexpr uint8_t kPlyTaint = 1, kCycleTaint = 2;

// Children of an OR node (A to move): checking moves. Returns true if A
// wins at once or can leave D without a legal move. At the last ply
// (`last`) no child could be searched, so checking moves are not looked for.
bool orChildren(const Position& pos, std::vector<Child>& out, bool last) {
  if (canWinAtOnce(pos)) return true;
  const Color d = ~pos.sideToMove;
  for (const Move& m : generateLegal(pos)) {
    Position c = pos;
    c.apply(m);
    if (!hasLegalMove(c)) return true;
    if (!last && fastInCheck(c, d)) out.push_back(Child{m, c.key(), {}, false, 0});
  }
  return false;
}

// Children of an AND node (D to move): escapes. Returns true if D is mated
// or has no legal move. At the last ply (`last`) one escape decides, so the
// scan stops at the first.
bool andChildren(const Position& pos, std::vector<Child>& out, bool last) {
  const Color d = pos.sideToMove;
  for (const Move& m : generateLegal(pos)) {
    Position c = pos;
    c.apply(m);
    if (winsAtOnce(pos, m, c)) {  // D wins at once: refuted
      out.push_back(Child{m, c.key(), bns::NoMateView(), true, 0});
      if (last) break;
      continue;
    }
    if (!fastInCheck(c, d)) {
      out.push_back(Child{m, c.key(), {}, false, 0});
      if (last) break;
    }
  }
  return out.empty();
}

// Is the move legal in `pos`, in its canonical form?
bool legalHere(const Position& pos, const Move& m) {
  Move c;
  return findLegal(pos, m, c) && c == m;
}

}  // namespace

MateSolver::MateSolver(size_t ttMb) {
  const size_t want = (ttMb << 20) / sizeof(TTEntry);
  size_t n = size_t{1} << 14;
  while (n * 2 <= want) n *= 2;
  ttMask_ = n - 1;
  tt_.resize(n);
}

MateSolver::TTEntry* MateSolver::probe(uint64_t hash, int ply) {
  const uint64_t mixed = hash + static_cast<uint64_t>(ply) * kGolden;
  TTEntry& e = tt_[mixed & ttMask_];
  return e.tag == mixed && e.gen == gen_ ? &e : nullptr;
}

MateSolver::TTEntry* MateSolver::store(uint64_t hash, int ply) {
  const uint64_t mixed = hash + static_cast<uint64_t>(ply) * kGolden;
  TTEntry& e = tt_[mixed & ttMask_];
  e.tag = mixed;
  e.gen = gen_;
  return &e;
}

template <bool kOrNode>
void MateSolver::searchImpl(const Position& pos, uint64_t hash, int ply, uint32_t abnTh, uint32_t obnTh,
                            uint32_t& outAbn, uint32_t& outObn, uint8_t& outTaint) {
  ++nodes_;
  if (ply > maxPlySeen_) maxPlySeen_ = ply;

  if (TTEntry* e = probe(hash, ply)) {
    if (e->abn == 0 || e->obn == 0) {
      outAbn = e->abn;
      outObn = e->obn;
      outTaint = 0;
      return;
    }
  }
  auto finish = [&](uint32_t a, uint32_t o, uint8_t taint) {
    if (!taint) {
      TTEntry* e = store(hash, ply);
      e->abn = a;
      e->obn = o;
    }
    outAbn = a;
    outObn = o;
    outTaint = taint;
  };

  std::vector<Child> children;
  const bool last = ply + 1 >= maxPly_;
  if constexpr (kOrNode) {
    if (orChildren(pos, children, last)) return finish(0, bns::kInf, 0);
    // At the last ply checking moves were not looked for: not a mate here,
    // but only because of the ply limit.
    if (last) return finish(bns::kInf, 0, kPlyTaint);
    if (children.empty()) return finish(bns::kInf, 0, 0);  // no check: no mate
  } else {
    if (andChildren(pos, children, last)) return finish(0, bns::kInf, 0);  // mated
  }

  std::vector<bns::ChildView> views(children.size());
  const int n = static_cast<int>(children.size());
  int refreshOnly = -1;
  for (;;) {
    const int lo = refreshOnly < 0 ? 0 : refreshOnly;
    const int hi = refreshOnly < 0 ? n : refreshOnly + 1;
    for (int i = lo; i < hi; ++i) {
      if (children[i].pinned) {
        views[i] = children[i].view;
        continue;
      }
      if (TTEntry* e = probe(children[i].hash, ply + 1))
        views[i] = {e->abn, e->obn};
      else
        views[i] = {1, 1};
    }
    const bns::Summary s = bns::Summarize<kOrNode>(views.data(), n);

    if (s.terminal()) {
      uint8_t taint = 0;
      if (s.disproved) {
        if (s.best >= 0)
          taint = children[s.best].taint;
        else
          for (const Child& ch : children) taint |= ch.taint;
      }
      return finish(s.abn, s.obn, taint);
    }

    {
      TTEntry* e = store(hash, ply);
      e->abn = s.abn;
      e->obn = s.obn;
    }

    if (abnTh <= s.abn || obnTh <= s.obn || nodes_ >= nodeLimit_) {
      outAbn = s.abn;
      outObn = s.obn;
      outTaint = 0;
      return;
    }

    uint32_t cthA, cthB;
    bns::ChildThresholds<kOrNode>(s, views[s.best], abnTh, obnTh, &cthA, &cthB);
    Child& ch = children[s.best];

    // Route-dependent child terminals: ply limit, then a cycle on the route.
    const bool atLimit = ply + 1 >= maxPly_;
    if (atLimit || std::find(path_.begin(), path_.end(), ch.hash) != path_.end()) {
      ch.view = bns::NoMateView();
      ch.pinned = true;
      ch.taint = atLimit ? kPlyTaint : kCycleTaint;
      refreshOnly = s.best;
      continue;
    }

    Position cpos = pos;
    cpos.apply(ch.move);
    path_.push_back(ch.hash);
    uint32_t ra, rb;
    uint8_t rt;
    searchImpl<!kOrNode>(cpos, ch.hash, ply + 1, cthA, cthB, ra, rb, rt);
    path_.pop_back();
    ch.view = {ra, rb};
    ch.taint = rt;
    ch.pinned = true;  // keep returned values; tainted ones are not in the TT
    refreshOnly = s.best;
  }
}

bool MateSolver::pvValidates(const Position& root, const std::vector<Move>& pv) const {
  const Color a = root.sideToMove, d = ~a;
  if (pv.empty() || static_cast<int>(pv.size()) > mateHorizon(maxPly_)) return false;
  Position pos = root;
  for (size_t i = 0; i < pv.size(); ++i) {
    if (!legalHere(pos, pv[i])) return false;
    Position next = pos;
    next.apply(pv[i]);
    const bool last = i + 1 == pv.size();
    if (i % 2 == 0) {  // A's move: wins at once, leaves D without a move, or checks
      if (winsAtOnce(pos, pv[i], next) || !hasLegalMove(next)) return last;
      if (!fastInCheck(next, d)) return false;
    } else {  // D's move: an escape (does not win, D not in check)
      if (winsAtOnce(pos, pv[i], next) || fastInCheck(next, d) || last) return false;
    }
    pos = next;
  }
  return pos.sideToMove == d && isMated(pos);
}

void MateSolver::extractPv(const Position& root, MateAnswer& out) {
  const Color a = root.sideToMove, d = ~a;
  Position pos = root;
  std::vector<Move> pv;
  for (int ply = 0; ply < mateHorizon(maxPly_); ++ply) {
    Move chosen;
    bool found = false, done = false;
    const std::vector<Move> legal = generateLegal(pos);
    if (pos.sideToMove == a) {
      for (const Move& m : legal) {
        Position c = pos;
        c.apply(m);
        if (winsAtOnce(pos, m, c) || !hasLegalMove(c)) {
          chosen = m;
          found = done = true;
          break;
        }
      }
      if (!found)
        for (const Move& m : legal) {
          Position c = pos;
          c.apply(m);
          TTEntry* e = probe(c.key(), ply + 1);
          if (e && e->abn == 0 && fastInCheck(c, d)) {
            chosen = m;
            found = true;
            break;
          }
        }
    } else {
      if (isMated(pos)) break;
      for (const Move& m : legal) {
        Position c = pos;
        c.apply(m);
        if (winsAtOnce(pos, m, c) || fastInCheck(c, d)) continue;
        TTEntry* e = probe(c.key(), ply + 1);
        if (e && e->abn == 0) {
          chosen = m;
          found = true;
          break;
        }
      }
    }
    if (!found) break;
    pv.push_back(chosen);
    pos.apply(chosen);
    if (done) break;
  }
  out.pv = std::move(pv);
  out.matePly = static_cast<int>(out.pv.size());
}

void MateSolver::extractPvByResolve(const Position& root, MateAnswer& out, size_t budget) {
  // Greedy re-solve walk: each candidate child is re-solved with a ply limit
  // equal to the remaining line budget, taking the child whose proof is
  // shallowest; the budget then shrinks to that depth, so the walk ends.
  const Color a = root.sideToMove, d = ~a;
  const int savedMaxPly = maxPly_;
  extractPv_ = false;
  Position pos = root;
  std::vector<Move> pv;
  std::vector<uint64_t> seen{pos.key()};
  int lineBudget = savedMaxPly;
  for (int ply = 0; ply < mateHorizon(savedMaxPly); ++ply) {
    maxPly_ = lineBudget - 1 > 0 ? lineBudget - 1 : 1;
    Move best;
    int bestDepth = 0;
    bool found = false, done = false;
    const std::vector<Move> legal = generateLegal(pos);
    if (pos.sideToMove == d) {
      if (isMated(pos)) break;
      for (const Move& m : legal) {
        Position c = pos;
        c.apply(m);
        if (winsAtOnce(pos, m, c) || fastInCheck(c, d)) continue;
        if (std::count(seen.begin(), seen.end(), c.key())) continue;
        MateAnswer sub = solveRooted<true>(c, budget);
        if (sub.result != MateResult::kMate) continue;
        if (!found || sub.proofDepth < bestDepth) {
          best = m;
          bestDepth = sub.proofDepth;
          found = true;
        }
      }
    } else {
      for (const Move& m : legal) {
        Position c = pos;
        c.apply(m);
        if (winsAtOnce(pos, m, c) || !hasLegalMove(c)) {
          best = m;
          found = done = true;
          break;
        }
        if (!fastInCheck(c, d) || std::count(seen.begin(), seen.end(), c.key())) continue;
        MateAnswer sub = solveRooted<false>(c, budget);
        if (sub.result != MateResult::kMate) continue;
        if (!found || sub.proofDepth < bestDepth) {
          best = m;
          bestDepth = sub.proofDepth;
          found = true;
        }
      }
    }
    if (!found) {
      pv.clear();
      break;
    }
    pv.push_back(best);
    pos.apply(best);
    seen.push_back(pos.key());
    lineBudget = bestDepth + 1 < lineBudget ? bestDepth + 1 : lineBudget - 1;
    if (done) break;
  }
  maxPly_ = savedMaxPly;
  extractPv_ = true;
  out.pv = std::move(pv);
  out.matePly = static_cast<int>(out.pv.size());
}

MateAnswer MateSolver::solve(const Position& root, size_t nodeLimit, bool wantPv) {
  // The game is already over at the root: no search.
  if (noRoyalResult(root) != Outcome::Ongoing || !hasLegalMove(root)) return MateAnswer{};
  const bool saved = extractPv_;
  extractPv_ = wantPv;
  MateAnswer out = solveRooted<true>(root, nodeLimit);
  extractPv_ = saved;
  return out;
}

template <bool kOrRoot>
MateAnswer MateSolver::solveRooted(const Position& root, size_t nodeLimit) {
  if (++gen_ == 0) {  // generation counter wrapped: clear once
    std::fill(tt_.begin(), tt_.end(), TTEntry{});
    gen_ = 1;
  }
  path_.clear();
  nodes_ = 0;
  nodeLimit_ = nodeLimit;
  maxPlySeen_ = 0;

  MateAnswer out;
  const uint64_t h = root.key();
  path_.push_back(h);
  uint32_t ra, rb;
  uint8_t rt;
  searchImpl<kOrRoot>(root, h, 0, bns::kInf, bns::kInf, ra, rb, rt);

  out.nodes = nodes_;
  out.proofDepth = maxPlySeen_;
  if (ra == 0) {
    out.result = MateResult::kMate;
    if (kOrRoot && extractPv_) {
      extractPv(root, out);
      if (!pvValidates(root, out.pv)) extractPvByResolve(root, out, nodeLimit);
      if (!pvValidates(root, out.pv)) {
        std::fprintf(stderr, "error: mate pv failed self-validation: %s\n", toSfen(root).c_str());
        out.result = MateResult::kUnknown;
        out.pvRejected = true;
        out.pv.clear();
        out.matePly = 0;
      }
    }
  } else if (rb == 0 && !(rt & kPlyTaint)) {
    // A disproof that rests on cycles relative to the root's own route is
    // final; one that met the ply limit is not.
    out.result = MateResult::kNoMate;
  } else if (rb != 0) {
    out.nodeLimitReached = true;
  }
  return out;
}

// =====================================================================
// Random player with mate search and avoidance (stage 3)
// =====================================================================

MoveChooser mateChooser(const PlaySettings& s) {
  auto solver = std::make_shared<MateSolver>(16);
  return [s, solver](const Game& g, Rng& rng, PlayedGame& pg) -> Move {
    const std::vector<Move>& legal = g.legalMoves();
    const Position& pos = g.current();
    if (s.mateNodes > 0) {
      solver->setMaxPly(s.matePly);
      const MateAnswer ans = solver->solve(pos, s.mateNodes);
      if (ans.result == MateResult::kMate && !ans.pv.empty()) {
        ++pg.mateMoves;
        return ans.pv[0];
      }
    }
    if (s.avoidMate != 0) {
      std::vector<Move> keep;
      solver->setMaxPly(s.avoidMate + 2);
      for (const Move& m : legal) {
        Position c = pos;
        c.apply(m);
        if (winsAtOnce(pos, m, c)) {  // the game is over: never a loss
          keep.push_back(m);
          continue;
        }
        if (canWinAtOnce(c)) continue;
        if (s.avoidMate > 0 && solver->solve(c, s.avoidNodes, false).result == MateResult::kMate) continue;
        keep.push_back(m);
      }
      if (!keep.empty() && keep.size() < legal.size()) {
        ++pg.avoidedMoves;
        return keep[rng.below(keep.size())];
      }
    }
    return legal[rng.below(legal.size())];
  };
}

}  // namespace maka
