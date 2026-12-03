// A second, deliberately naive legal move generator for testing. It shares
// only the piece table (movement directions), the board representation and
// Position::apply (used for the emperor's safety test) with the engine;
// the movement rules, the capture restrictions, the canonical order of
// lion igui, conversion and promotion are re-implemented literally from
// RULES.md: for every own piece it enumerates a superset of written moves
// (<from><to>, <from><c...><to>, <from><c...><from>) and decides each one
// separately from the text of sections 4, 6, 7, 8 and 10.3.

#pragma once

#include <vector>

#include "position.h"

namespace maka {

std::vector<Move> slowGenerateLegal(const Position& pos);

// 9.4 by the literal definition: side x has a written move (sections 4-8)
// that captures the piece on d; emperors' moves are included when
// `emperors` is true.
bool slowCanCapture(const Position& pos, Color x, int d, bool emperors = true);

}  // namespace maka
