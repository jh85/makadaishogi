#include "game.h"

#include <algorithm>

namespace maka {

namespace {

const char* colorName(Color c) { return c == Sente ? "sente" : "gote"; }
Outcome winner(Color c) { return c == Sente ? Outcome::SenteWins : Outcome::GoteWins; }

}  // namespace

const char* reasonToken(EndReason r) {
  switch (r) {
    case EndReason::Escape: return "escape";
    case EndReason::Royal: return "royal";
    case EndReason::NoRoyal: return "noroyal";
    case EndReason::NoMoves: return "nomoves";
    case EndReason::Repetition: return "repetition";
    case EndReason::None: break;
  }
  return "none";
}

std::string describe(const Status& s) {
  if (s.outcome == Outcome::Ongoing) return "ongoing";
  if (s.outcome == Outcome::Draw) return std::string("draw (") + reasonToken(s.reason) + ")";
  return std::string(s.outcome == Outcome::SenteWins ? "sente" : "gote") + " wins (" + reasonToken(s.reason) + ")";
}

std::string statusToken(const Status& s) {
  if (s.outcome == Outcome::Ongoing) return "ongoing";
  if (s.outcome == Outcome::Draw) return std::string("draw ") + reasonToken(s.reason);
  return std::string("win ") + colorName(s.outcome == Outcome::SenteWins ? Sente : Gote) + " " +
         reasonToken(s.reason);
}

Status moveStatus(const Position& before, const Move& m, const Position& after) {
  const Outcome o = moveResult(before, m, after);
  if (o == Outcome::Ongoing) return {};
  return {o, royalRule() ? EndReason::Royal : EndReason::Escape};
}

Game::Game(const Position& start) {
  history_.push_back(start);
  seen_[start.key()].push_back(0);
}

Status Game::status() const {
  if (statusValid_) return status_;
  statusValid_ = true;
  if (moveEnd_.over()) return status_ = moveEnd_;
  const Position& p = current();
  const Outcome nr = noRoyalResult(p);
  if (nr != Outcome::Ongoing) return status_ = {nr, EndReason::NoRoyal};
  if (!hasLegalMove(p)) return status_ = {winner(~p.sideToMove), EndReason::NoMoves};
  return status_ = {};
}

const std::vector<Move>& Game::legalMoves() const {
  static const std::vector<Move> none;
  if (status().over()) return none;
  if (!legalValid_) {
    legal_ = generateLegal(current());
    legalValid_ = true;
  }
  return legal_;
}

bool Game::play(const Move& m) {
  if (status().over()) return false;
  const std::vector<Move>& legal = legalMoves();
  for (const Move& c : legal)
    if (c.sameIdentity(m)) {
      playUnchecked(c);
      return true;
    }
  return false;
}

void Game::playUnchecked(const Move& m) {
  const Position& before = current();
  Position next = before;
  next.apply(m);
  moveEnd_ = moveStatus(before, m, next);
  const uint64_t k = next.key();
  std::vector<uint32_t>& occ = seen_[k];
  if (!moveEnd_.over()) {
    int count = 1;  // the new position itself
    for (uint32_t i : occ) count += history_[i].sameState(next);
    if (count >= 4) moveEnd_ = {Outcome::Draw, EndReason::Repetition};
  }
  occ.push_back(static_cast<uint32_t>(history_.size()));
  history_.push_back(next);
  moves_.push_back(m);
  statusValid_ = legalValid_ = false;
}

Move uniformChoice(const Game& g, Rng& rng, PlayedGame&) {
  const std::vector<Move>& legal = g.legalMoves();
  return legal[rng.below(legal.size())];
}

PlayedGame playGame(const Position& start, uint64_t seed, const PlaySettings& s, const MoveChooser& choose) {
  Rng derive(seed);
  Rng streams[2] = {Rng(derive.next()), Rng(derive.next())};
  PlayedGame pg{Game(start)};
  for (;;) {
    if (pg.game.status().over()) break;
    if (s.adjudicate && !royalRule() && pg.game.current().deciders(Sente) == 0 &&
        pg.game.current().deciders(Gote) == 0) {
      pg.stop = StopReason::Adjudicated;
      break;
    }
    if (s.maxPlies > 0 && static_cast<long>(pg.game.plies()) >= s.maxPlies) {
      pg.stop = StopReason::Cutoff;
      break;
    }
    const Color side = pg.game.current().sideToMove;
    const Move m = choose(pg.game, streams[side], pg);
    pg.game.playUnchecked(m);
  }
  return pg;
}

}  // namespace maka
