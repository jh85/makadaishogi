// Random test positions shared by the self-consistency programs.

#pragma once

#include <vector>

#include "position.h"

namespace maka::test {

// Kinds that make positions interesting: lion-types, spirit pieces,
// go-betweens, emperors and royals, odori and hook pieces, deciding pieces.
inline const std::vector<Kind>& specialKinds() {
  static const std::vector<Kind> k = {
      Lion,       LionDog,    PromDarkSpirit, PromDeva,     DarkSpirit, Deva,     GoBetween,
      GoBetween,  PromKing,   PromKing,       King,         PromDrunkElephant,    DrunkElephant,
      Kirin,      Phoenix,    PromKirin,      PromPhoenix,  Guardian,   Wrestler, BuddhistDevil,
      SheDevil,   ViolentOx,  FlyingDragon,   Knight,       Donkey,     HookMover, Capricorn,
      FreeKing,   DragonKing, DragonHorse,    Pawn,         Lance,      Stone,    Iron,
      LeftChariot, RightChariot, Rook,        Bishop,       PromGoBetween};
  return k;
}

inline Kind randomValidKind(Rng& rng, bool special) {
  for (;;) {
    const Kind k = special ? specialKinds()[rng.below(specialKinds().size())]
                           : static_cast<Kind>(rng.below(KindCount));
    if (validKind(k)) return k;
  }
}

// A random dense position: a window of 5x5 to 12x12 squares packed with
// pieces, half of them from specialKinds(); a few royals and deciding
// pieces anywhere; unpromoted pieces may stand in the enemy camp (10.1).
inline Position scatter(Rng& rng) {
  Position p;
  p.board.fill(0);
  const int w = 5 + static_cast<int>(rng.below(8)), h = 5 + static_cast<int>(rng.below(8));
  const int x0 = static_cast<int>(rng.below(kFiles - w + 1)), y0 = static_cast<int>(rng.below(kRanks - h + 1));
  auto randomSquare = [&](bool window) {
    for (;;) {
      const int s = window ? makeSq(x0 + static_cast<int>(rng.below(w)), y0 + static_cast<int>(rng.below(h)))
                           : static_cast<int>(rng.below(kSquares));
      if (!p.board[s]) return s;
    }
  };
  for (Color c : {Sente, Gote}) {
    const int r = static_cast<int>(rng.below(4));
    if (r != 3) p.board[randomSquare(rng.below(2))] = makePiece(rng.below(3) ? King : PromKing, c);
    if (r >= 2) p.board[randomSquare(rng.below(2))] = makePiece(PromDrunkElephant, c);
    if (rng.below(2)) p.board[randomSquare(rng.below(2))] = makePiece(rng.below(2) ? FreeKing : Lion, c);
  }
  const int n = 4 + static_cast<int>(rng.below(w * h * 3 / 4));
  for (int i = 0; i < n; ++i)
    p.board[randomSquare(true)] = makePiece(randomValidKind(rng, rng.below(2)), rng.below(2) ? Sente : Gote);
  p.sideToMove = rng.below(2) ? Sente : Gote;
  return p;
}

// A sparse random position: a king (or emperor) per side, sometimes a
// prince, and a few strong pieces, placed anywhere.
inline Position sparse(Rng& rng) {
  static const Kind kinds[] = {Lion,     LionDog,  PromDarkSpirit, PromDeva, FreeKing,  DragonKing,
                               DragonHorse, HookMover, Capricorn,  Rook,     Guardian,  Wrestler,
                               Kirin,    Phoenix,  PromKing,       GoBetween, DarkSpirit, Deva, Pawn,
                               Knight,   ViolentOx, FlyingDragon,  Lance};
  Position p;
  p.board.fill(0);
  auto place = [&](Kind k, Color c) {
    for (;;) {
      const int s = static_cast<int>(rng.below(kSquares));
      if (p.board[s]) continue;
      p.board[s] = makePiece(k, c);
      return;
    }
  };
  for (Color c : {Sente, Gote}) {
    place(rng.below(3) ? King : PromKing, c);
    if (rng.below(4) == 0) place(PromDrunkElephant, c);
    const int n = 1 + static_cast<int>(rng.below(5));
    for (int i = 0; i < n; ++i) {
      Kind k = kinds[rng.below(sizeof kinds / sizeof kinds[0])];
      if (!validKind(k)) k = Rook;
      place(k, c);
    }
  }
  p.sideToMove = rng.below(2) ? Sente : Gote;
  return p;
}

}  // namespace maka::test
