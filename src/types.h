// Maka dai shogi (摩訶大将棋, 19x16) core types, rule options and the piece
// table. The rules are those of docs/RULES.md (normative); section numbers
// in comments refer to it.
//
// Board coordinates (the convention of ../tenjikushogi, on 19x16):
//   square index = y * 19 + x
//   x = file index   (file 1 -> 0 ... file 19 -> 18); file 1 is on Sente's
//                    right
//   y = rank index   (rank a -> 0 ... rank p -> 15); rank a is Gote's back
//                    rank (the top of the diagram)
// A square is written <file number><rank letter>, e.g. Sente's king starts
// on 10p and Gote's on 10a.
//
// Movement vectors are written from Sente's point of view: dy = -1 is
// forward (towards rank a), dx = +1 is Sente's left (towards file 19).
// Gote's vectors are the point reflection (dx, dy) -> (-dx, -dy).

#pragma once

#include <array>
#include <cstdint>
#include <string>
#include <vector>

namespace maka {

enum Color : uint8_t { Sente = 0, Gote = 1 };
inline Color operator~(Color c) { return c == Sente ? Gote : Sente; }

// ---- Rule options (section 1) ----
// Process-wide, like the rule switches of ../tenjikushogi: set once at
// startup (the --win-rule / --promotion options of every binary).
enum class WinRule : uint8_t { Escape = 0, Royal = 1 };
enum class PromRule : uint8_t { Camp = 0, Capture = 1 };
struct Options {
  WinRule win = WinRule::Escape;
  PromRule prom = PromRule::Camp;
};
extern Options gOptions;
inline const Options& options() { return gOptions; }
inline void setOptions(const Options& o) { gOptions = o; }
inline bool royalRule() { return gOptions.win == WinRule::Royal; }
inline bool captureRule() { return gOptions.prom == PromRule::Capture; }
bool parseWinRule(const std::string& s, WinRule& out);    // escape|royal
bool parsePromRule(const std::string& s, PromRule& out);  // camp|capture
std::string optionsSummary();                              // "win_rule=escape promotion=camp"
// The four combinations, in the order escape/camp, escape/capture,
// royal/camp, royal/capture.
const std::array<Options, 4>& allOptions();
std::string optionsName(const Options& o);  // "escape/camp"

// ---- Piece kinds (section 3) ----
// 0..49 are the 50 unpromoted kinds in the order of table 3.2, 50..94 the
// 45 promoted kinds in the same order of origin. A promoted kind keeps the
// code of its origin (+RO moves as a gold general but is not GO). A
// converted piece (7.2) is PromDarkSpirit (+DS) or PromDeva (+DV).
enum Kind : uint8_t {
  Pawn = 0, GoBetween, Earth, Stone, Tile, Iron, Copper, Silver, Gold, Deva, King,
  DarkSpirit, DrunkElephant, BlindTiger, Leopard, Serpent, Reclining, Cock,
  OldMonkey, CatSword, EvilWolf, BlindBear, AngryBoar, OldRat,
  Lance, ReverseChariot, Rook, Bishop, VerticalMover, SideMover, SideFlier,
  LeftChariot, RightChariot, HookMover, Capricorn, DragonHorse, DragonKing,
  FreeKing,
  Lion, LionDog, Kirin, Phoenix, Guardian, Wrestler, BuddhistDevil, SheDevil,
  ViolentOx, FlyingDragon, Knight, Donkey,
  // promoted kinds: "+" and the origin's code in SFEN
  PromPawn, PromGoBetween, PromEarth, PromStone, PromTile, PromIron, PromCopper,
  PromSilver, PromGold, PromDeva, PromKing, PromDarkSpirit, PromDrunkElephant,
  PromBlindTiger, PromLeopard, PromSerpent, PromReclining, PromCock,
  PromOldMonkey, PromCatSword, PromEvilWolf, PromBlindBear, PromAngryBoar,
  PromOldRat,
  PromLance, PromReverseChariot, PromRook, PromBishop, PromVerticalMover,
  PromSideMover, PromSideFlier, PromLeftChariot, PromRightChariot,
  PromHookMover, PromCapricorn,
  PromKirin, PromPhoenix, PromGuardian, PromWrestler, PromBuddhistDevil,
  PromSheDevil, PromViolentOx, PromFlyingDragon, PromKnight, PromDonkey,
  KindCount
};
constexpr int kUnpromotedKinds = 50;

constexpr int kFiles = 19;
constexpr int kRanks = 16;
constexpr int kSquares = kFiles * kRanks;  // 304
constexpr int kNoSquare = -1;
constexpr int kCampRanks = 6;

inline int sqX(int sq) { return sq % kFiles; }
inline int sqY(int sq) { return sq / kFiles; }
inline int makeSq(int x, int y) { return y * kFiles + x; }
inline bool onBoard(int x, int y) { return 0 <= x && x < kFiles && 0 <= y && y < kRanks; }
// Chebyshev distance (section 2).
inline int dist(int a, int b) {
  int dx = sqX(a) - sqX(b);
  if (dx < 0) dx = -dx;
  int dy = sqY(a) - sqY(b);
  if (dy < 0) dy = -dy;
  return dx > dy ? dx : dy;
}
// The enemy camp of side c (section 2): ranks a-f for Sente, k-p for Gote.
inline bool inCamp(int sq, Color c) {
  return c == Sente ? sqY(sq) < kCampRanks : sqY(sq) >= kRanks - kCampRanks;
}
// SFEN board order (10.3): rank a to p, then file 19 to 1.
inline int sfenKey(int sq) { return sqY(sq) * kFiles + (kFiles - 1 - sqX(sq)); }

// Piece id stored on the board: 0 = empty, otherwise (kind << 1 | color) + 1.
using Piece = uint8_t;
constexpr int kPieceIds = 2 * KindCount + 1;
inline Piece makePiece(Kind k, Color c) {
  return static_cast<Piece>(((static_cast<int>(k) << 1) | c) + 1);
}
inline Kind kindOf(Piece p) { return static_cast<Kind>((p - 1) >> 1); }
inline Color colorOf(Piece p) { return static_cast<Color>((p - 1) & 1); }

struct Dir {
  int8_t dx, dy;
};

// Movement of a kind (sections 3.2, 3.3, 4, 6, 7). A piece chooses exactly
// one of its movements per turn (section 4); the generator emits the
// union, each written form once (10.3).
struct Movement {
  std::vector<Dir> steps;   // step
  std::vector<Dir> slides;  // slide
  std::vector<Dir> odori;   // odoriN in these directions
  int odoriN = 0;           // 2 or 3
  bool lion = false;        // lion move and lion igui (6.1, 6.3)
  bool lionDog = false;     // lion-dog move and lion-dog igui (6.2, 6.3)
  int hook = 0;             // hook move (7.1): 1 orthogonal, 2 diagonal
  bool emperor = false;     // emperor move (7.3)
};

enum class Timing : uint8_t { Enter, Exit, Never };  // camp timing, 8.1

struct KindInfo {
  std::string code;   // SFEN code without colour, e.g. "KN", "+DS"
  std::string name;   // English name (promoted: the name of the promoted piece)
  std::string kanji;
  Movement move;
  int promotesTo = -1;  // promoted kind (whether it may promote depends on the option)
  int base = -1;        // the unpromoted kind (itself for unpromoted kinds)
  bool promoted = false;
  Timing timing = Timing::Never;  // 8.1, for unpromoted kinds
  bool spirit = false;    // DS, DV, +DS, +DV (7.2)
  int group = -1;         // spirit group: DarkSpirit or Deva (7.2)
  bool royal = false;     // KI, +KI, +DE (9.2)
  bool exempt = false;    // KI, +KI, DE, +DE: no conversion under royal (7.2)
  bool goBetween = false; // unpromoted go-between (7.4)
};

const std::array<KindInfo, KindCount>& kindTable();
inline const KindInfo& info(Kind k) { return kindTable()[k]; }
inline const KindInfo& info(Piece p) { return kindTable()[kindOf(p)]; }

// Can an unpromoted kind promote under the current option (3.1, 8)?
// HM and CA only with promotion = capture; FK, DK, DH, LI, LD never.
bool canPromote(Kind k);
// A piece that may stand on the board under the current option (10.1).
bool validKind(Kind k);
// A deciding piece (9.1): an unpromoted piece of a kind that never promotes
// under the current option.
inline bool deciding(Piece p) { return p && !info(p).promoted && !canPromote(kindOf(p)); }

// A move in the written form of section 10.2: the start square, the
// squares of the pieces captured without displacement in order of capture
// (odori intermediates, igui), and the final square (= from for igui).
// `promote` is the `+` of 10.2: the moving piece changes kind (promotion
// or conversion). It is not part of the move's identity (10.3); within a
// list of legal moves it is determined by the identity.
struct Move {
  int16_t from = kNoSquare;
  int16_t to = kNoSquare;
  int16_t caps[3] = {kNoSquare, kNoSquare, kNoSquare};
  uint8_t ncap = 0;
  bool promote = false;

  bool sameIdentity(const Move& o) const {
    if (from != o.from || to != o.to || ncap != o.ncap) return false;
    for (int i = 0; i < ncap; ++i)
      if (caps[i] != o.caps[i]) return false;
    return true;
  }
  bool operator==(const Move& o) const { return sameIdentity(o) && promote == o.promote; }
  bool operator!=(const Move& o) const { return !(*this == o); }
  // Order by identity, then by the flag.
  bool operator<(const Move& o) const {
    if (from != o.from) return from < o.from;
    if (to != o.to) return to < o.to;
    if (ncap != o.ncap) return ncap < o.ncap;
    for (int i = 0; i < ncap; ++i)
      if (caps[i] != o.caps[i]) return caps[i] < o.caps[i];
    return promote < o.promote;
  }
  bool isIgui() const { return to == from; }
};

// Splitmix64; reproducible on every platform.
class Rng {
 public:
  explicit Rng(uint64_t seed) : s_(seed) {}
  uint64_t next() {
    s_ += 0x9e3779b97f4a7c15ULL;
    uint64_t z = s_;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
    z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
    return z ^ (z >> 31);
  }
  // Uniform integer in [0, n), n > 0.
  uint64_t below(uint64_t n) {
    const uint64_t limit = UINT64_MAX - UINT64_MAX % n;
    uint64_t v;
    do v = next();
    while (v >= limit);
    return v % n;
  }

 private:
  uint64_t s_;
};

inline bool identityLess(const Move& a, const Move& b) {
  Move x = a, y = b;
  x.promote = y.promote = false;
  return x < y;
}

}  // namespace maka
