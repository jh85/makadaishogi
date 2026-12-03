// Legal move generation for maka dai shogi (RULES.md sections 4-8, 10.3),
// "can capture" (9.4), the result of a move (9.1, 9.2) and perft (11.1).

#pragma once

#include <cstdint>
#include <vector>

#include "position.h"

namespace maka {

// All moves of the side to move allowed by sections 4-8, sorted, each
// written form once in its canonical form (10.3), with `promote` set
// exactly when the moving piece changes kind. Whether the game has ended is
// not considered (section 9 is the job of game.h); see legalIn.
std::vector<Move> generateLegal(const Position& pos);

// The moves of the piece on s (whoever is to move), appended to `out`,
// sorted: what generateLegal emits for that piece.
void generatePieceMoves(const Position& pos, int s, std::vector<Move>& out);

// Does the side to move have a move allowed by sections 4-8?
bool hasLegalMove(const Position& pos);

// The legal move with the identity of `m` (10.3: the written form without
// `+`), with its canonical `promote` flag. False if there is none.
bool findLegal(const Position& pos, const Move& m, Move& canonical);

// Section 9.4: side x can capture the piece on d (a piece of the other
// side), with a move allowed by sections 4-8 as if it were x's turn. With
// `emperors` false, moves of x's emperors are ignored (the test of 7.3).
bool canCapture(const Position& pos, Color x, int d, bool emperors = true);

// Can the piece on s capture the piece on d with one of its moves? Not for
// emperors (their moves depend on the safety test of 7.3).
bool pieceCaptures(const Position& pos, int s, int d);

enum class Outcome : uint8_t { Ongoing, SenteWins, GoteWins, Draw };

// Step 4 of section 5, the part decided by the move itself: the win of 9.1
// (escape) or 9.2 (capture of the last royal). `after` is `before` with the
// move applied. Repetition and "no legal move" are decided by game.h.
Outcome moveResult(const Position& before, const Move& m, const Position& after);

// 9.1, conditions 1-4.
bool escapes(const Position& before, const Move& m, const Position& after);

// 9.2: a position without a royal piece of either side is a finished game
// under win_rule = royal (Ongoing otherwise, and always under escape).
Outcome noRoyalResult(const Position& pos);

// The legal moves of a position taken on its own (perft): none if
// noRoyalResult has ended it.
std::vector<Move> legalIn(const Position& pos);

// Perft (11.1): move sequences of length `depth`; a move that ends the game
// (9.1, 9.2) is counted at the last ply and not expanded before it; a
// position without a legal move has none; repetition is ignored.
uint64_t perft(const Position& pos, int depth);

}  // namespace maka
