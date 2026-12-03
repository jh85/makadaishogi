// Tests of the game rules of RULES.md section 9 and of the random player:
//
//  * hand-made games: repetition (the start position counts; the fourth
//    occurrence draws), the order of the tests of 9.3 (a winning move that
//    also repeats a position for the fourth time wins), no legal move,
//    the no-royal rule, the game over after a result;
//  * random games under all four settings: the same seed gives the same
//    game, and every result is recomputed from the record by an
//    independent implementation (positions compared as SFEN text, results
//    from the definitions of 9.1 and 9.2 played out with "can capture");
//  * the engine settings: the ply limit and the adjudication stop games
//    where they should, and only then.
//
// Usage: gamecheck [--games N] [--seed N]

#include <cstdlib>
#include <cstring>
#include <map>

#include "check.h"
#include "game.h"
#include "mate.h"

using namespace maka;
using namespace maka::test;

namespace {

Position fromSfen(const std::string& s) {
  Position p;
  std::string err;
  if (!parseSfen(s, p, &err)) {
    std::printf("bad test SFEN (%s): %s\n", err.c_str(), s.c_str());
    ++failures;
  }
  return p;
}

// Plays the moves; every one must be legal.
Game playLine(const std::string& sfen, const std::vector<std::string>& moves) {
  Game g(fromSfen(sfen));
  for (const std::string& t : moves) {
    Move m;
    if (!parseMove(t, m) || !g.play(m)) {
      std::printf("FAIL cannot play %s in %s (%s)\n", t.c_str(), toSfen(g.current()).c_str(),
                  describe(g.status()).c_str());
      ++failures;
      break;
    }
  }
  return g;
}

const Status kOngoing{};

void testRepetition() {
  setOptions({WinRule::Escape, PromRule::Camp});
  // Kings shuffle: the start position occurs at plies 0, 4, 8 and 12.
  const std::string s = "19/19/9ki9/19/19/19/19/19/19/19/19/19/19/9KI9/19/19 b - 1";
  const std::vector<std::string> cycle = {"10n10o", "10c10b", "10o10n", "10b10c"};
  std::vector<std::string> line;
  for (int i = 0; i < 3; ++i) line.insert(line.end(), cycle.begin(), cycle.end());
  std::vector<std::string> short11(line.begin(), line.end() - 1);
  CHECK(playLine(s, short11).status() == kOngoing);
  Game g = playLine(s, line);
  CHECK(g.status() == (Status{Outcome::Draw, EndReason::Repetition}));
  CHECK(g.legalMoves().empty());
  Move m;
  CHECK(parseMove("10n10o", m) && !g.play(m));  // the game is over
  // The same moves from a position that is not the start: no repetition yet.
  std::vector<std::string> pre = {"10n10m", "10c10d", "10m10n", "10d10c"};
  pre.insert(pre.end(), line.begin(), line.end() - 4);
  CHECK(playLine(s, pre).status() == (Status{Outcome::Draw, EndReason::Repetition}));
  // The side to move is part of the position: same board, other side.
  const std::string w = "19/19/9ki9/19/19/19/19/19/19/19/19/19/19/9KI9/19/19 w - 1";
  Game h(fromSfen(w));
  CHECK(h.status() == kOngoing);
}

// 9.3: the result of the move comes before repetition.
void testOrder() {
  setOptions({WinRule::Escape, PromRule::Camp});
  // The lion reaches 10g with Gote to move three times by moves from
  // outside the camp, and a fourth time by escaping from 10f.
  // (The Gote king shuffles outside its own enemy camp, so it never
  // promotes to an emperor, which could capture the lion anywhere.)
  const std::string s = "ki18/19/19/19/19/19/19/9LI9/19/19/19/19/19/19/19/19 b - 1";
  std::vector<std::string> line = {"10h10g", "19a18a", "10g10h", "18a19a", "10h10g", "19a18a", "10g10h",
                                   "18a19a", "10h10g", "19a18a", "10g10f", "18a19a"};
  CHECK(playLine(s, line).status() == kOngoing);
  line.push_back("10f10g");
  CHECK(playLine(s, line).status() == (Status{Outcome::SenteWins, EndReason::Escape}));
  // Without the visit to the camp the start position occurs a fourth time
  // at ply 12: a draw.
  std::vector<std::string> other = {"10h10g", "19a18a", "10g10h", "18a19a", "10h10g", "19a18a",
                                    "10g10h", "18a19a", "10h10g", "19a18a", "10g10h", "18a19a"};
  CHECK(playLine(s, other).status() == (Status{Outcome::Draw, EndReason::Repetition}));
}

void testNoMovesAndNoRoyal() {
  for (const Options& o : allOptions()) {
    setOptions(o);
    // Example 15: a lone left chariot on 19a cannot move. Under the royal
    // rule a side without a royal piece has lost first (9.2).
    Game g(fromSfen("LC18/19/19/19/19/19/19/19/19/19/19/19/19/19/19/9ki9 b - 1"));
    CHECK(g.status() == (Status{Outcome::GoteWins, royalRule() ? EndReason::NoRoyal : EndReason::NoMoves}));
    Game k(fromSfen("LC18/19/19/19/19/19/19/19/19/19/19/19/19/19/19/9KI9 b - 1"));
    if (royalRule()) CHECK(k.status() == (Status{Outcome::SenteWins, EndReason::NoRoyal}));
    else CHECK(k.status() == kOngoing);
    Game e(fromSfen("LC18/19/19/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1"));
    CHECK(e.status() == (royalRule() ? Status{Outcome::Draw, EndReason::NoRoyal}
                                     : Status{Outcome::GoteWins, EndReason::NoMoves}));
    CHECK(e.legalMoves().empty());
    // Example 12: 10f1a captures Gote's last piece, which leaves Gote
    // without a legal move (under royal: no royal piece from the start).
    const std::string e12 = "18pa/19/19/19/19/9CA9/19/19/19/19/19/19/19/19/19/19 b - 1";
    if (royalRule()) {
      CHECK(Game(fromSfen(e12)).status() == (Status{Outcome::Draw, EndReason::NoRoyal}));
    } else {
      CHECK(playLine(e12, {"10f1a"}).status() == (Status{Outcome::SenteWins, EndReason::NoMoves}));
      // (Under capture promotion the capricorn can promote: not deciding.)
      CHECK(playLine(e12, {"10f11g"}).status() ==
            (captureRule() ? kOngoing : Status{Outcome::SenteWins, EndReason::Escape}));
      CHECK(playLine(e12, {"10f12f"}).status() == kOngoing);
    }
  }
  // Under the royal rule: capturing the last royal piece wins; capturing
  // one of two does not.
  setOptions({WinRule::Royal, PromRule::Camp});
  CHECK(playLine("19/19/19/19/19/19/19/9ki9/9GO9/19/19/19/19/19/19/9KI9 b - 1", {"10i10h"}).status() ==
        (Status{Outcome::SenteWins, EndReason::Royal}));
  CHECK(playLine("19/19/19/19/19/19/19/9ki9/9GO9/19/19/19/19/19/19/9KI8ki b - 1", {"10i10h"}).status() ==
        kOngoing);
  // Under escape the king is an ordinary piece (Gote keeps a pawn to move).
  setOptions({WinRule::Escape, PromRule::Camp});
  CHECK(playLine("19/18pa/19/19/19/19/19/9ki9/9GO9/19/19/19/19/19/19/9KI9 b - 1", {"10i10h"}).status() ==
        kOngoing);
}

// ---- recomputation of a result from the record ----

// The literal 9.1 and 9.4: the piece and the position after the move.
bool literalEscape(const Position& before, const Move& m, const Position& after) {
  const Piece q = before.board[m.from];
  const Color c = colorOf(q);
  if (!deciding(q) || !inCamp(m.from, c) || inCamp(m.to, c) || !deciding(after.board[m.to])) return false;
  // Can the opponent capture it? Every move of the opponent played out,
  // emperors' moves included (they are legal moves).
  Position t = after;
  t.sideToMove = ~c;
  for (const Move& r : generateLegal(t)) {
    int caps[4];
    const int n = capturedSquares(t, r, caps);
    for (int i = 0; i < n; ++i)
      if (caps[i] == m.to) return false;
  }
  return true;
}

int countRoyals(const Position& p, Color c) {
  int n = 0;
  for (Piece x : p.board)
    if (x && colorOf(x) == c) {
      const std::string code = info(x).code;
      n += code == "KI" || code == "+KI" || code == "+DE";
    }
  return n;
}

Status recompute(const Game& g) {
  const auto& h = g.history();
  const auto& moves = g.moves();
  std::map<std::string, int> seen;
  seen[toSfen3(h[0])] = 1;
  if (royalRule()) {
    const int s = countRoyals(h[0], Sente), w = countRoyals(h[0], Gote);
    if (s == 0 && w == 0) return {Outcome::Draw, EndReason::NoRoyal};
    if (s == 0) return {Outcome::GoteWins, EndReason::NoRoyal};
    if (w == 0) return {Outcome::SenteWins, EndReason::NoRoyal};
  }
  for (size_t i = 0; i < moves.size(); ++i) {
    const Position& b = h[i];
    const Position& a = h[i + 1];
    const Color c = b.sideToMove;
    const Outcome win = c == Sente ? Outcome::SenteWins : Outcome::GoteWins;
    if (royalRule()) {
      if (countRoyals(a, ~c) == 0) return {win, EndReason::Royal};
    } else if (literalEscape(b, moves[i], a)) {
      return {win, EndReason::Escape};
    }
    if (++seen[toSfen3(a)] == 4) return {Outcome::Draw, EndReason::Repetition};
    if (generateLegal(a).empty()) return {win, EndReason::NoMoves};
  }
  return kOngoing;
}

void testRandomGames(uint64_t seed, int games) {
  for (const Options& o : allOptions()) {
    setOptions(o);
    PlaySettings ps;
    ps.maxPlies = 1500;
    long ended = 0;
    for (int i = 0; i < games; ++i) {
      Position start;
      parseSfen(kStartSfen, start);
      const PlayedGame a = playGame(start, seed + static_cast<uint64_t>(i), ps);
      const PlayedGame b = playGame(start, seed + static_cast<uint64_t>(i), ps);
      CHECK(a.game.moves() == b.game.moves());
      const Game& g = a.game;
      // Every position after a move is the previous one with the move applied.
      for (size_t k = 0; k < g.moves().size(); ++k) {
        Position p = g.history()[k];
        p.apply(g.moves()[k]);
        if (!p.sameState(g.history()[k + 1])) {
          std::printf("FAIL history %zu\n", k);
          ++failures;
        }
      }
      const Status st = g.status(), re = recompute(g);
      if (st != re) {
        std::printf("FAIL game %d (%s): engine %s, recomputed %s\n", i, optionsName(o).c_str(),
                    describe(st).c_str(), describe(re).c_str());
        ++failures;
      }
      ++checks;
      if (a.stop == StopReason::None) {
        ++ended;
        CHECK(st.over());
      } else if (a.stop == StopReason::Cutoff) {
        CHECK(!st.over() && static_cast<long>(g.plies()) == ps.maxPlies);
      } else {
        CHECK(!royalRule() && !st.over() && g.current().deciders(Sente) == 0 &&
              g.current().deciders(Gote) == 0);
        // Before the last move a deciding piece was still on the board.
        const Position& prev = g.history()[g.plies() - 1];
        CHECK(g.plies() == 0 || prev.deciders(Sente) + prev.deciders(Gote) > 0);
      }
    }
    if (games >= 4) CHECK(ended > 0);
    std::printf("%s: %d games, %ld reached a result\n", optionsName(o).c_str(), games, ended);
  }
  // Different seeds give different games.
  setOptions({WinRule::Escape, PromRule::Camp});
  Position start;
  parseSfen(kStartSfen, start);
  CHECK(playGame(start, 1, PlaySettings()).game.moves() != playGame(start, 2, PlaySettings()).game.moves());
  // The documented derivation (docs/FORMAT.md): splitmix64 seeded with the
  // game seed gives the seeds of Sente's and Gote's streams; each side
  // draws uniformly from its own stream.
  for (uint64_t sd = 1; sd <= 5; ++sd) {
    const PlayedGame pg = playGame(start, sd, PlaySettings());
    Rng derive(sd);
    Rng streams[2] = {Rng(derive.next()), Rng(derive.next())};
    Game g(start);
    for (size_t k = 0; k < pg.game.moves().size(); ++k) {
      const std::vector<Move>& legal = g.legalMoves();
      g.playUnchecked(legal[streams[g.current().sideToMove].below(legal.size())]);
    }
    CHECK(g.moves() == pg.game.moves());
  }
}

// Stage 3: the random player with the mate search (and with avoidance of
// a win at once) plays a winning move whenever one exists, its games are
// reproducible, and their results recompute from the record.
void testMatePlayer(uint64_t seed, int games) {
  for (const Options& o : allOptions()) {
    setOptions(o);
    Position start;
    parseSfen(kStartSfen, start);
    for (int avoid : {0, -1}) {
      PlaySettings ps;
      ps.maxPlies = 1500;
      ps.avoidMate = avoid;
      long wins = 0;
      for (int i = 0; i < games; ++i) {
        const uint64_t sd = seed + 100 + static_cast<uint64_t>(i);
        const PlayedGame a = playGame(start, sd, ps, mateChooser(ps));
        if (i == 0) CHECK(playGame(start, sd, ps, mateChooser(ps)).game.moves() == a.game.moves());
        const Game& g = a.game;
        for (size_t k = 0; k < g.moves().size(); ++k) {
          const Position& before = g.history()[k];
          if (!canWinAtOnce(before)) continue;
          ++wins;
          ++checks;
          if (!winsAtOnce(before, g.moves()[k], g.history()[k + 1])) {
            std::printf("FAIL a win at once was missed (%s, seed %llu, ply %zu)\n", optionsName(o).c_str(),
                        static_cast<unsigned long long>(sd), k);
            ++failures;
          }
        }
        ++checks;
        if (g.status() != recompute(g)) {
          std::printf("FAIL mate player game %d (%s): engine %s, recomputed %s\n", i, optionsName(o).c_str(),
                      describe(g.status()).c_str(), describe(recompute(g)).c_str());
          ++failures;
        }
      }
      CHECK(wins > 0);
    }
  }
}

}  // namespace

int main(int argc, char** argv) {
  uint64_t seed = 1;
  int games = 40;
  for (int i = 1; i < argc; ++i) {
    auto next = [&]() { return i + 1 < argc ? argv[++i] : "0"; };
    if (!std::strcmp(argv[i], "--seed")) seed = std::strtoull(next(), nullptr, 10);
    else if (!std::strcmp(argv[i], "--games")) games = std::atoi(next());
    else {
      std::printf("unknown option %s\n", argv[i]);
      return 2;
    }
  }
  testRepetition();
  testOrder();
  testNoMovesAndNoRoyal();
  testRandomGames(seed, games);
  testMatePlayer(seed, std::max(2, games / 10));
  return finish("gamecheck");
}
