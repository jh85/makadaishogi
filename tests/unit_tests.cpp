// Hand-written rule tests: notation (10.1, 10.2), the initial position, the
// test values of RULES.md section 11 and its 16 rule examples, and one or
// more checks for every movement and turn rule. Every position is also
// checked against the slow generator (tests/slow_movegen.cpp).

#include <algorithm>
#include <cstring>
#include <map>

#include "check.h"
#include "slow_movegen.h"

using namespace maka;
using namespace maka::test;

namespace {

int sq(const std::string& name) {
  int s = -1;
  if (!parseSquare(name, s)) {
    std::printf("bad test square %s\n", name.c_str());
    ++failures;
  }
  return s;
}

Position fromSfen(const std::string& s) {
  Position p;
  std::string err;
  if (!parseSfen(s, p, &err)) {
    std::printf("bad test SFEN (%s): %s\n", err.c_str(), s.c_str());
    ++failures;
  }
  return p;
}

// The legal moves, compared with the slow generator.
std::set<std::string> legal(const Position& p) {
  const std::vector<Move> fast = generateLegal(p);
  const std::vector<Move> slow = slowGenerateLegal(p);
  if (fast != slow) {
    const auto a = moveSet(fast), b = moveSet(slow);
    std::printf("FAIL engine/slow generator differ in %s (%s)\n  engine only: %s\n  slow only: %s\n",
                toSfen(p).c_str(), optionsSummary().c_str(), missing(a, b).c_str(), missing(b, a).c_str());
    ++failures;
  }
  return moveSet(fast);
}

bool has(const std::set<std::string>& s, const std::string& m) { return s.count(m) > 0; }

// The canonical legal move written `text` (with or without `+`).
bool legalMove(const Position& p, const std::string& text, Move& out) {
  Move m;
  return parseMove(text, m) && findLegal(p, m, out);
}

Position after(const Position& p, const std::string& text) {
  Move m;
  if (!legalMove(p, text, m)) {
    std::printf("FAIL %s is not legal in %s\n", text.c_str(), toSfen(p).c_str());
    ++failures;
    return p;
  }
  Position q = p;
  q.apply(m);
  return q;
}

Outcome resultOf(const Position& p, const std::string& text) {
  Move m;
  if (!legalMove(p, text, m)) {
    std::printf("FAIL %s is not legal in %s\n", text.c_str(), toSfen(p).c_str());
    ++failures;
    return Outcome::Ongoing;
  }
  Position q = p;
  q.apply(m);
  return moveResult(p, m, q);
}

// A board with the given ranks (index 0 = rank a) and empty ranks elsewhere.
std::string board(const std::map<int, std::string>& ranks, const std::string& side = "b") {
  std::string s;
  for (int y = 0; y < kRanks; ++y) {
    if (y) s += '/';
    auto it = ranks.find(y);
    s += it == ranks.end() ? "19" : it->second;
  }
  return s + " " + side + " - 1";
}

struct OptionScope {
  Options saved;
  explicit OptionScope(const Options& o) : saved(options()) { setOptions(o); }
  ~OptionScope() { setOptions(saved); }
};

const Options kEscCamp{WinRule::Escape, PromRule::Camp}, kEscCap{WinRule::Escape, PromRule::Capture},
    kRoyCamp{WinRule::Royal, PromRule::Camp}, kRoyCap{WinRule::Royal, PromRule::Capture};

// ---------------------------------------------------------------- 10.1

void testSfen() {
  OptionScope o(kEscCamp);
  Position p;
  CHECK(parseSfen(kStartSfen, p));
  CHECK(toSfen(p) == kStartSfen);
  const std::string b = std::string(kStartSfen).substr(0, std::string(kStartSfen).find(' '));
  // Fields omitted from the right; one or more spaces; outer spaces.
  CHECK(parseSfen(b, p) && p.sideToMove == Sente && p.moveNumber == 1);
  CHECK(parseSfen(b + " w", p) && p.sideToMove == Gote);
  CHECK(parseSfen(b + " w -", p));
  CHECK(parseSfen("  " + b + "   b  -   999999999  ", p) && p.moveNumber == 999999999);
  // Rejections required by 10.1.
  const std::string empty15 = "19/19/19/19/19/19/19/19/19/19/19/19/19/19/19";
  for (const std::string& bad :
       {b + " b - 0", b + " b - 007", b + " b - -3", b + " b - abc", b + " b - 1000000000",
        b + " b - 1 extra", b + " x - 1", b + " b x 1", b + "\tb - 1", b + " b - +1",
        empty15 + "/19 b - 1 x", empty15, empty15 + "/19/19",            // 16 ranks
        empty15 + "/18", empty15 + "/20", empty15 + "/0219", empty15 + "/019", empty15 + "/18a",
        empty15 + "/18Pa", empty15 + "/18XX", empty15 + "/18+LI", empty15 + "/18+FK",
        empty15 + "/18+HM", empty15 + "/18+CA", empty15 + "/18++GB", empty15 + "/18+L",
        empty15 + "/18+Ds", empty15 + "/18ds+", empty15 + "/9+0", empty15 + "/0",
        empty15 + "/10PA9", empty15 + "/09PA9", empty15 + "/01PA17", std::string("")}) {
    std::string err;
    if (parseSfen(bad, p, &err)) {
      std::printf("FAIL SFEN accepted: \"%s\"\n", bad.c_str());
      ++failures;
    }
    ++checks;
  }
  // Accepted: immobile pieces, any number of a kind, no king, unpromoted
  // pieces in the enemy camp, +DS and +DV in numbers.
  CHECK(parseSfen("PAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPA/" + empty15.substr(3) + "/19 b - 1", p));
  CHECK(parseSfen(empty15 + "/+DS+DS+DS+dv+dv14", p));
  CHECK(parseSfen("KN18/" + empty15, p));
  {
    OptionScope c(kEscCap);
    CHECK(parseSfen(empty15 + "/18+HM", p) && parseSfen(empty15 + "/18+ca", p));
    CHECK(!parseSfen(empty15 + "/18+LI", p) && !parseSfen(empty15 + "/18+LD", p));
  }
}

// ---------------------------------------------------------------- 10.2

void testMoveText() {
  OptionScope o(kEscCamp);
  Move m;
  CHECK(parseMove("10k10j", m) && m.from == sq("10k") && m.to == sq("10j") && m.ncap == 0 && !m.promote);
  CHECK(parseMove("10n10m11l10n", m) && m.ncap == 2 && m.caps[0] == sq("10m") && m.caps[1] == sq("11l"));
  CHECK(parseMove("14g14f+", m) && m.promote);
  for (const char* bad : {"010k10j", "10K10j", "10k", "10k10j++", "10k1", "0a1a", "20a1a", "10q10p",
                          "1a2a3a4a5a6a", "+10k10j", "10k 10j", ""})
    CHECK(!parseMove(bad, m));
  // Every legal move in its canonical form, with or without `+`; the `+`
  // is ignored even when not due.
  const Position start = fromSfen(kStartSfen);
  for (const Move& lm : generateLegal(start)) {
    Move c;
    Move plain = lm;
    plain.promote = false;
    CHECK(parseMove(moveToString(plain), m) && findLegal(start, m, c) && c == lm);
    plain.promote = true;
    CHECK(parseMove(moveToString(plain), m) && findLegal(start, m, c) && c == lm);
  }
  CHECK(!legalMove(start, "10k10i", m));  // a pawn steps one square
  CHECK(!legalMove(start, "10f10g", m));  // Gote's pawn: not Sente's move
}

// ---------------------------------------------------------------- 11.1

void testInitial() {
  for (const Options& opt : allOptions()) {
    OptionScope o(opt);
    const Position p = fromSfen(kStartSfen);
    int total = 0, per[2] = {0, 0};
    std::map<int, int> kinds[2];
    for (int s = 0; s < kSquares; ++s)
      if (p.board[s]) {
        ++total;
        ++per[colorOf(p.board[s])];
        ++kinds[colorOf(p.board[s])][kindOf(p.board[s])];
      }
    CHECK(total == 192 && per[0] == 96 && per[1] == 96);
    CHECK(kinds[0].size() == 50 && kinds[1].size() == 50);
    static const std::map<std::string, int> counts = {
        {"PA", 19}, {"DV", 1}, {"KI", 1}, {"DS", 1}, {"DE", 1}, {"CL", 1}, {"RD", 1}, {"CC", 1}, {"OM", 1},
        {"LC", 1},  {"RH", 1}, {"HM", 1}, {"CA", 1}, {"FK", 1}, {"LI", 1}, {"LD", 1}, {"KR", 1}, {"PH", 1},
        {"GU", 1},  {"WR", 1}, {"BD", 1}, {"SD", 1}};
    for (int k = 0; k < kUnpromotedKinds; ++k) {
      auto it = counts.find(info(static_cast<Kind>(k)).code);
      const int want = it == counts.end() ? 2 : it->second;
      CHECK(kinds[0][k] == want && kinds[1][k] == want);
    }
    CHECK(p.flipped().board == p.board);  // symmetric under 180 degrees
    // 79 legal moves, for Gote too; none captures or promotes.
    const std::set<std::string> moves = legal(p);
    CHECK(moves.size() == 79);
    Position g = p;
    g.sideToMove = Gote;
    CHECK(legal(g).size() == 79);
    for (const Move& m : generateLegal(p)) CHECK(m.ncap == 0 && !p.board[m.to] && !m.promote);
    // Breakdown by kind.
    std::map<std::string, int> by;
    for (const Move& m : generateLegal(p)) ++by[info(p.board[m.from]).code];
    const std::map<std::string, int> want = {
        {"PA", 17}, {"AB", 8}, {"GB", 6}, {"DH", 6}, {"EW", 6}, {"ST", 4}, {"IR", 4}, {"LD", 3},
        {"CC", 3},  {"DN", 2}, {"BD", 2}, {"GU", 2}, {"OR", 2}, {"BB", 2}, {"RC", 2}, {"FL", 2},
        {"EA", 2},  {"CO", 2}, {"WR", 1}, {"KR", 1}, {"CL", 1}, {"RD", 1}};
    CHECK(by == want);
    CHECK(has(moves, "10m10j") && has(moves, "10m13j") && has(moves, "10m7j"));
    // Pawns not protected by a friendly piece (9.4: an ordinary enemy piece
    // put in the pawn's place could not be recaptured).
    std::set<std::string> unprotected;
    for (int s = 0; s < kSquares; ++s) {
      const Piece q = p.board[s];
      if (!q || kindOf(q) != Pawn) continue;
      Position t = p;
      t.board[s] = makePiece(Gold, ~colorOf(q));
      if (!canCapture(t, colorOf(q), s)) unprotected.insert(squareName(s));
      CHECK(canCapture(t, colorOf(q), s) == slowCanCapture(t, colorOf(q), s));
    }
    CHECK(unprotected == std::set<std::string>({"16k", "4k", "16f", "4f"}));
    // Opposing capricorns, bishops, flying dragons on opposite colours.
    for (Kind k : {Capricorn, Bishop, FlyingDragon}) {
      std::set<int> col[2];
      for (int s = 0; s < kSquares; ++s)
        if (p.board[s] && kindOf(p.board[s]) == k) col[colorOf(p.board[s])].insert((sqX(s) + sqY(s)) % 2);
      CHECK(col[0].size() == 1 && col[1].size() == 1 && *col[0].begin() != *col[1].begin());
    }
  }
}

// The fastest win (11.1).
void testLine() {
  for (const Options& opt : allOptions()) {
    OptionScope o(opt);
    Position p = fromSfen(kStartSfen);
    for (const char* m : {"9k9j", "19f19g", "10l4f", "19g19h"}) p = after(p, m);
    CHECK(!canCapture(p, Gote, sq("4f")));
    CHECK(!slowCanCapture(p, Gote, sq("4f")));
    const std::set<std::string> moves = legal(p);
    for (const char* m : {"4f4g", "4f4h", "4f4i", "4f4j", "4f7i", "4f8j", "4f9k", "4f10l", "4f2h", "4f1i"})
      CHECK(has(moves, m) && resultOf(p, m) == (royalRule() ? Outcome::Ongoing : Outcome::SenteWins));
    for (const char* m : {"4f5g", "4f6h", "4f3g"}) CHECK(has(moves, m) && resultOf(p, m) == Outcome::Ongoing);
    int wins = 0;
    for (const Move& m : generateLegal(p)) {
      Position q = p;
      q.apply(m);
      wins += moveResult(p, m, q) != Outcome::Ongoing;
    }
    CHECK(wins == (royalRule() ? 0 : 10));
  }
}

// Can a move of this list end the game? Only an escape candidate or a
// capture of a royal piece can (9.1, 9.2); the others are skipped.
uint64_t endingMoves(const Position& pos, int depth) {
  const std::vector<Move> moves = legalIn(pos);
  uint64_t n = 0;
  for (const Move& m : moves) {
    const Piece q = pos.board[m.from];
    const Color c = colorOf(q);
    bool candidate;
    if (royalRule()) {
      int caps[4];
      const int k = capturedSquares(pos, m, caps);
      candidate = false;
      for (int i = 0; i < k; ++i) candidate |= info(pos.board[caps[i]]).royal;
    } else {
      candidate = deciding(q) && inCamp(m.from, c) && !inCamp(m.to, c);
    }
    if (!candidate && depth == 1) continue;
    Position next = pos;
    next.apply(m);
    if (moveResult(pos, m, next) != Outcome::Ongoing) {
      ++n;
      continue;
    }
    if (depth > 1) n += endingMoves(next, depth - 1);
  }
  return n;
}

void testPerft() {
  for (const Options& opt : allOptions()) {
    OptionScope o(opt);
    const Position p = fromSfen(kStartSfen);
    CHECK(perft(p, 1) == 79);
    CHECK(perft(p, 2) == 6241);
    CHECK(perft(p, 3) == 510894);
    CHECK(perft(p, 4) == 41823861);
    // No game from the initial position ends within four plies, so no side
    // wins in fewer than three of its own moves (11.1).
    CHECK(endingMoves(p, 4) == 0);
  }
  // Example 12: 151, 55, 8285; 95 escapes and 10f1a end the game.
  OptionScope o(kEscCamp);
  const Position e12 = fromSfen("18pa/19/19/19/19/9CA9/19/19/19/19/19/19/19/19/19/19 b - 1");
  CHECK(perft(e12, 1) == 151);
  CHECK(perft(e12, 2) == 55);
  CHECK(perft(e12, 3) == 8285);
  int escapes = 0, others = 0;
  for (const Move& m : generateLegal(e12)) {
    Position q = e12;
    q.apply(m);
    if (moveResult(e12, m, q) != Outcome::Ongoing) ++escapes;
    else if (!hasLegalMove(q)) ++others;
  }
  CHECK(escapes == 95 && others == 1);
  CHECK(!hasLegalMove(after(e12, "10f1a")));
}

// ---------------------------------------------------------------- 11.2

void testIguiCounts() {
  OptionScope o(kEscCamp);
  {
    std::map<int, std::string> r;
    Position p = fromSfen(board({}));
    const int lion = sq("10h");
    p.board[lion] = makePiece(Lion, Sente);
    for (int t = 0; t < kSquares; ++t)
      if (t != lion && dist(t, lion) <= 2) p.board[t] = makePiece(Pawn, Gote);
    legal(p);
    int singles = 0, pairs = 0;
    for (const Move& m : generateLegal(p))
      if (m.isIgui()) (m.ncap == 1 ? singles : pairs) += 1;
    CHECK(singles == 24 && pairs == 44);
    int ordered = 0, both = 0;
    for (int a = 0; a < kSquares; ++a)
      for (int b = 0; b < kSquares; ++b)
        if (dist(lion, a) == 1 && dist(a, b) == 1 && b != lion) {
          ++ordered;
          both += dist(lion, b) == 1;
        }
    CHECK(ordered == 56 && both == 24);  // 12 unordered pairs, counted in both orders
  }
  {
    Position p = fromSfen(board({}));
    const int dog = sq("10h");
    p.board[dog] = makePiece(LionDog, Sente);
    for (int t = 0; t < kSquares; ++t) {
      const int dx = std::abs(sqX(t) - sqX(dog)), dy = std::abs(sqY(t) - sqY(dog));
      if (t != dog && dist(t, dog) <= 3 && (dx == 0 || dy == 0 || dx == dy)) p.board[t] = makePiece(Pawn, Gote);
    }
    legal(p);
    int igui = 0;
    for (const Move& m : generateLegal(p)) igui += m.isIgui();
    CHECK(igui == 56);
  }
}

// ---------------------------------------------------------------- 11.3

void testExamples() {
  OptionScope o(kEscCamp);
  // 1
  {
    const Position p = fromSfen("19/19/19/19/19/19/19/9LIpaLD7/19/19/19/19/19/19/19/19 b - 1");
    const auto m = legal(p);
    CHECK(has(m, "10h9h10h") && has(m, "8h9h8h"));
    CHECK(after(p, "10h9h10h").board == after(p, "8h9h8h").board);
  }
  // 2
  {
    const Position p = fromSfen("19/19/19/19/19/19/19/9+DSgb8/19/19/19/19/19/19/19/19 b - 1");
    const auto m = legal(p);
    CHECK(has(m, "10h9h10h") && !has(m, "10h9h"));
  }
  // 3
  {
    const Position p = fromSfen("19/19/19/19/19/19/19/9+ds9/9+ds9/9LD9/19/19/19/19/19/19 b - 1");
    const auto m = legal(p);
    CHECK(has(m, "10j10i10h10j+"));
    const Position q = after(p, "10j10i10h10j");
    int spirits = 0;
    for (Piece x : q.board) spirits += x && kindOf(x) == PromDarkSpirit;
    CHECK(spirits == 1 && q.board[sq("10j")] == makePiece(PromDarkSpirit, Sente));
  }
  // 4
  {
    const Position p = fromSfen("19/19/19/19/19/19/9dsdv8/9LI9/19/19/19/19/19/19/19/19 b - 1");
    const auto m = legal(p);
    CHECK(has(m, "10h10g9g10h+") && has(m, "10h9g10g10h+"));
    CHECK(after(p, "10h10g9g10h").board[sq("10h")] == makePiece(PromDeva, Sente));
    CHECK(after(p, "10h9g10g10h").board[sq("10h")] == makePiece(PromDarkSpirit, Sente));
  }
  // 5
  {
    const Position p = fromSfen("19/19/19/19/19/19/9papa8/9LI9/19/19/19/19/19/19/19/19 b - 1");
    const auto m = legal(p);
    Move x;
    CHECK(has(m, "10h10g9g10h") && !has(m, "10h9g10g10h") && !legalMove(p, "10h9g10g10h", x));
  }
  // 6
  {
    const Position p = fromSfen("19/19/19/19/19/19/9pa9/8paLI9/19/19/19/19/19/19/19/19 b - 1");
    const auto m = legal(p);
    CHECK(has(m, "10h10g11h10h") && !has(m, "10h11h10g10h"));
  }
  // 7
  {
    const Position p = fromSfen("19/19/19/19/19/10pa8/10gb8/10pa8/10GU8/19/19/19/19/19/19/19 b - 1");
    std::set<std::string> to9f;
    for (const std::string& m : legal(p))
      if (m.size() >= 2 && m.compare(m.size() - 2, 2, "9f") == 0) to9f.insert(m);
    CHECK(to9f == std::set<std::string>({"9i9f", "9i9h9f", "9i9g9f", "9i9h9g9f"}));
  }
  // 8
  {
    const Position p = fromSfen("19/19/19/19/19/10gb8/19/10pa8/10GU8/19/19/19/19/19/19/19 b - 1");
    for (const Move& m : generateLegal(p)) CHECK(m.to != sq("9f"));
    legal(p);
  }
  // 9
  {
    const Position p = fromSfen("19/19/19/19/19/10pa8/19/10ds8/10GU8/19/19/19/19/19/19/19 b - 1");
    const auto m = legal(p);
    CHECK(has(m, "9i9h9f+") && has(m, "9i9f"));
    CHECK(after(p, "9i9h9f").board[sq("9f")] == makePiece(PromDarkSpirit, Sente));
    CHECK(after(p, "9i9f").board[sq("9f")] == makePiece(Guardian, Sente));
  }
  // 10
  {
    const Position p = fromSfen("19/19/19/19/19/19/19/9gb9/9LI9/19/19/19/19/19/19/19 b - 1");
    const auto m = legal(p);
    CHECK(has(m, "10i10g") && has(m, "10i10h10i"));
    for (const Move& x : generateLegal(p)) {
      int caps[4];
      const int n = capturedSquares(p, x, caps);
      if (!x.isIgui())
        for (int i = 0; i < n; ++i) CHECK(caps[i] != sq("10h"));
    }
    CHECK(after(p, "10i10g").board[sq("10h")] == makePiece(GoBetween, Gote));
  }
  // 11
  {
    const std::string e11 = "18ki/19/19/19/19/19/9dv9/9ds9/19/19/19/19/19/19/19/9+KI9 b - 1";
    for (const Options& opt : allOptions()) {
      OptionScope s(opt);
      const auto m = legal(fromSfen(e11));
      CHECK(has(m, "10p10h+") == !royalRule());
      CHECK(!has(m, "10p10h"));
    }
  }
  // 12
  {
    const Position p = fromSfen("18pa/19/19/19/19/9CA9/19/19/19/19/19/19/19/19/19/19 b - 1");
    legal(p);
    CHECK(resultOf(p, "10f11g") == Outcome::SenteWins);
    CHECK(resultOf(p, "10f12f") == Outcome::Ongoing);
  }
  // 9.1 with 9.4: the escaped piece may be captured by an emperor (whose
  // capture is safe), so no exit wins; with a protector on 10g the
  // emperor's capture is not safe; with a king instead of an emperor every
  // exit wins. A free king that converts on its way out no longer decides.
  {
    const Position e = fromSfen(board({{5, "9FK9"}, {15, "18+ki"}}));
    legal(e);
    CHECK(resultOf(e, "10f10g") == Outcome::Ongoing && resultOf(e, "10f10p") == Outcome::Ongoing);
    const Position g = fromSfen(board({{5, "9FK9"}, {7, "9GO9"}, {15, "18+ki"}}));
    CHECK(resultOf(g, "10f10g") == Outcome::SenteWins && resultOf(g, "10f13i") == Outcome::Ongoing);
    const Position k = fromSfen(board({{5, "9FK9"}, {15, "18ki"}}));
    CHECK(resultOf(k, "10f10g") == Outcome::SenteWins);
    const Position l = fromSfen(board({{5, "9FK9"}, {6, "9ds9"}, {15, "18ki"}}));
    legal(l);
    CHECK(resultOf(l, "10f10g") == Outcome::Ongoing && resultOf(l, "10f12h") == Outcome::SenteWins);
    CHECK(after(l, "10f10g").board[sq("10g")] == makePiece(PromDarkSpirit, Sente));
  }
  // 13
  {
    const Position p = fromSfen("18pa/19/9HM9/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1");
    legal(p);
    CHECK(resultOf(p, "10c12h") == Outcome::SenteWins);
    CHECK(resultOf(p, "10c12a") == Outcome::Ongoing);
  }
  // 15
  for (const char* s : {"LC18/19/19/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1",
                        "18RH/19/19/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1"})
    for (const Options& opt : allOptions()) {
      OptionScope sc(opt);
      const Position p = fromSfen(s);
      CHECK(legal(p).empty() && !hasLegalMove(p));
    }
  // 16
  {
    const std::string e16 = "18ki/19/19/19/19/19/9dv9/9ds9/19/9+KI9/19/19/19/19/19/9ro9 b - 1";
    for (const Options& opt : allOptions()) {
      OptionScope s(opt);
      const auto m = legal(fromSfen(e16));
      CHECK(!has(m, "10j10i") && !has(m, "10j10h") && !has(m, "10j10h+"));
      CHECK(has(m, "10j10g+") == !royalRule());
    }
  }
}

// ---------------------------------------------------------------- rules

// 8.3: exactly the listed pieces have no move on an empty board.
void testImmobile() {
  for (const Options& opt : allOptions()) {
    OptionScope o(opt);
    for (int k = 0; k < KindCount; ++k) {
      if (!validKind(static_cast<Kind>(k))) continue;
      for (Color c : {Sente, Gote})
        for (int s = 0; s < kSquares; ++s) {
          Position p;
          p.board[s] = makePiece(static_cast<Kind>(k), c);
          p.sideToMove = c;
          const int rs = c == Sente ? s : flipSquare(s);  // the square in Sente's view
          const std::string code = info(static_cast<Kind>(k)).code;
          bool immobile = false;
          if (code == "PA" || code == "LA" || code == "ST" || code == "IR" || code == "+ST" || code == "+IR")
            immobile = sqY(rs) == 0;
          if (code == "KN") immobile = sqY(rs) <= 1;
          if (code == "LC") immobile = rs == sq("19a");
          if (code == "RH") immobile = rs == sq("1a");
          if (hasLegalMove(p) == immobile) {
            std::printf("FAIL immobile %s on %s (%s)\n", pieceCode(p.board[s]).c_str(), squareName(s).c_str(),
                        optionsSummary().c_str());
            ++failures;
          }
          ++checks;
        }
    }
  }
}

void testPromotion() {
  {
    OptionScope o(kEscCamp);
    // Enter-type: promotes on a move that ends in the camp; exit-type: on a
    // move that starts in the camp and ends outside; capture irrelevant.
    Position p = fromSfen(board({{6, "9PA9"}, {5, "8RO10"}, {8, "9GU9"}, {9, "9KN9"}}));
    auto m = legal(p);
    CHECK(has(m, "10g10f+") && has(m, "11f11g+") && has(m, "11f11a") && has(m, "11f12f"));
    CHECK(has(m, "10i10l") && has(m, "10j12h") && has(m, "10j8h"));  // GU odori back over KN; KN
    p = fromSfen(board({{3, "9KN9"}}));
    m = legal(p);
    CHECK(has(m, "10d12b+") && has(m, "10d8b+"));
    // Unpromoted enter-type piece in the camp from a set-up: promotes on any
    // move that ends inside (8.1 and B.2).
    p = fromSfen(board({{2, "9GO9"}}));
    m = legal(p);
    CHECK(has(m, "10c10b+") && has(m, "10c10d+") && !has(m, "10c10d"));
    // Hook mover, capricorn, lion never promote under camp.
    p = fromSfen(board({{6, "9HM9"}, {7, "9CA9"}}));
    for (const Move& x : generateLegal(p)) CHECK(!x.promote);
  }
  {
    OptionScope o(kEscCap);
    Position p = fromSfen(board({{6, "9PA9"}, {5, "9pa9"}, {8, "9HM9"}, {10, "9fk9"}, {12, "9LI9"}, {11, "9pa9"}}));
    const auto m = legal(p);
    CHECK(has(m, "10g10f+") && has(m, "10i10k+") && has(m, "10i10j"));
    CHECK(has(m, "10m10l10m"));  // lion igui never promotes
    p = fromSfen(board({{6, "9GU9"}, {5, "9pa9"}}));
    const auto g = legal(p);
    CHECK(has(g, "10g10f10d+") && has(g, "10g10d"));  // odori capture of a jumped piece promotes
  }
}

void testConversion() {
  // Conversion takes precedence; the last captured spirit decides; under
  // royal the king, emperor, prince and drunk elephant are exempt.
  for (const Options& opt : allOptions()) {
    OptionScope o(opt);
    const Position p = fromSfen(board({{9, "9ds9"}, {10, "9KI9"}, {6, "9dv9"}, {7, "9DE9"}}));
    const auto m = legal(p);
    if (royalRule()) {
      // Exempt: the ordinary promotion rule applies (8.2 under capture; under
      // camp neither 10j nor 10g is in the enemy camp).
      const bool c = captureRule();
      CHECK(has(m, c ? "10k10j+" : "10k10j") &&
            after(p, "10k10j").board[sq("10j")] == makePiece(c ? PromKing : King, Sente));
      CHECK(has(m, c ? "10h10g+" : "10h10g") &&
            after(p, "10h10g").board[sq("10g")] == makePiece(c ? PromDrunkElephant : DrunkElephant, Sente));
    } else {
      CHECK(has(m, "10k10j+") && after(p, "10k10j").board[sq("10j")] == makePiece(PromDarkSpirit, Sente));
      CHECK(has(m, "10h10g+") && after(p, "10h10g").board[sq("10g")] == makePiece(PromDeva, Sente));
    }
  }
  OptionScope o(kEscCamp);
  // A spirit piece cannot capture a spirit piece in any way, and leaps over
  // it with its lion move.
  const Position p = fromSfen(board({{7, "8ds+DS+dv8"}, {6, "10dv8"}, {8, "10gb8"}}));
  const auto m = legal(p);
  for (const std::string& x : m) CHECK(x.find("11h") == std::string::npos || x.rfind("10h11h", 0) != 0);
  CHECK(!has(m, "10h11h10h") && !has(m, "10h9h10h") && !has(m, "10h9g10h") && !has(m, "10h11h"));
  CHECK(has(m, "10h12h") && has(m, "10h8h") && has(m, "10h9i10h"));  // leap; igui of a go-between
}

void testOdoriAndGoBetween() {
  OptionScope o(kEscCamp);
  // Friendly pieces are jumped; the landing square may not hold a friendly
  // piece or an enemy go-between; an enemy go-between on an intermediate
  // square may be captured.
  const Position p = fromSfen(board({{8, "9KN9"}, {7, "8PA10"}, {6, "7gb11"}, {10, "9VO9"}, {9, "9PA9"}}));
  const auto m = legal(p);
  CHECK(!has(m, "10i12g") && has(m, "10i8g"));
  CHECK(!has(m, "10k10i"));  // the violent ox would land on its own knight
  CHECK(has(m, "10k10m") && has(m, "10k12k") && has(m, "10k8k"));
  const Position q = fromSfen(board({{8, "9KN9"}, {7, "10gb8"}, {6, "19"}}));
  CHECK(has(legal(q), "10i9h8g") && has(legal(q), "10i8g"));
  // Hook move: two legs, the second perpendicular; a capture ends the move;
  // the same final square by two routes is one move.
  const Position h = fromSfen(board({{5, "9pa9"}, {8, "9HM2pa6"}}));
  const auto hm = legal(h);
  CHECK(has(hm, "10i10f") && !has(hm, "10i10e") && has(hm, "10i7i") && !has(hm, "10i6i"));
  CHECK(has(hm, "10i11h") && has(hm, "10i8a") && !has(hm, "10i1a"));  // 1a needs three legs
}

// Emperor (7.3): any other square that the opponent, after the move, cannot
// capture with a piece other than an emperor; the enemy emperor ignored.
void testEmperor() {
  OptionScope o(kEscCamp);
  const Position p = fromSfen(board({{0, "19"}, {3, "9+ki9"}, {12, "9+KI9"}, {14, "4ro14"}}));
  const auto m = legal(p);
  CHECK(has(m, "10m1a") && !has(m, "10m15a") && !has(m, "10m15m"));
  CHECK(has(m, "10m10e") && has(m, "10m10d"));  // the enemy emperor's attack is ignored
  for (const Options& opt : allOptions()) {
    OptionScope s(opt);
    legal(p);
  }
}

// "Can capture" (9.4) against the slow definition on the example positions.
void testCanCapture() {
  for (const Options& opt : allOptions()) {
    OptionScope o(opt);
    for (const char* s :
         {"18ki/19/19/19/19/19/9dv9/9ds9/19/9+KI9/19/19/19/19/19/9ro9 b - 1",
          "18ki/19/19/19/19/19/9dv9/9ds9/19/19/19/19/19/19/19/9+KI9 b - 1",
          "19/19/19/19/19/10pa8/10gb8/10pa8/10GU8/19/19/19/19/19/19/19 b - 1", kStartSfen}) {
      const Position p = fromSfen(s);
      for (int d = 0; d < kSquares; ++d)
        for (Color x : {Sente, Gote}) {
          if (!p.board[d] || colorOf(p.board[d]) == x) continue;
          CHECK(canCapture(p, x, d) == slowCanCapture(p, x, d));
        }
    }
  }
}

}  // namespace

int main() {
  testSfen();
  testMoveText();
  testInitial();
  testLine();
  testIguiCounts();
  testExamples();
  testImmobile();
  testPromotion();
  testConversion();
  testOdoriAndGoBetween();
  testEmperor();
  testCanCapture();
  testPerft();
  return finish("unit_tests");
}
