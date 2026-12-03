#include "types.h"

namespace maka {

Options gOptions;

bool parseWinRule(const std::string& s, WinRule& out) {
  if (s == "escape") out = WinRule::Escape;
  else if (s == "royal") out = WinRule::Royal;
  else return false;
  return true;
}

bool parsePromRule(const std::string& s, PromRule& out) {
  if (s == "camp") out = PromRule::Camp;
  else if (s == "capture") out = PromRule::Capture;
  else return false;
  return true;
}

std::string optionsName(const Options& o) {
  return std::string(o.win == WinRule::Escape ? "escape" : "royal") + "/" +
         (o.prom == PromRule::Camp ? "camp" : "capture");
}

std::string optionsSummary() {
  return std::string("win_rule=") + (royalRule() ? "royal" : "escape") +
         " promotion=" + (captureRule() ? "capture" : "camp");
}

const std::array<Options, 4>& allOptions() {
  static const std::array<Options, 4> all = {
      Options{WinRule::Escape, PromRule::Camp}, Options{WinRule::Escape, PromRule::Capture},
      Options{WinRule::Royal, PromRule::Camp}, Options{WinRule::Royal, PromRule::Capture}};
  return all;
}

namespace {

// Directions from Sente's point of view (types.h).
constexpr Dir F{0, -1}, B{0, 1}, L{1, 0}, R{-1, 0};
constexpr Dir FL{1, -1}, FR{-1, -1}, BL{1, 1}, BR{-1, 1};
const std::vector<Dir> kAll8 = {F, B, L, R, FL, FR, BL, BR};
const std::vector<Dir> kOrth = {F, B, L, R};
const std::vector<Dir> kDiag = {FL, FR, BL, BR};
const std::vector<Dir> kGold = {F, B, L, R, FL, FR};

Movement steps(std::vector<Dir> d) {
  Movement m;
  m.steps = std::move(d);
  return m;
}
Movement slides(std::vector<Dir> d) {
  Movement m;
  m.slides = std::move(d);
  return m;
}
Movement slideStep(std::vector<Dir> sl, std::vector<Dir> st) {
  Movement m;
  m.slides = std::move(sl);
  m.steps = std::move(st);
  return m;
}
Movement odori(int n, std::vector<Dir> d, std::vector<Dir> st = {}) {
  Movement m;
  m.odoriN = n;
  m.odori = std::move(d);
  m.steps = std::move(st);
  return m;
}
Movement lionM() {
  Movement m;
  m.lion = true;
  return m;
}
Movement lionDogM() {
  Movement m;
  m.lionDog = true;
  return m;
}
Movement hookM(int h) {
  Movement m;
  m.hook = h;
  return m;
}

struct Row {
  const char* code;
  const char* name;
  const char* kanji;
  Movement move;
  Timing timing;
};

std::array<KindInfo, KindCount> build() {
  // Table 3.2: the walker step directions are also the slide directions of
  // the promoted walkers (3.3, last sentence).
  const std::vector<Row> unpromoted = {
      {"PA", "pawn", "歩兵", steps({F}), Timing::Enter},
      {"GB", "go-between", "仲人", steps({F, B, L, R}), Timing::Enter},
      {"EA", "earth general", "土将", steps({F, B}), Timing::Enter},
      {"ST", "stone general", "石将", steps({FL, FR}), Timing::Enter},
      {"TI", "tile general", "瓦将", steps({B, FL, FR}), Timing::Enter},
      {"IR", "iron general", "鉄将", steps({F, FL, FR}), Timing::Enter},
      {"CO", "copper general", "銅将", steps({F, B, FL, FR}), Timing::Enter},
      {"SI", "silver general", "銀将", steps({F, B, L, R, BL, BR}), Timing::Enter},
      {"GO", "gold general", "金将", steps(kGold), Timing::Enter},
      {"DV", "deva", "提婆", steps({F, B, L, R, FL, BL}), Timing::Enter},
      {"KI", "king", "玉将", steps(kAll8), Timing::Enter},
      {"DS", "dark spirit", "無明", steps({F, B, L, R, FR, BR}), Timing::Enter},
      {"DE", "drunk elephant", "酔象", steps({F, L, R, FL, FR, BL, BR}), Timing::Enter},
      {"BT", "blind tiger", "盲虎", steps({B, L, R, FL, FR, BL, BR}), Timing::Enter},
      {"FL", "ferocious leopard", "猛豹", steps({F, B, FL, FR, BL, BR}), Timing::Enter},
      {"CL", "coiled serpent", "蟠蛇", steps({B, L, R, FL, FR}), Timing::Enter},
      {"RD", "reclining dragon", "臥龍", steps({F, FL, FR, BL, BR}), Timing::Enter},
      {"CC", "Chinese cock", "淮鶏", steps({F, L, R, BL, BR}), Timing::Enter},
      {"OM", "old monkey", "古猿", steps({B, FL, FR, BL, BR}), Timing::Enter},
      {"CS", "cat sword", "猫又", steps(kDiag), Timing::Enter},
      {"EW", "evil wolf", "悪狼", steps({F, L, R, FL, FR}), Timing::Enter},
      {"BB", "blind bear", "盲熊", steps({L, R, FL, FR, BL, BR}), Timing::Enter},
      {"AB", "angry boar", "嗔猪", steps({F, B, L, R}), Timing::Enter},
      {"OR", "old rat", "老鼠", steps({F, BL, BR}), Timing::Enter},
      {"LA", "lance", "香車", slides({F}), Timing::Enter},
      {"RC", "reverse chariot", "反車", slides({F, B}), Timing::Enter},
      {"RO", "rook", "飛車", slides(kOrth), Timing::Exit},
      {"BI", "bishop", "角行", slides(kDiag), Timing::Exit},
      {"VM", "vertical mover", "竪行", slideStep({F, B}, {L, R}), Timing::Exit},
      {"SM", "side mover", "横行", slideStep({L, R}, {F, B}), Timing::Exit},
      {"SF", "side flier", "横飛", slideStep({L, R}, kDiag), Timing::Exit},
      {"LC", "left chariot", "左車", slideStep({F, FR, BL}, {L}), Timing::Exit},
      {"RH", "right chariot", "右車", slideStep({F, FL, BR}, {R}), Timing::Exit},
      {"HM", "hook mover", "鉤行", hookM(1), Timing::Never},
      {"CA", "capricorn", "摩羯", hookM(2), Timing::Never},
      {"DH", "dragon horse", "龍馬", slideStep(kDiag, kOrth), Timing::Never},
      {"DK", "dragon king", "龍王", slideStep(kOrth, kDiag), Timing::Never},
      {"FK", "free king", "奔王", slides(kAll8), Timing::Never},
      {"LI", "lion", "師子", lionM(), Timing::Never},
      {"LD", "lion dog", "狛犬", lionDogM(), Timing::Never},
      {"KR", "kirin", "麒麟", odori(2, kOrth, kDiag), Timing::Enter},
      {"PH", "phoenix", "鳳凰", odori(2, kDiag, kOrth), Timing::Enter},
      {"GU", "Guardian of the Gods", "金剛", odori(3, kOrth, kDiag), Timing::Exit},
      {"WR", "wrestler", "力士", odori(3, kDiag, kOrth), Timing::Exit},
      {"BD", "Buddhist devil", "羅刹", odori(3, {FL, FR}, {B, L, R}), Timing::Exit},
      {"SD", "she-devil", "夜叉", odori(3, {L, R}, {B, FL, FR}), Timing::Exit},
      {"VO", "violent ox", "猛牛", odori(2, kOrth), Timing::Exit},
      {"FD", "flying dragon", "飛龍", odori(2, kDiag), Timing::Exit},
      {"KN", "knight", "桂馬", odori(2, {FL, FR}), Timing::Enter},
      {"DN", "donkey", "驢馬", odori(2, {F, B}, {L, R}), Timing::Exit},
  };
  // Table 3.3, in the order of the promoted kinds of types.h.
  struct PRow {
    Kind origin;
    const char* name;
    const char* kanji;
    Movement move;
  };
  const Movement gold = steps(kGold);
  auto walkerSlides = [&](Kind k) { return slides(unpromoted[k].move.steps); };
  Movement spiritDS = slides(kAll8);
  spiritDS.lion = true;
  Movement spiritDV = slides(kAll8);
  spiritDV.lionDog = true;
  Movement emperor;
  emperor.emperor = true;
  const std::vector<PRow> promoted = {
      {Pawn, "gold general", "金将", gold},
      {GoBetween, "free goer", "奔人", walkerSlides(GoBetween)},
      {Earth, "free earth", "奔土", walkerSlides(Earth)},
      {Stone, "free stone", "奔石", walkerSlides(Stone)},
      {Tile, "free tile", "奔瓦", walkerSlides(Tile)},
      {Iron, "free iron", "奔鉄", walkerSlides(Iron)},
      {Copper, "free copper", "奔銅", walkerSlides(Copper)},
      {Silver, "free silver", "奔銀", walkerSlides(Silver)},
      {Gold, "free gold", "奔金", walkerSlides(Gold)},
      {Deva, "teaching king", "教王", spiritDV},
      {King, "emperor", "自在王", emperor},
      {DarkSpirit, "Buddhist spirit", "法性", spiritDS},
      {DrunkElephant, "prince", "王子", steps(kAll8)},
      {BlindTiger, "free tiger", "奔虎", walkerSlides(BlindTiger)},
      {Leopard, "free leopard", "奔豹", walkerSlides(Leopard)},
      {Serpent, "free serpent", "奔蛇", walkerSlides(Serpent)},
      {Reclining, "free dragon", "奔龍", walkerSlides(Reclining)},
      {Cock, "wizard stork", "仙鶴", walkerSlides(Cock)},
      {OldMonkey, "mountain witch", "山母", walkerSlides(OldMonkey)},
      {CatSword, "free cat", "奔猫", walkerSlides(CatSword)},
      {EvilWolf, "free wolf", "奔狼", walkerSlides(EvilWolf)},
      {BlindBear, "free bear", "奔熊", walkerSlides(BlindBear)},
      {AngryBoar, "free boar", "奔猪", walkerSlides(AngryBoar)},
      {OldRat, "bat", "蝙蝠", walkerSlides(OldRat)},
      {Lance, "gold general", "金将", gold},
      {ReverseChariot, "gold general", "金将", gold},
      {Rook, "gold general", "金将", gold},
      {Bishop, "gold general", "金将", gold},
      {VerticalMover, "gold general", "金将", gold},
      {SideMover, "gold general", "金将", gold},
      {SideFlier, "gold general", "金将", gold},
      {LeftChariot, "gold general", "金将", gold},
      {RightChariot, "gold general", "金将", gold},
      {HookMover, "gold general", "金将", gold},
      {Capricorn, "gold general", "金将", gold},
      {Kirin, "lion", "師子", lionM()},
      {Phoenix, "lion dog", "狛犬", lionDogM()},
      {Guardian, "gold general", "金将", gold},
      {Wrestler, "gold general", "金将", gold},
      {BuddhistDevil, "gold general", "金将", gold},
      {SheDevil, "gold general", "金将", gold},
      {ViolentOx, "gold general", "金将", gold},
      {FlyingDragon, "gold general", "金将", gold},
      {Knight, "gold general", "金将", gold},
      {Donkey, "gold general", "金将", gold},
  };
  std::array<KindInfo, KindCount> t{};
  for (int k = 0; k < kUnpromotedKinds; ++k) {
    KindInfo& i = t[k];
    i.code = unpromoted[k].code;
    i.name = unpromoted[k].name;
    i.kanji = unpromoted[k].kanji;
    i.move = unpromoted[k].move;
    i.timing = unpromoted[k].timing;
    i.base = k;
  }
  for (size_t j = 0; j < promoted.size(); ++j) {
    const int k = kUnpromotedKinds + static_cast<int>(j);
    const PRow& r = promoted[j];
    KindInfo& i = t[k];
    i.code = std::string("+") + unpromoted[r.origin].code;
    i.name = r.name;
    i.kanji = r.kanji;
    i.move = r.move;
    i.base = r.origin;
    i.promoted = true;
    t[r.origin].promotesTo = k;
  }
  for (int k = 0; k < KindCount; ++k) {
    KindInfo& i = t[k];
    i.spirit = i.base == DarkSpirit || i.base == Deva;
    i.group = i.spirit ? i.base : -1;
    i.royal = k == King || k == PromKing || k == PromDrunkElephant;
    i.exempt = i.base == King || i.base == DrunkElephant;
    i.goBetween = k == GoBetween;
  }
  return t;
}

}  // namespace

const std::array<KindInfo, KindCount>& kindTable() {
  static const std::array<KindInfo, KindCount> t = build();
  return t;
}

bool canPromote(Kind k) {
  const KindInfo& i = info(k);
  if (i.promoted || i.promotesTo < 0) return false;
  if (k == HookMover || k == Capricorn) return captureRule();
  return true;
}

bool validKind(Kind k) {
  const KindInfo& i = info(k);
  return !i.promoted || canPromote(static_cast<Kind>(i.base));
}

}  // namespace maka
