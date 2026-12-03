// Maka dai shogi SFEN and move notation (RULES.md section 10). See
// docs/FORMAT.md.

#pragma once

#include <string>

#include "position.h"

namespace maka {

extern const char* const kStartSfen;

// Parses "<board> <b|w> <-> <move number>" (10.1); fields 2-4 are optional
// (defaults "b - 1"). Returns false and sets `error` on input that 10.1
// requires to be rejected. Codes are checked against the current promotion
// option (+HM and +CA only with promotion = capture).
bool parseSfen(const std::string& sfen, Position& out, std::string* error = nullptr);
std::string toSfen(const Position& pos);      // all four fields
std::string toSfen3(const Position& pos);     // "<board> <side> -" (no move number)

std::string squareName(int sq);                  // e.g. "10p", "19a"
bool parseSquare(const std::string& s, int& out);

// "10k10j", "9m9l9j", "10n10m11l10n", "14g14f+".
std::string moveToString(const Move& m);
// The syntax of 10.2: two to five squares and an optional trailing `+`.
// Whether the move is legal (and canonical) is decided against the legal
// moves (movegen.h, findLegal). `plus` tells whether a `+` was written.
bool parseMove(const std::string& token, Move& out, bool* plus = nullptr);

// Piece code with colour applied: "+DS" for Sente, "+ds" for Gote.
std::string pieceCode(Piece p);
int kindFromCode(const std::string& upperCode);  // "+DS" -> kind, or -1

// Human-readable diagram, as in RULES.md 3.4.
std::string diagram(const Position& pos);

}  // namespace maka
