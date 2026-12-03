// See slow_movegen.h. Every candidate written move is decided on its own,
// from the definitions of RULES.md; nothing is shared with src/movegen.cpp.

#include "slow_movegen.h"

#include <algorithm>
#include <cstdlib>
#include <string>

namespace maka {

namespace {

bool isSpirit(Piece p) { return p && (info(p).base == DarkSpirit || info(p).base == Deva); }
// 7.2: the dark-spirit group (DS, +DS) and the deva group (DV, +DV).
int groupOf(Piece p) { return !isSpirit(p) ? -1 : info(p).base == DarkSpirit ? 0 : 1; }
bool unpromotedGoBetween(Piece p) { return p && kindOf(p) == GoBetween; }

// Section 4 and its exceptions; 7.2 rule 1; 7.4.
bool mayCapture(Piece q, Piece e) { return e && colorOf(e) != colorOf(q) && !(isSpirit(q) && isSpirit(e)); }
bool mayDisplace(Piece q, Piece e) { return mayCapture(q, e) && !unpromotedGoBetween(e); }

bool codeIn(Piece p, std::initializer_list<const char*> codes) {
  for (const char* c : codes)
    if (info(p).code == c) return true;
  return false;
}

struct Ctx {
  const Position& pos;
  int s;
  Piece q;
  Color us;
  Ctx(const Position& p, int sq) : pos(p), s(sq), q(p.board[sq]), us(colorOf(p.board[sq])) {}

  bool empty(int t) const { return !pos.board[t]; }
  bool landOK(int t) const { return empty(t) || mayDisplace(q, pos.board[t]); }
  bool capturable(int t) const { return mayCapture(q, pos.board[t]); }
  // The square at relative offset (rx, ry) from `from` (rx > 0: the mover's
  // left; ry < 0: forward), or -1.
  int rel(int from, int rx, int ry) const {
    const int dx = us == Sente ? rx : -rx, dy = us == Sente ? ry : -ry;
    const int x = sqX(from) + dx, y = sqY(from) + dy;
    if (x < 0 || x >= kFiles || y < 0 || y >= kRanks) return -1;
    return y * kFiles + x;
  }
  // Is t = from + k * (dx, dy) for some k >= 1 (relative), with every square
  // strictly between empty? k is returned.
  bool lineTo(int from, Dir d, int t, int& k) const {
    for (k = 1;; ++k) {
      const int u = rel(from, d.dx * k, d.dy * k);
      if (u < 0) return false;
      if (u == t) return true;
      if (!empty(u)) return false;
    }
  }
};

// ---- Moves without a capture on an intermediate square ----

bool stepOK(const Ctx& c, int to) {
  for (Dir d : info(c.q).move.steps)
    if (c.rel(c.s, d.dx, d.dy) == to && c.landOK(to)) return true;
  return false;
}

bool slideOK(const Ctx& c, int to) {
  int k;
  for (Dir d : info(c.q).move.slides)
    if (c.lineTo(c.s, d, to, k) && c.landOK(to)) return true;
  return false;
}

// odoriN (4): exactly N squares, all on the board; the landing square empty
// or displaceable; `caps` are enemy pieces on s1..s(N-1), in order of travel.
bool odoriOK(const Ctx& c, const int* caps, int ncaps, int to) {
  const Movement& mv = info(c.q).move;
  const int n = mv.odoriN;
  for (Dir d : mv.odori) {
    int line[3] = {-1, -1, -1};
    bool onBoard = true;
    for (int k = 1; k <= n; ++k) {
      line[k - 1] = c.rel(c.s, d.dx * k, d.dy * k);
      onBoard &= line[k - 1] >= 0;
    }
    if (!onBoard || line[n - 1] != to || !c.landOK(to)) continue;
    int j = 0;
    bool ok = true;
    for (int i = 0; i < ncaps; ++i) {
      while (j + 1 < n && line[j] != caps[i]) ++j;
      if (j + 1 >= n || !c.capturable(caps[i])) {
        ok = false;
        break;
      }
      ++j;
    }
    if (ok) return true;
  }
  return false;
}
bool odoriOK(const Ctx& c, const std::vector<int>& caps, int to) {
  return odoriOK(c, caps.data(), static_cast<int>(caps.size()), to);
}

bool lionMoveOK(const Ctx& c, int to) {  // 6.1
  return info(c.q).move.lion && dist(c.s, to) >= 1 && dist(c.s, to) <= 2 && c.empty(to);
}

bool dogMoveOK(const Ctx& c, int to) {  // 6.2
  if (!info(c.q).move.lionDog || !c.empty(to)) return false;
  const int dx = sqX(to) - sqX(c.s), dy = sqY(to) - sqY(c.s);
  const int r = std::max(std::abs(dx), std::abs(dy));
  return r >= 1 && r <= 3 && (dx == 0 || dy == 0 || std::abs(dx) == std::abs(dy));
}

// 7.1: one leg, or two perpendicular legs with an empty corner square.
bool hookOK(const Ctx& c, int to) {
  const int h = info(c.q).move.hook;
  if (!h) return false;
  std::vector<Dir> ds = h == 1 ? std::vector<Dir>{{0, -1}, {0, 1}, {1, 0}, {-1, 0}}
                               : std::vector<Dir>{{1, -1}, {-1, -1}, {1, 1}, {-1, 1}};
  for (Dir d1 : ds) {
    int k;
    if (c.lineTo(c.s, d1, to, k) && c.landOK(to)) return true;
    for (int k1 = 1;; ++k1) {
      const int corner = c.rel(c.s, d1.dx * k1, d1.dy * k1);
      if (corner < 0 || !c.empty(corner)) break;
      for (Dir d2 : ds) {
        if (d1.dx * d2.dx + d1.dy * d2.dy != 0) continue;
        if (c.lineTo(corner, d2, to, k) && c.landOK(to)) return true;
      }
    }
  }
  return false;
}

bool lionIguiOK(const Ctx& c, const std::vector<int>& caps) {  // 6.3, 10.3
  if (!info(c.q).move.lion) return false;
  if (caps.size() == 1) return dist(c.s, caps[0]) <= 2 && c.capturable(caps[0]);
  if (caps.size() != 2) return false;
  const int a = caps[0], b = caps[1];
  if (dist(c.s, a) != 1 || dist(a, b) != 1 || b == c.s) return false;
  if (!c.capturable(a) || !c.capturable(b)) return false;
  if (dist(c.s, b) != 1) return true;
  const int ga = groupOf(c.pos.board[a]), gb = groupOf(c.pos.board[b]);
  if (ga >= 0 && gb >= 0 && ga != gb) return true;  // both orders are moves
  return sfenKey(a) < sfenKey(b);                    // rank a..p, then file 19..1
}

bool dogIguiOK(const Ctx& c, const std::vector<int>& caps) {  // 6.3
  if (!info(c.q).move.lionDog || caps.empty() || caps.size() > 3) return false;
  int ux = 0, uy = 0, last = 0;
  for (size_t i = 0; i < caps.size(); ++i) {
    const int dx = sqX(caps[i]) - sqX(c.s), dy = sqY(caps[i]) - sqY(c.s);
    const int r = std::max(std::abs(dx), std::abs(dy));
    if (r < 1 || r > 3 || !(dx == 0 || dy == 0 || std::abs(dx) == std::abs(dy))) return false;
    const int sx = (dx > 0) - (dx < 0), sy = (dy > 0) - (dy < 0);
    if (i == 0) {
      ux = sx;
      uy = sy;
    } else if (sx != ux || sy != uy || r <= last) {
      return false;
    }
    last = r;
    if (!c.capturable(caps[i])) return false;
  }
  return true;
}

bool slowCanCaptureImpl(const Position& pos, Color x, int d, bool emperors);

// 7.3: any other square, empty or displaceable, if the opponent cannot
// then capture the piece there with a piece other than an emperor.
bool emperorOK(const Ctx& c, int to) {
  if (!info(c.q).move.emperor || to == c.s || !c.landOK(to)) return false;
  Move m;
  m.from = static_cast<int16_t>(c.s);
  m.to = static_cast<int16_t>(to);
  Position after = c.pos;
  after.apply(m);
  return !slowCanCaptureImpl(after, ~c.us, to, false);
}

bool plainOK(const Ctx& c, int to) {
  return to != c.s && (stepOK(c, to) || slideOK(c, to) || odoriOK(c, {}, to) || lionMoveOK(c, to) ||
                       dogMoveOK(c, to) || hookOK(c, to) || emperorOK(c, to));
}

// Steps 2 and 3 of section 5, literally: does the moving piece change kind?
bool changesKind(const Ctx& c, const Move& m) {
  std::vector<Piece> captured;
  for (int i = 0; i < m.ncap; ++i) captured.push_back(c.pos.board[m.caps[i]]);
  if (m.to != m.from && c.pos.board[m.to]) captured.push_back(c.pos.board[m.to]);
  const bool exempt = royalRule() && codeIn(c.q, {"KI", "+KI", "DE", "+DE"});
  if (!exempt)
    for (Piece e : captured)
      if (isSpirit(e)) return true;  // 7.2: the piece becomes +DS or +DV
  if (info(c.q).promoted) return false;
  if (captureRule()) {  // 8.2
    if (codeIn(c.q, {"FK", "DK", "DH", "LI", "LD"})) return false;
    return m.to != m.from && !captured.empty();
  }
  // 8.1
  const bool enter = codeIn(c.q, {"PA", "GB", "EA", "ST", "TI", "IR", "CO", "SI", "GO", "DV", "KI", "DS",
                                  "DE", "BT", "FL", "CL", "RD", "CC", "OM", "CS", "EW", "BB", "AB", "OR",
                                  "LA", "RC", "KN", "KR", "PH"});
  const bool exit = codeIn(c.q, {"RO", "BI", "VM", "SM", "SF", "LC", "RH", "GU", "WR", "BD", "SD", "VO",
                                 "FD", "DN"});
  const bool campFrom = c.us == Sente ? sqY(m.from) <= 5 : sqY(m.from) >= 10;
  const bool campTo = c.us == Sente ? sqY(m.to) <= 5 : sqY(m.to) >= 10;
  if (enter) return campTo;
  if (exit) return campFrom && !campTo;
  return false;
}

std::vector<int> within(int s, int r) {
  std::vector<int> out;
  for (int t = 0; t < kSquares; ++t)
    if (t != s && dist(s, t) <= r) out.push_back(t);
  return out;
}

Move makeMove(int from, const std::vector<int>& caps, int to) {
  Move m;
  m.from = static_cast<int16_t>(from);
  m.to = static_cast<int16_t>(to);
  for (int c : caps) m.caps[m.ncap++] = static_cast<int16_t>(c);
  return m;
}

// Enumerates a superset of the piece's written moves and keeps the legal
// ones. With d >= 0, only the written moves that capture on d.
void pieceForms(const Ctx& c, int d, std::vector<Move>& out) {
  const Movement& mv = info(c.q).move;
  auto involves = [&](const std::vector<int>& caps, int to) {
    if (d < 0) return true;
    if (std::count(caps.begin(), caps.end(), d)) return true;
    return to == d && to != c.s;
  };
  // <from><to>
  for (int to = 0; to < kSquares; ++to)
    if (involves({}, to) && (d < 0 || !c.empty(to)) && plainOK(c, to)) out.push_back(makeMove(c.s, {}, to));
  // Every other written move captures only within distance 3 (odori: s1,
  // s2; igui: distance 2, or 3 in a line), and only enemy pieces it may
  // capture (pruning that does not change what is decided below).
  if (d >= 0 && dist(c.s, d) > 3) return;
  // odori with captures on intermediate squares: <from><c1>[<c2>]<to>
  if (!mv.odori.empty()) {
    const std::vector<int> near = within(c.s, 2), land = within(c.s, 3);
    // (Every square of an odori move is farther from the start than the
    // ones before it, so only such lists can be moves.)
    for (int c1 : near) {
      if (!c.capturable(c1)) continue;
      for (int to : land) {
        if (dist(c.s, to) <= dist(c.s, c1)) continue;
        int caps[2] = {c1, 0};
        if (involves({c1}, to) && odoriOK(c, caps, 1, to)) out.push_back(makeMove(c.s, {c1}, to));
        for (int c2 : near) {
          if (dist(c.s, c2) <= dist(c.s, c1) || dist(c.s, to) <= dist(c.s, c2)) continue;
          caps[1] = c2;
          if (involves({c1, c2}, to) && odoriOK(c, caps, 2, to)) out.push_back(makeMove(c.s, {c1, c2}, to));
        }
      }
    }
  }
  // igui: <from><c1>[<c2>[<c3>]]<from>
  if (mv.lion) {
    const std::vector<int> near = within(c.s, 2);
    for (int c1 : near) {
      if (!c.capturable(c1)) continue;
      if (involves({c1}, c.s) && lionIguiOK(c, {c1})) out.push_back(makeMove(c.s, {c1}, c.s));
      for (int c2 : near)
        if (c2 != c1 && involves({c1, c2}, c.s) && lionIguiOK(c, {c1, c2}))
          out.push_back(makeMove(c.s, {c1, c2}, c.s));
    }
  }
  if (mv.lionDog) {
    const std::vector<int> near = within(c.s, 3);
    for (int c1 : near) {
      if (!c.capturable(c1)) continue;
      if (involves({c1}, c.s) && dogIguiOK(c, {c1})) out.push_back(makeMove(c.s, {c1}, c.s));
      for (int c2 : near) {
        if (dist(c.s, c2) <= dist(c.s, c1) || !c.capturable(c2)) continue;
        if (involves({c1, c2}, c.s) && dogIguiOK(c, {c1, c2})) out.push_back(makeMove(c.s, {c1, c2}, c.s));
        for (int c3 : near)
          if (dist(c.s, c3) > dist(c.s, c2) && involves({c1, c2, c3}, c.s) && dogIguiOK(c, {c1, c2, c3}))
            out.push_back(makeMove(c.s, {c1, c2, c3}, c.s));
      }
    }
  }
}

bool slowCanCaptureImpl(const Position& pos, Color x, int d, bool emperors) {
  const Piece e = pos.board[d];
  if (!e || colorOf(e) == x) return false;
  for (int s = 0; s < kSquares; ++s) {
    const Piece p = pos.board[s];
    if (!p || colorOf(p) != x) continue;
    if (!emperors && info(p).move.emperor) continue;
    std::vector<Move> forms;
    pieceForms(Ctx(pos, s), d, forms);
    if (!forms.empty()) return true;
  }
  return false;
}

}  // namespace

bool slowCanCapture(const Position& pos, Color x, int d, bool emperors) {
  return slowCanCaptureImpl(pos, x, d, emperors);
}

std::vector<Move> slowGenerateLegal(const Position& pos) {
  std::vector<Move> out;
  for (int s = 0; s < kSquares; ++s) {
    const Piece p = pos.board[s];
    if (!p || colorOf(p) != pos.sideToMove) continue;
    const Ctx c(pos, s);
    std::vector<Move> forms;
    pieceForms(c, -1, forms);
    for (Move& m : forms) m.promote = changesKind(c, m);
    out.insert(out.end(), forms.begin(), forms.end());
  }
  std::sort(out.begin(), out.end());
  out.erase(std::unique(out.begin(), out.end()), out.end());
  return out;
}

}  // namespace maka
