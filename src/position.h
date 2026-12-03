// Maka dai shogi position and the turn sequence of RULES.md section 5,
// steps 1-3 (movement and capture, conversion, promotion). Step 4 (the end
// of the game) is decided by movegen.h (the result of a move) and game.h.

#pragma once

#include <array>
#include <cstdint>
#include <string>

#include "types.h"

namespace maka {

struct Position {
  std::array<Piece, kSquares> board{};  // 0 = empty
  Color sideToMove = Sente;
  int moveNumber = 1;  // fourth SFEN field; informational, not part of the state

  Piece at(int sq) const { return board[sq]; }
  int royals(Color c) const;    // royal pieces of c on the board (9.2)
  int deciders(Color c) const;  // deciding pieces of c on the board (9.1)

  // Plays a move (steps 1-3 of section 5) and passes the turn to the
  // opponent of the moving piece. The move is assumed to be legal; its
  // `promote` flag is ignored (promotion and conversion are compulsory and
  // recomputed). The move number is incremented when Gote has moved.
  void apply(const Move& m);

  // Zobrist key of the repetition state (9.3): board and side to move.
  uint64_t key() const;
  // Same position for repetition (move number ignored).
  bool sameState(const Position& o) const {
    return board == o.board && sideToMove == o.sideToMove;
  }

  // The board rotated by 180 degrees with colours and side to move
  // swapped: an equivalent position for the other player. (There is no
  // left-right symmetry: LC, RH, DS and DV are not symmetric, section 2.)
  Position flipped() const;
};

inline int flipSquare(int sq) { return kSquares - 1 - sq; }
inline Piece flipPiece(Piece p) { return p ? static_cast<Piece>(((p - 1) ^ 1) + 1) : Piece{0}; }
Move flipMove(const Move& m);

// The physical vector of a relative direction for side c.
inline Dir physical(Dir d, Color c) {
  return c == Sente ? d : Dir{static_cast<int8_t>(-d.dx), static_cast<int8_t>(-d.dy)};
}
// The square at offset (dx, dy) from s, or kNoSquare off the board.
inline int offsetSq(int s, int dx, int dy) {
  const int x = sqX(s) + dx, y = sqY(s) + dy;
  return onBoard(x, y) ? makeSq(x, y) : kNoSquare;
}

// The squares at distance 1 (king neighbours) and at distance 1 or 2
// (the lion's squares, 6.1) of each square.
struct Around {
  std::array<std::array<int16_t, 8>, kSquares> n1;
  std::array<uint8_t, kSquares> c1;
  std::array<std::array<int16_t, 24>, kSquares> n2;
  std::array<uint8_t, kSquares> c2;
};
const Around& around();

// Squares captured by the move, in order of capture (10.2): the squares of
// the caps, then the final square if the piece displaces a piece there.
int capturedSquares(const Position& pos, const Move& m, int out[4]);

// The moving piece after steps 2 and 3 of section 5: converted (7.2), or
// promoted (8), or unchanged.
Piece pieceAfter(const Position& pos, const Move& m);

// Does the piece promote at the end of the move (step 3, section 8)?
// `captures`: the move captured by displacement or by an odori jump.
bool promotes(Piece q, int from, int to, bool captures);

}  // namespace maka
