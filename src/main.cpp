// maka: maka dai shogi legal move generator, perft and random games.
//
//   maka moves  [SFEN|startpos] [moves...] [--by-piece]   list legal moves
//   maka perft  DEPTH [SFEN|startpos] [moves...] [--divide]
//   maka show   [SFEN|startpos] [moves...]                 print a diagram
//   maka play   [--seed N] [--games N] [--max-plies N] [--adjudicate on|off]
//               [--mate-nodes N] [--mate-ply N] [--avoid-mate 0|win|1|3]
//               [--avoid-nodes N] [--sfen SFEN] [--quiet] [--show]
//                                                          random vs random
//   maka mate   [SFEN|startpos] [moves...] [--ply N] [--nodes N]
//                                                          mate search (BNS)
//   maka batch                                             line protocol on stdin
//
// Any command also takes the rule options of RULES.md section 1:
//   --win-rule escape|royal      (default escape)
//   --promotion camp|capture     (default camp)
//
// See README.md and docs/FORMAT.md.

#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <iostream>
#include <map>
#include <sstream>
#include <string>
#include <vector>

#include "game.h"
#include "mate.h"
#include "notation.h"

using namespace maka;

namespace {

[[noreturn]] void die(const std::string& msg) {
  std::cerr << "error: " << msg << "\n";
  std::exit(1);
}

Position parsePositionArg(const std::string& arg) {
  Position pos;
  std::string err;
  if (!parseSfen(arg == "startpos" ? kStartSfen : arg, pos, &err)) die("bad SFEN: " + err);
  return pos;
}

// Plays the moves from `pos`, validating each; returns false with `err`.
bool playMoves(Position& pos, const std::vector<std::string>& moves, std::string& err) {
  for (const std::string& t : moves) {
    Move m, c;
    if (!parseMove(t, m)) {
      err = "unparsable move " + t;
      return false;
    }
    if (!findLegal(pos, m, c)) {
      err = "illegal move " + t + " in " + toSfen(pos);
      return false;
    }
    pos.apply(c);
  }
  return true;
}

// Splits "SFEN|startpos [moves...]" style arguments. A SFEN given as one
// shell argument may contain spaces; it may also be split over up to four
// arguments if they look like SFEN fields.
void positionAndMoves(const std::vector<std::string>& args, size_t i, Position& pos,
                      std::vector<std::string>& moves) {
  std::string sfen = "startpos";
  if (i < args.size()) {
    sfen = args[i++];
    if (sfen != "startpos" && sfen.find(' ') == std::string::npos) {
      for (int f = 0; f < 3 && i < args.size(); ++f) {
        const std::string& a = args[i];
        Move m;
        if (f == 0 && a != "b" && a != "w") break;
        if (f > 0 && parseMove(a, m)) break;
        sfen += " " + a;
        ++i;
      }
    }
  }
  pos = parsePositionArg(sfen);
  moves.assign(args.begin() + static_cast<long>(i), args.end());
}

Position positionFromArgs(const std::vector<std::string>& args, size_t i) {
  Position pos;
  std::vector<std::string> moves;
  positionAndMoves(args, i, pos, moves);
  std::string err;
  if (!playMoves(pos, moves, err)) die(err);
  return pos;
}

std::string joinMoves(const std::vector<Move>& moves) {
  std::string s;
  for (const Move& m : moves) s += (s.empty() ? "" : " ") + moveToString(m);
  return s;
}

int cmdMoves(std::vector<std::string> args) {
  bool byPiece = false;
  for (auto it = args.begin(); it != args.end();) {
    if (*it == "--by-piece") {
      byPiece = true;
      it = args.erase(it);
    } else {
      ++it;
    }
  }
  const Position pos = positionFromArgs(args, 1);
  const std::vector<Move> legal = generateLegal(pos);
  std::cout << legal.size() << " legal moves (" << optionsSummary() << ")\n";
  if (byPiece) {
    std::map<std::string, int> count;
    for (const Move& m : legal) {
      const KindInfo& ki = info(pos.board[m.from]);
      ++count[ki.code + " " + ki.name];
    }
    for (const auto& [k, v] : count) std::cout << "  " << k << ": " << v << "\n";
    return 0;
  }
  for (const Move& m : legal) std::cout << moveToString(m) << "\n";
  return 0;
}

int cmdShow(const std::vector<std::string>& args) {
  const Position pos = positionFromArgs(args, 1);
  std::cout << diagram(pos) << "sfen " << toSfen(pos) << "\n"
            << generateLegal(pos).size() << " legal moves (" << optionsSummary() << ")\n";
  return 0;
}

int cmdPerft(const std::vector<std::string>& args) {
  if (args.size() < 2) die("usage: maka perft DEPTH [SFEN|startpos] [moves...] [--divide]");
  const int depth = std::atoi(args[1].c_str());
  bool divide = false;
  std::vector<std::string> rest{"perft"};
  for (size_t i = 2; i < args.size(); ++i) {
    if (args[i] == "--divide") divide = true;
    else rest.push_back(args[i]);
  }
  const Position pos = positionFromArgs(rest, 1);
  const auto t0 = std::chrono::steady_clock::now();
  uint64_t total = 0;
  if (divide && depth >= 1) {
    for (const Move& m : legalIn(pos)) {
      Position next = pos;
      next.apply(m);
      const bool ends = moveResult(pos, m, next) != Outcome::Ongoing;
      const uint64_t n = depth == 1 ? 1 : ends ? 0 : perft(next, depth - 1);
      std::cout << moveToString(m) << ": " << n << (ends ? " (ends the game)" : "") << "\n";
      total += n;
    }
  } else {
    total = perft(pos, depth);
  }
  const double sec = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
  std::cout << "perft " << depth << " = " << total << "  (" << optionsSummary() << ", " << sec << " s, "
            << static_cast<uint64_t>(total / (sec > 0 ? sec : 1e-9)) << " nodes/s)\n";
  return 0;
}

// Builds a game from a start position and moves, validating each move.
bool buildGame(const Position& start, const std::vector<std::string>& moves, Game& game, std::string& err) {
  Game g(start);
  for (const std::string& t : moves) {
    Move m;
    if (!parseMove(t, m)) {
      err = "unparsable move " + t;
      return false;
    }
    if (g.status().over()) {
      err = "game over before " + t;
      return false;
    }
    if (!g.play(m)) {
      err = "illegal move " + t + " in " + toSfen(g.current());
      return false;
    }
  }
  game = std::move(g);
  return true;
}

bool onOff(const std::string& v, bool& out) {
  if (v == "on") out = true;
  else if (v == "off") out = false;
  else return false;
  return true;
}

const char* stopName(StopReason r) {
  return r == StopReason::Cutoff ? "cutoff" : r == StopReason::Adjudicated ? "adjudicated" : "";
}

// Random against random (stage 2). Game i of a run uses seed + i - 1.
int cmdPlay(const std::vector<std::string>& args) {
  uint64_t seed = 1;
  int games = 1;
  PlaySettings ps;
  bool quiet = false, show = false;
  std::string sfen = kStartSfen;
  for (size_t i = 1; i < args.size(); ++i) {
    const std::string& a = args[i];
    auto value = [&]() -> std::string {
      if (i + 1 >= args.size()) die("missing value for " + a);
      return args[++i];
    };
    if (a == "--seed") seed = std::strtoull(value().c_str(), nullptr, 10);
    else if (a == "--games") games = std::atoi(value().c_str());
    else if (a == "--max-plies") ps.maxPlies = std::atol(value().c_str());
    else if (a == "--adjudicate") {
      if (!onOff(value(), ps.adjudicate)) die("--adjudicate must be on or off");
    } else if (a == "--mate-nodes") ps.mateNodes = std::strtoull(value().c_str(), nullptr, 10);
    else if (a == "--mate-ply") {
      ps.matePly = std::atoi(value().c_str());
      if (ps.matePly < 1) die("--mate-ply must be positive");
    } else if (a == "--avoid-mate") {
      const std::string v = value();
      if (v == "0") ps.avoidMate = 0;
      else if (v == "win") ps.avoidMate = -1;
      else if (v == "1") ps.avoidMate = 1;
      else if (v == "3") ps.avoidMate = 3;
      else die("--avoid-mate must be 0, win, 1 or 3");
    } else if (a == "--avoid-nodes") ps.avoidNodes = std::strtoull(value().c_str(), nullptr, 10);
    else if (a == "--sfen") sfen = value();
    else if (a == "--quiet") quiet = true;
    else if (a == "--show") show = true;
    else die("unknown option " + a);
  }
  const Position start = parsePositionArg(sfen);
  std::map<std::string, int> tally;
  long totalPlies = 0, mateMoves = 0, avoided = 0;
  const bool stage3 = ps.mateNodes > 0 || ps.avoidMate != 0;
  const MoveChooser chooser = stage3 ? mateChooser(ps) : MoveChooser(uniformChoice);
  const auto t0 = std::chrono::steady_clock::now();
  for (int g = 0; g < games; ++g) {
    const uint64_t gameSeed = seed + static_cast<uint64_t>(g);
    const PlayedGame pg = playGame(start, gameSeed, ps, chooser);
    mateMoves += pg.mateMoves;
    avoided += pg.avoidedMoves;
    const Game& game = pg.game;
    totalPlies += static_cast<long>(game.plies());
    std::string res;
    if (pg.stop == StopReason::Cutoff) res = "cutoff (ply limit; an engine setting, not a result)";
    else if (pg.stop == StopReason::Adjudicated)
      res = "adjudicated draw (no deciding piece left; an engine setting, not a result)";
    else res = describe(game.status());
    ++tally[pg.stop != StopReason::None ? stopName(pg.stop) : statusToken(game.status())];
    std::cout << "game " << g + 1 << " seed " << gameSeed << ": " << res << " after " << game.plies() << " plies\n";
    if (!quiet) {
      std::cout << "sfen " << toSfen(game.initial()) << "\n"
                << "moves " << joinMoves(game.moves()) << "\n"
                << "final " << toSfen(game.current()) << "\n";
    }
    if (show) std::cout << diagram(game.current());
  }
  if (games > 1) {
    const double sec = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
    std::cout << "summary (" << optionsSummary() << "):";
    for (const auto& [k, v] : tally) std::cout << " [" << k << "] " << v;
    std::cout << "\n" << games << " games, " << totalPlies << " plies (" << totalPlies / games << " per game), "
              << sec << " s, " << static_cast<long>(totalPlies / (sec > 0 ? sec : 1e-9)) << " plies/s\n";
    if (stage3)
      std::cout << "moves from the mate search: " << mateMoves << "; moves where avoidance removed a move: " << avoided
                << "\n";
  }
  return 0;
}

const char* mateResultName(MateResult r) {
  return r == MateResult::kMate ? "mate" : r == MateResult::kNoMate ? "nomate" : "unknown";
}

// Why a search answered unknown: "over" (the game is over at the root),
// "nodes" (the node limit was reached) or "ply" (the search finished and
// found no mate within the ply limit).
const char* unknownReason(const Position& pos, const MateAnswer& ans) {
  if (noRoyalResult(pos) != Outcome::Ongoing || !hasLegalMove(pos)) return "over";
  return ans.nodeLimitReached ? "nodes" : "ply";
}

// Mate search (stage 3): the side to move attacks.
int cmdMate(const std::vector<std::string>& args) {
  int ply = 41;
  size_t nodes = 1000000;
  std::vector<std::string> rest{"mate"};
  for (size_t i = 1; i < args.size(); ++i) {
    if (args[i] == "--ply" && i + 1 < args.size()) ply = std::atoi(args[++i].c_str());
    else if (args[i] == "--nodes" && i + 1 < args.size()) nodes = std::strtoull(args[++i].c_str(), nullptr, 10);
    else rest.push_back(args[i]);
  }
  if (ply < 1) die("--ply must be positive");
  const Position pos = positionFromArgs(rest, 1);
  MateSolver solver(64);
  solver.setMaxPly(ply);
  const auto t0 = std::chrono::steady_clock::now();
  const MateAnswer ans = solver.solve(pos, nodes);
  const double sec = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();
  std::cout << mateResultName(ans.result);
  if (ans.result == MateResult::kMate) std::cout << " in " << ans.matePly << " plies: " << joinMoves(ans.pv);
  if (ans.result == MateResult::kUnknown) {
    const std::string why = unknownReason(pos, ans);
    std::cout << (why == "over" ? " (the game is already over)"
                  : why == "ply" ? " (no mate within the ply limit; a longer one is not excluded)"
                                 : " (node limit reached)");
  }
  std::cout << "\n" << ans.nodes << " nodes, " << sec << " s (" << optionsSummary() << ", ply limit " << ply << ")\n";
  return 0;
}

// Line protocol for scripted use (tests, tools); see docs/FORMAT.md. One
// command per line:
//   options <escape|royal> <camp|capture>   -> "ok"
//   position startpos [moves m1 m2 ...]     -> "ok" or "error ..."
//   position sfen <board> [<b|w> [- [<n>]]] [moves m1 m2 ...]
//   legal        -> "legal m1 m2 ..."  (none once the game is over)
//   transitions  -> one "<move> <sfen after the move> <result of the move>"
//                   line per legal move, then "end"
//   sfen         -> "sfen <current position>"
//   status       -> "status ongoing|win <sente|gote> <reason>|draw <reason>"
//   move <move>  -> "ok <canonical move>" (or "error ...")
//   perft <d>    -> "perft <nodes>"
//   seed <n>     -> "ok"; seeds "go random"
//   go random    -> "bestmove <move>" or "bestmove none"
//   mate <ply> <nodes> -> "mate mate <pv...>", "mate nomate" or
//                         "mate unknown nodes|ply|over" (side to move attacks)
//   display      -> diagram
//   quit
int cmdBatch() {
  Game game(parsePositionArg("startpos"));
  Rng rng(1);
  std::string line;
  while (std::getline(std::cin, line)) {
    std::istringstream in(line);
    std::vector<std::string> tok;
    std::string t;
    while (in >> t) tok.push_back(t);
    if (tok.empty()) continue;
    const std::string& cmd = tok[0];
    if (cmd == "quit") break;
    if (cmd == "options" && tok.size() == 3) {
      Options o;
      if (!parseWinRule(tok[1], o.win) || !parsePromRule(tok[2], o.prom)) {
        std::cout << "error bad options" << std::endl;
        continue;
      }
      setOptions(o);
      std::cout << "ok" << std::endl;
    } else if (cmd == "position") {
      size_t i = 1;
      std::string sfen;
      if (i < tok.size() && tok[i] == "startpos") {
        sfen = kStartSfen;
        ++i;
      } else if (i < tok.size() && tok[i] == "sfen") {
        ++i;
        while (i < tok.size() && tok[i] != "moves") sfen += (sfen.empty() ? "" : " ") + tok[i++];
      } else {
        std::cout << "error expected startpos or sfen" << std::endl;
        continue;
      }
      std::vector<std::string> moves;
      if (i < tok.size() && tok[i] == "moves") moves.assign(tok.begin() + static_cast<long>(i) + 1, tok.end());
      Position p;
      std::string err;
      if (!parseSfen(sfen, p, &err)) {
        std::cout << "error bad sfen: " << err << std::endl;
        continue;
      }
      if (!buildGame(p, moves, game, err)) std::cout << "error " << err << std::endl;
      else std::cout << "ok" << std::endl;
    } else if (cmd == "legal") {
      const std::vector<Move>& legal = game.legalMoves();
      std::cout << "legal" << (legal.empty() ? "" : " ") << joinMoves(legal) << std::endl;
    } else if (cmd == "transitions") {
      std::string s;
      const Position& pos = game.current();
      for (const Move& m : game.legalMoves()) {
        Position next = pos;
        next.apply(m);
        s += moveToString(m) + " " + toSfen3(next) + " " + statusToken(moveStatus(pos, m, next)) + "\n";
      }
      std::cout << s << "end" << std::endl;
    } else if (cmd == "sfen") {
      std::cout << "sfen " << toSfen(game.current()) << std::endl;
    } else if (cmd == "status") {
      std::cout << "status " << statusToken(game.status()) << std::endl;
    } else if (cmd == "move" && tok.size() == 2) {
      Move m;
      if (!parseMove(tok[1], m)) std::cout << "error unparsable move" << std::endl;
      else if (game.status().over()) std::cout << "error game over" << std::endl;
      else if (!game.play(m)) std::cout << "error illegal move" << std::endl;
      else std::cout << "ok " << moveToString(game.moves().back()) << std::endl;
    } else if (cmd == "perft" && tok.size() == 2) {
      std::cout << "perft " << perft(game.current(), std::atoi(tok[1].c_str())) << std::endl;
    } else if (cmd == "seed" && tok.size() == 2) {
      rng = Rng(std::strtoull(tok[1].c_str(), nullptr, 10));
      std::cout << "ok" << std::endl;
    } else if (cmd == "go" && tok.size() == 2 && tok[1] == "random") {
      const std::vector<Move>& legal = game.legalMoves();
      if (legal.empty()) std::cout << "bestmove none" << std::endl;
      else std::cout << "bestmove " << moveToString(legal[rng.below(legal.size())]) << std::endl;
    } else if (cmd == "mate" && tok.size() == 3) {
      MateSolver solver;
      solver.setMaxPly(std::max(1, std::atoi(tok[1].c_str())));
      const MateAnswer ans = solver.solve(game.current(), std::strtoull(tok[2].c_str(), nullptr, 10));
      std::cout << "mate " << mateResultName(ans.result) << (ans.pv.empty() ? "" : " ") << joinMoves(ans.pv)
                << (ans.result == MateResult::kUnknown ? std::string(" ") + unknownReason(game.current(), ans) : "")
                << std::endl;
    } else if (cmd == "display") {
      std::cout << diagram(game.current()) << std::flush;
    } else {
      std::cout << "error unknown command" << std::endl;
    }
  }
  return 0;
}

void usage() {
  std::cerr << "usage:\n"
               "  maka moves  [SFEN|startpos] [moves...] [--by-piece]\n"
               "  maka perft  DEPTH [SFEN|startpos] [moves...] [--divide]\n"
               "  maka show   [SFEN|startpos] [moves...]\n"
               "  maka play   [--seed N] [--games N] [--max-plies N] [--adjudicate on|off] [--sfen SFEN]\n"
               "              [--mate-nodes N] [--mate-ply N] [--avoid-mate 0|win|1|3] [--avoid-nodes N]\n"
               "              [--quiet] [--show]\n"
               "  maka mate   [SFEN|startpos] [moves...] [--ply N] [--nodes N]\n"
               "  maka batch  (line protocol on stdin, see docs/FORMAT.md)\n"
               "options: --win-rule escape|royal  --promotion camp|capture\n";
}

}  // namespace

int main(int argc, char** argv) {
  std::vector<std::string> args;
  Options o;
  for (int i = 1; i < argc; ++i) {
    const std::string a = argv[i];
    if (a == "--win-rule") {
      if (i + 1 >= argc || !parseWinRule(argv[i + 1], o.win)) {
        std::cerr << "--win-rule must be escape or royal\n";
        return 2;
      }
      ++i;
      continue;
    }
    if (a == "--promotion") {
      if (i + 1 >= argc || !parsePromRule(argv[i + 1], o.prom)) {
        std::cerr << "--promotion must be camp or capture\n";
        return 2;
      }
      ++i;
      continue;
    }
    args.push_back(a);
  }
  setOptions(o);
  if (args.empty()) {
    usage();
    return 2;
  }
  const std::string& cmd = args[0];
  if (cmd == "moves") return cmdMoves(args);
  if (cmd == "perft") return cmdPerft(args);
  if (cmd == "show") return cmdShow(args);
  if (cmd == "play") return cmdPlay(args);
  if (cmd == "mate") return cmdMate(args);
  if (cmd == "batch") return cmdBatch();
  usage();
  return 2;
}
