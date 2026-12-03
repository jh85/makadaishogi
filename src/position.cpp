#include "position.h"

namespace maka {

namespace {

uint64_t mix64(uint64_t z) {
  z += 0x9e3779b97f4a7c15ULL;
  z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
  z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
  return z ^ (z >> 31);
}

struct Zobrist {
  uint64_t piece[kSquares][kPieceIds];
  uint64_t side;
  Zobrist() {
    uint64_t s = 0x6d616b6164616931ULL;
    for (auto& sq : piece)
      for (auto& v : sq) v = mix64(s++);
    side = mix64(s++);
  }
};

const Zobrist& zobrist() {
  static const Zobrist z;
  return z;
}

Around buildAround() {
  Around a{};
  for (int s = 0; s < kSquares; ++s) {
    int n1 = 0, n2 = 0;
    for (int dy = -2; dy <= 2; ++dy)
      for (int dx = -2; dx <= 2; ++dx) {
        if (!dx && !dy) continue;
        const int t = offsetSq(s, dx, dy);
        if (t == kNoSquare) continue;
        a.n2[s][n2++] = static_cast<int16_t>(t);
        if (dx >= -1 && dx <= 1 && dy >= -1 && dy <= 1) a.n1[s][n1++] = static_cast<int16_t>(t);
      }
    a.c1[s] = static_cast<uint8_t>(n1);
    a.c2[s] = static_cast<uint8_t>(n2);
  }
  return a;
}

}  // namespace

const Around& around() {
  static const Around a = buildAround();
  return a;
}

int Position::royals(Color c) const {
  int n = 0;
  for (Piece p : board)
    if (p && colorOf(p) == c && info(p).royal) ++n;
  return n;
}

int Position::deciders(Color c) const {
  int n = 0;
  for (Piece p : board)
    if (p && colorOf(p) == c && deciding(p)) ++n;
  return n;
}

int capturedSquares(const Position& pos, const Move& m, int out[4]) {
  int n = 0;
  for (int i = 0; i < m.ncap; ++i) out[n++] = m.caps[i];
  if (m.to != m.from && pos.board[m.to]) out[n++] = m.to;
  return n;
}

bool promotes(Piece q, int from, int to, bool captures) {
  const KindInfo& ki = info(q);
  if (ki.promoted || !canPromote(kindOf(q))) return false;
  if (captureRule()) return captures;
  const Color c = colorOf(q);
  switch (ki.timing) {
    case Timing::Enter: return inCamp(to, c);
    case Timing::Exit: return inCamp(from, c) && !inCamp(to, c);
    case Timing::Never: return false;
  }
  return false;
}

Piece pieceAfter(const Position& pos, const Move& m) {
  const Piece q = pos.board[m.from];
  int caps[4];
  const int n = capturedSquares(pos, m, caps);
  // Step 2 (7.2): the spirit piece captured last decides; exempt pieces
  // under royal do not convert.
  if (!(royalRule() && info(q).exempt))
    for (int i = n - 1; i >= 0; --i) {
      const Piece e = pos.board[caps[i]];
      if (e && info(e).spirit)
        return makePiece(info(e).group == DarkSpirit ? PromDarkSpirit : PromDeva, colorOf(q));
    }
  // Step 3 (8).
  if (promotes(q, m.from, m.to, m.to != m.from && n > 0))
    return makePiece(static_cast<Kind>(info(q).promotesTo), colorOf(q));
  return q;
}

void Position::apply(const Move& m) {
  const Piece q = board[m.from];
  const Piece after = pieceAfter(*this, m);
  for (int i = 0; i < m.ncap; ++i) board[m.caps[i]] = 0;
  board[m.from] = 0;
  board[m.to] = after;
  if (colorOf(q) == Gote) ++moveNumber;
  sideToMove = ~colorOf(q);
}

uint64_t Position::key() const {
  const Zobrist& z = zobrist();
  uint64_t h = sideToMove == Gote ? z.side : 0;
  for (int s = 0; s < kSquares; ++s)
    if (board[s]) h ^= z.piece[s][board[s]];
  return h;
}

Position Position::flipped() const {
  Position p;
  for (int s = 0; s < kSquares; ++s) p.board[flipSquare(s)] = flipPiece(board[s]);
  p.sideToMove = ~sideToMove;
  p.moveNumber = moveNumber;
  return p;
}

Move flipMove(const Move& m) {
  Move r = m;
  r.from = static_cast<int16_t>(flipSquare(m.from));
  r.to = static_cast<int16_t>(flipSquare(m.to));
  for (int i = 0; i < m.ncap; ++i) r.caps[i] = static_cast<int16_t>(flipSquare(m.caps[i]));
  return r;
}

}  // namespace maka
