// Game record and the end-of-game rules of RULES.md section 9; the random
// player of stage 2 and its engine settings (9.5).

#pragma once

#include <cstdint>
#include <functional>
#include <string>
#include <unordered_map>
#include <vector>

#include "movegen.h"

namespace maka {

enum class EndReason {
  None,
  Escape,      // 9.1: a deciding piece escaped from the enemy camp
  Royal,       // 9.2: the move captured the opponent's last royal piece
  NoRoyal,     // 9.2: a position without a royal piece (set-up position)
  NoMoves,     // 9.3: the side to move has no legal move and loses
  Repetition,  // 9.3: fourth occurrence of a position (draw)
};

struct Status {
  Outcome outcome = Outcome::Ongoing;
  EndReason reason = EndReason::None;
  bool operator==(const Status& o) const { return outcome == o.outcome && reason == o.reason; }
  bool operator!=(const Status& o) const { return !(*this == o); }
  bool over() const { return outcome != Outcome::Ongoing; }
};

const char* reasonToken(EndReason r);      // "escape", "royal", "noroyal", "nomoves", "repetition"
std::string describe(const Status& s);     // "sente wins (escape)"
std::string statusToken(const Status& s);  // "win sente escape", "draw repetition", "ongoing"
// The result of a move by itself (9.1, 9.2) as a status: Escape or Royal.
Status moveStatus(const Position& before, const Move& m, const Position& after);

class Game {
 public:
  explicit Game(const Position& start);

  const Position& current() const { return history_.back(); }
  const Position& initial() const { return history_.front(); }
  const std::vector<Position>& history() const { return history_; }
  const std::vector<Move>& moves() const { return moves_; }
  size_t plies() const { return moves_.size(); }

  // Status of the game (section 9.3): after a move, (1) the win of 9.1 or
  // 9.2 by that move, (2) repetition, (3) no legal move; before the first
  // move, the no-royal rule of 9.2, then no legal move.
  Status status() const;
  // Legal moves of the current position; empty once the game is over.
  const std::vector<Move>& legalMoves() const;

  // Plays a move (with or without the right `+`); returns false (and
  // changes nothing) if the game is over or the move is not legal.
  bool play(const Move& m);
  // Plays a move known to be legal (canonical) in an ongoing game.
  void playUnchecked(const Move& m);

 private:
  std::vector<Position> history_;
  std::vector<Move> moves_;
  std::unordered_map<uint64_t, std::vector<uint32_t>> seen_;  // key -> indices into history_
  Status moveEnd_;  // the result of the last move (9.1, 9.2) or repetition
  mutable bool statusValid_ = false, legalValid_ = false;
  mutable Status status_;
  mutable std::vector<Move> legal_;
};

// ---- Stage 2: the random player and its engine settings ----

// Engine settings (9.5): they stop games, but a stopped game has no result
// under the rules.
struct PlaySettings {
  long maxPlies = 4000;     // ply limit; 0 = none
  bool adjudicate = true;   // escape: stop when neither side has a deciding piece
  // Stage 3 (mate.h, used through mateChooser): node budget of the mate
  // search per move (0 = off), its ply limit, and the avoidance of sudden
  // losses (0 = off, -1 = "can win at once" only, 1 or 3) with its node
  // budget per candidate move. uniformChoice ignores them.
  size_t mateNodes = 30;
  int matePly = 41;
  int avoidMate = 0;
  size_t avoidNodes = 2000;
};

enum class StopReason { None, Cutoff, Adjudicated };

struct PlayedGame {
  Game game;
  StopReason stop = StopReason::None;
  // Stage 3 statistics: moves chosen by the mate search, and moves for
  // which the avoidance filter removed something.
  long mateMoves = 0, avoidedMoves = 0;
};

// Chooses a move for the side to move of an ongoing game. The default
// picks uniformly at random; stage 3 (mate.h) adds the mate search and the
// avoidance filter.
using MoveChooser = std::function<Move(const Game&, Rng&, PlayedGame&)>;
Move uniformChoice(const Game& g, Rng& rng, PlayedGame& pg);

// Plays a game from `start` until it ends under the rules or an engine
// setting stops it. Each side draws from its own stream derived from
// `seed`, so a seed reproduces the game.
PlayedGame playGame(const Position& start, uint64_t seed, const PlaySettings& s,
                    const MoveChooser& choose = uniformChoice);

}  // namespace maka
