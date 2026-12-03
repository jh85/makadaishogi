#include "movegen.h"

#include <algorithm>
#include <cstdlib>

namespace maka {

namespace {

bool mayCaptureBy(Piece q, Piece e) {
  // 4 exception 3, 7.2 rule 1: a spirit piece never captures a spirit piece.
  return e && colorOf(e) != colorOf(q) && !(info(q).spirit && info(e).spirit);
}
bool mayDisplaceBy(Piece q, Piece e) {
  // 4 exception 1, 7.4: never onto an enemy unpromoted go-between.
  return mayCaptureBy(q, e) && !info(e).goBetween;
}

// Raw moves of the piece on s (possibly with duplicates), without the
// emperor's safety test.
class PieceGen {
 public:
  PieceGen(const Position& pos, int s, std::vector<Move>& out)
      : pos_(pos), s_(s), q_(pos.board[s]), us_(colorOf(pos.board[s])), out_(out) {}

  void generate() {
    const Movement& mv = info(q_).move;
    for (Dir d : mv.steps) {
      const int t = target(d, 1);
      if (t != kNoSquare && canLand(t)) add(t);
    }
    for (Dir d : mv.slides) slideFrom(s_, physical(d, us_), [&](int t) { add(t); });
    for (Dir d : mv.odori) odori(d, mv.odoriN);
    if (mv.lion) lion();
    if (mv.lionDog) lionDog();
    if (mv.hook) hook(mv.hook == 2);
    if (mv.emperor) emperor();
  }

 private:
  bool empty(int t) const { return !pos_.board[t]; }
  bool capturable(int t) const { return mayCaptureBy(q_, pos_.board[t]); }
  bool canLand(int t) const { return empty(t) || mayDisplaceBy(q_, pos_.board[t]); }
  // The square k steps away in relative direction d, or kNoSquare.
  int target(Dir d, int k) const {
    const Dir p = physical(d, us_);
    return offsetSq(s_, p.dx * k, p.dy * k);
  }
  void add(int to, std::initializer_list<int> caps = {}) {
    Move m;
    m.from = static_cast<int16_t>(s_);
    m.to = static_cast<int16_t>(to);
    for (int c : caps) m.caps[m.ncap++] = static_cast<int16_t>(c);
    out_.push_back(m);
  }
  void addCaps(int to, const int* caps, int n) {
    Move m;
    m.from = static_cast<int16_t>(s_);
    m.to = static_cast<int16_t>(to);
    for (int i = 0; i < n; ++i) m.caps[m.ncap++] = static_cast<int16_t>(caps[i]);
    out_.push_back(m);
  }

  // The final squares of a slide from `from` in physical direction p (4):
  // empty squares, then the first occupied square if it may be displaced.
  template <class F>
  void slideFrom(int from, Dir p, F&& f) const {
    for (int k = 1;; ++k) {
      const int t = offsetSq(from, p.dx * k, p.dy * k);
      if (t == kNoSquare) return;
      if (empty(t)) {
        f(t);
        continue;
      }
      if (mayDisplaceBy(q_, pos_.board[t])) f(t);
      return;
    }
  }

  // odoriN (4): all N squares on the board; the landing square empty or
  // displaceable; each enemy piece on s1..s(N-1) captured or jumped.
  void odori(Dir d, int n) {
    int sq[3] = {kNoSquare, kNoSquare, kNoSquare};
    for (int k = 1; k <= n; ++k) {
      sq[k - 1] = target(d, k);
      if (sq[k - 1] == kNoSquare) return;
    }
    const int land = sq[n - 1];
    if (!canLand(land)) return;
    int mid[2], nm = 0;
    for (int k = 0; k < n - 1; ++k)
      if (capturable(sq[k])) mid[nm++] = sq[k];
    for (int mask = 0; mask < (1 << nm); ++mask) {
      int caps[2], nc = 0;
      for (int i = 0; i < nm; ++i)
        if (mask & (1 << i)) caps[nc++] = mid[i];
      addCaps(land, caps, nc);
    }
  }

  // 10.3: of the two orders of a lion igui of two pieces that are both
  // adjacent to the lion and to each other, only the one with the
  // SFEN-first square first is a move, unless the two orders convert the
  // lion differently (one piece of each spirit group).
  bool pairEmitted(int a, int b) const {
    const int ga = info(pos_.board[a]).group, gb = info(pos_.board[b]).group;
    if (ga >= 0 && gb >= 0 && ga != gb) return true;
    return sfenKey(a) < sfenKey(b);
  }

  // 6.1 and 6.3 (lion).
  void lion() {
    const Around& ar = around();
    for (int i = 0; i < ar.c2[s_]; ++i) {
      const int t = ar.n2[s_][i];
      if (empty(t)) add(t);                       // lion move
      else if (capturable(t)) add(s_, {t});       // igui of one piece
    }
    for (int i = 0; i < ar.c1[s_]; ++i) {
      const int a = ar.n1[s_][i];
      if (!capturable(a)) continue;
      for (int j = 0; j < ar.c1[a]; ++j) {
        const int b = ar.n1[a][j];
        if (b == s_ || !capturable(b)) continue;
        if (dist(s_, b) != 1 || pairEmitted(a, b)) add(s_, {a, b});
      }
    }
  }

  // 6.2 and 6.3 (lion dog).
  void lionDog() {
    static const Dir all8[8] = {{0, -1}, {0, 1}, {1, 0}, {-1, 0}, {1, -1}, {-1, -1}, {1, 1}, {-1, 1}};
    for (Dir d : all8) {
      int caps[3], nc = 0;
      for (int k = 1; k <= 3; ++k) {
        const int t = target(d, k);
        if (t == kNoSquare) break;
        if (empty(t)) add(t);                  // lion-dog move
        else if (capturable(t)) caps[nc++] = t;
      }
      for (int mask = 1; mask < (1 << nc); ++mask) {  // igui: a non-empty set
        int c[3], n = 0;
        for (int i = 0; i < nc; ++i)
          if (mask & (1 << i)) c[n++] = caps[i];
        addCaps(s_, c, n);
      }
    }
  }

  // 7.1: the first leg, then optionally a perpendicular second leg from an
  // empty corner square.
  void hook(bool diagonal) {
    static const Dir orth[4] = {{0, -1}, {0, 1}, {1, 0}, {-1, 0}};
    static const Dir diag[4] = {{1, -1}, {-1, -1}, {1, 1}, {-1, 1}};
    const Dir* ds = diagonal ? diag : orth;
    for (int i = 0; i < 4; ++i) {
      const Dir d = ds[i];
      slideFrom(s_, d, [&](int c) {
        add(c);
        if (!empty(c)) return;
        for (int j = 0; j < 4; ++j) {
          const Dir d2 = ds[j];
          if (d.dx * d2.dx + d.dy * d2.dy != 0) continue;
          slideFrom(c, d2, [&](int t) { add(t); });
        }
      });
    }
  }

  // 7.3 before the safety test: any other square, empty or displaceable.
  void emperor() {
    for (int t = 0; t < kSquares; ++t)
      if (t != s_ && canLand(t)) add(t);
  }

  const Position& pos_;
  const int s_;
  const Piece q_;
  const Color us_;
  std::vector<Move>& out_;
};

// Can a piece of kind k standing on s reach t with one movement on some
// board (blocking ignored)? A superset of its moves and captures, indexed
// by the relative offset in its own (Sente's) view.
class Reach {
 public:
  Reach() {
    for (int k = 0; k < KindCount; ++k) {
      const Movement& mv = info(static_cast<Kind>(k)).move;
      auto set = [&](int dx, int dy) {
        if ((dx || dy) && dx >= -18 && dx <= 18 && dy >= -15 && dy <= 15) table_[k][dy + 15][dx + 18] = true;
      };
      for (Dir d : mv.steps) set(d.dx, d.dy);
      for (Dir d : mv.slides)
        for (int i = 1; i <= 18; ++i) set(d.dx * i, d.dy * i);
      for (Dir d : mv.odori)
        for (int i = 1; i <= mv.odoriN; ++i) set(d.dx * i, d.dy * i);
      for (int dy = -18; dy <= 18; ++dy)
        for (int dx = -18; dx <= 18; ++dx) {
          const int r = std::max(std::abs(dx), std::abs(dy));
          if (mv.lion && r <= 2) set(dx, dy);
          if (mv.lionDog && r <= 3 && (dx == 0 || dy == 0 || std::abs(dx) == std::abs(dy))) set(dx, dy);
          if (mv.hook || mv.emperor) set(dx, dy);
        }
    }
  }
  bool operator()(Piece p, int from, int to) const {
    int dx = sqX(to) - sqX(from), dy = sqY(to) - sqY(from);
    if (colorOf(p) == Gote) {
      dx = -dx;
      dy = -dy;
    }
    return table_[kindOf(p)][dy + 15][dx + 18];
  }

 private:
  bool table_[KindCount][31][37] = {};
};

const Reach& reach() {
  static const Reach r;
  return r;
}

void finishPiece(const Position& pos, std::vector<Move>& out, size_t start) {
  std::sort(out.begin() + static_cast<long>(start), out.end());
  out.erase(std::unique(out.begin() + static_cast<long>(start), out.end(),
                        [](const Move& a, const Move& b) { return a.sameIdentity(b); }),
            out.end());
  const Piece q = pos.board[out.empty() || start >= out.size() ? 0 : out[start].from];
  for (size_t i = start; i < out.size(); ++i) out[i].promote = pieceAfter(pos, out[i]) != q;
}

}  // namespace

void generatePieceMoves(const Position& pos, int s, std::vector<Move>& out) {
  const Piece q = pos.board[s];
  if (!q) return;
  const size_t start = out.size();
  PieceGen(pos, s, out).generate();
  finishPiece(pos, out, start);
  if (info(q).move.emperor) {
    // 7.3: after the move (steps 1-3) the opponent cannot capture the piece
    // on the destination with a piece other than an emperor.
    const Color us = colorOf(q);
    size_t keep = start;
    for (size_t i = start; i < out.size(); ++i) {
      Position after = pos;
      after.apply(out[i]);
      if (!canCapture(after, ~us, out[i].to, false)) out[keep++] = out[i];
    }
    out.resize(keep);
  }
}

std::vector<Move> generateLegal(const Position& pos) {
  std::vector<Move> out;
  out.reserve(160);
  for (int s = 0; s < kSquares; ++s) {
    const Piece p = pos.board[s];
    if (p && colorOf(p) == pos.sideToMove) generatePieceMoves(pos, s, out);
  }
  std::sort(out.begin(), out.end());
  return out;
}

bool hasLegalMove(const Position& pos) {
  std::vector<Move> out;
  int emperors[kSquares], ne = 0;
  for (int s = 0; s < kSquares; ++s) {
    const Piece p = pos.board[s];
    if (!p || colorOf(p) != pos.sideToMove) continue;
    if (info(p).move.emperor) {
      emperors[ne++] = s;
      continue;
    }
    generatePieceMoves(pos, s, out);
    if (!out.empty()) return true;
  }
  for (int i = 0; i < ne; ++i) {
    generatePieceMoves(pos, emperors[i], out);
    if (!out.empty()) return true;
  }
  return false;
}

bool findLegal(const Position& pos, const Move& m, Move& canonical) {
  if (m.from < 0 || m.from >= kSquares || m.to < 0 || m.to >= kSquares) return false;
  const Piece q = pos.board[m.from];
  if (!q || colorOf(q) != pos.sideToMove) return false;
  std::vector<Move> moves;
  generatePieceMoves(pos, m.from, moves);
  for (const Move& c : moves)
    if (c.sameIdentity(m)) {
      canonical = c;
      return true;
    }
  return false;
}

bool pieceCaptures(const Position& pos, int s, int d) {
  const Piece q = pos.board[s], e = pos.board[d];
  if (!q || !mayCaptureBy(q, e)) return false;
  const bool displace = !info(e).goBetween;
  const Color c = colorOf(q);
  const Movement& mv = info(q).move;
  int rdx = sqX(d) - sqX(s), rdy = sqY(d) - sqY(s);
  if (c == Gote) {
    rdx = -rdx;
    rdy = -rdy;
  }
  const int adx = std::abs(rdx), ady = std::abs(rdy);
  const int r = std::max(adx, ady);
  // Relative direction and distance if d is on a line from s.
  const bool aligned = rdx == 0 || rdy == 0 || adx == ady;
  const Dir unit{static_cast<int8_t>((rdx > 0) - (rdx < 0)), static_cast<int8_t>((rdy > 0) - (rdy < 0))};
  auto pathEmpty = [&](int from, Dir rel, int k) {  // squares 1..k-1 from `from`
    const Dir p = physical(rel, c);
    for (int i = 1; i < k; ++i)
      if (pos.board[offsetSq(from, p.dx * i, p.dy * i)]) return false;
    return true;
  };
  if (displace)
    for (Dir st : mv.steps)
      if (st.dx == rdx && st.dy == rdy) return true;
  if (displace && aligned)
    for (Dir sl : mv.slides)
      if (sl.dx == unit.dx && sl.dy == unit.dy && pathEmpty(s, unit, r)) return true;
  if (aligned && r <= mv.odoriN)
    for (Dir od : mv.odori) {
      if (od.dx != unit.dx || od.dy != unit.dy) continue;
      const Dir p = physical(od, c);
      const int land = offsetSq(s, p.dx * mv.odoriN, p.dy * mv.odoriN);
      if (land == kNoSquare) continue;
      if (r == mv.odoriN) {
        if (displace) return true;
      } else {
        const Piece l = pos.board[land];
        if (!l || mayDisplaceBy(q, l)) return true;
      }
    }
  if (mv.lion && r <= 2) return true;                  // lion igui
  if (mv.lionDog && aligned && r <= 3) return true;    // lion-dog igui
  if (mv.hook && displace) {
    static const Dir orth[4] = {{0, -1}, {0, 1}, {1, 0}, {-1, 0}};
    static const Dir diag[4] = {{1, -1}, {-1, -1}, {1, 1}, {-1, 1}};
    const Dir* ds = mv.hook == 2 ? diag : orth;
    for (int i = 0; i < 4; ++i) {
      const Dir d1 = ds[i];
      for (int k = 1;; ++k) {
        const int cs = offsetSq(s, d1.dx * k, d1.dy * k);
        if (cs == kNoSquare) break;
        if (cs == d) return true;
        if (pos.board[cs]) break;
        for (int j = 0; j < 4; ++j) {
          const Dir d2 = ds[j];
          if (d1.dx * d2.dx + d1.dy * d2.dy != 0) continue;
          for (int k2 = 1;; ++k2) {
            const int t = offsetSq(cs, d2.dx * k2, d2.dy * k2);
            if (t == kNoSquare) break;
            if (t == d) return true;
            if (pos.board[t]) break;
          }
        }
      }
    }
  }
  return false;
}

bool canCapture(const Position& pos, Color x, int d, bool emperors) {
  const Piece e = pos.board[d];
  if (!e || colorOf(e) == x) return false;
  const Reach& rc = reach();
  int emp[kSquares], ne = 0;
  for (int s = 0; s < kSquares; ++s) {
    const Piece p = pos.board[s];
    if (!p || colorOf(p) != x) continue;
    if (info(p).move.emperor) {
      emp[ne++] = s;
      continue;
    }
    if (rc(p, s, d) && pieceCaptures(pos, s, d)) return true;
  }
  if (!emperors) return false;
  for (int i = 0; i < ne; ++i) {
    // The emperor's move to d (7.3) is allowed if it may displace the piece
    // and, after the move, x's opponent cannot capture it on d with a piece
    // other than an emperor.
    if (!mayDisplaceBy(pos.board[emp[i]], e)) continue;
    Move m;
    m.from = static_cast<int16_t>(emp[i]);
    m.to = static_cast<int16_t>(d);
    Position after = pos;
    after.apply(m);
    if (!canCapture(after, ~x, d, false)) return true;
  }
  return false;
}

bool escapes(const Position& before, const Move& m, const Position& after) {
  const Piece q = before.board[m.from];
  const Color c = colorOf(q);
  return deciding(q) && inCamp(m.from, c) && !inCamp(m.to, c) && deciding(after.board[m.to]) &&
         !canCapture(after, ~c, m.to, true);
}

Outcome moveResult(const Position& before, const Move& m, const Position& after) {
  const Color c = colorOf(before.board[m.from]);
  const Outcome win = c == Sente ? Outcome::SenteWins : Outcome::GoteWins;
  if (royalRule()) {
    const int mine = after.royals(c), theirs = after.royals(~c);
    if (mine == 0 && theirs == 0) return Outcome::Draw;
    if (theirs == 0) return win;
    if (mine == 0) return c == Sente ? Outcome::GoteWins : Outcome::SenteWins;
    return Outcome::Ongoing;
  }
  return escapes(before, m, after) ? win : Outcome::Ongoing;
}

Outcome noRoyalResult(const Position& pos) {
  if (!royalRule()) return Outcome::Ongoing;
  const int s = pos.royals(Sente), g = pos.royals(Gote);
  if (s == 0 && g == 0) return Outcome::Draw;
  if (s == 0) return Outcome::GoteWins;
  if (g == 0) return Outcome::SenteWins;
  return Outcome::Ongoing;
}

std::vector<Move> legalIn(const Position& pos) {
  if (noRoyalResult(pos) != Outcome::Ongoing) return {};
  return generateLegal(pos);
}

uint64_t perft(const Position& pos, int depth) {
  if (depth == 0) return 1;
  const std::vector<Move> moves = legalIn(pos);
  if (depth == 1) return moves.size();
  uint64_t n = 0;
  for (const Move& m : moves) {
    Position next = pos;
    next.apply(m);
    if (moveResult(pos, m, next) != Outcome::Ongoing) continue;
    n += perft(next, depth - 1);
  }
  return n;
}

}  // namespace maka
