#include "notation.h"

#include <cctype>
#include <vector>

namespace maka {

const char* const kStartSfen =
    "laeasttiircosigodskidvgosicoirtisteala/rc1cs1om1rdflbtdebtflcl1cc1cs1rc/"
    "1or1ab1ew1bbphlikrbb1ew1ab1or1/dn1kn1vo1fdsdguldwrbdfd1vo1kn1dn/"
    "rorhsmsfvmbidhdkhmfkcadkdhbivmsfsmlcro/papapapapapapapapapapapapapapapapapapa/"
    "5gb7gb5/19/19/5GB7GB5/PAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPA/"
    "ROLCSMSFVMBIDHDKCAFKHMDKDHBIVMSFSMRHRO/DN1KN1VO1FDBDWRLDGUSDFD1VO1KN1DN/"
    "1OR1AB1EW1BBKRLIPHBB1EW1AB1OR1/RC1CS1CC1CLFLBTDEBTFLRD1OM1CS1RC/"
    "LAEASTTIIRCOSIGODVKIDSGOSICOIRTISTEALA b - 1";

namespace {

bool fail(std::string* error, const std::string& msg) {
  if (error) *error = msg;
  return false;
}

bool isUpper(char c) { return c >= 'A' && c <= 'Z'; }
bool isLower(char c) { return c >= 'a' && c <= 'z'; }
bool isDigit(char c) { return c >= '0' && c <= '9'; }

// Parses one rank (files 19 -> 1) into the board.
bool parseRank(const std::string& r, int y, Position& pos, std::string* error) {
  int x = kFiles - 1;  // file 19 first
  int count = 0;
  size_t i = 0;
  auto put = [&](Piece p) {
    if (count >= kFiles) return false;
    pos.board[makeSq(x, y)] = p;
    --x;
    ++count;
    return true;
  };
  while (i < r.size()) {
    const char c = r[i];
    if (isDigit(c)) {
      size_t j = i;
      while (j < r.size() && isDigit(r[j])) ++j;
      const std::string num = r.substr(i, j - i);
      if (num[0] == '0') return fail(error, "empty-square count with a leading zero or 0: " + num);
      if (num.size() > 2) return fail(error, "empty-square count too large: " + num);
      const int n = std::stoi(num);
      if (n > kFiles) return fail(error, "empty-square count above 19: " + num);
      if (count + n > kFiles) return fail(error, "rank longer than 19 squares");
      x -= n;
      count += n;
      i = j;
      continue;
    }
    bool prom = false;
    if (c == '+') {
      prom = true;
      ++i;
    }
    if (i + 2 > r.size()) return fail(error, "truncated piece code");
    const char a = r[i], b = r[i + 1];
    const bool upper = isUpper(a) && isUpper(b), lower = isLower(a) && isLower(b);
    if (!upper && !lower) return fail(error, std::string("bad piece code ") + (prom ? "+" : "") + a + b);
    std::string code = prom ? "+" : "";
    code += static_cast<char>(std::toupper(static_cast<unsigned char>(a)));
    code += static_cast<char>(std::toupper(static_cast<unsigned char>(b)));
    const int k = kindFromCode(code);
    if (k < 0) return fail(error, "unknown piece code " + code);
    if (!validKind(static_cast<Kind>(k)))
      return fail(error, code + " cannot stand on the board under " + optionsSummary());
    if (!put(makePiece(static_cast<Kind>(k), upper ? Sente : Gote)))
      return fail(error, "rank longer than 19 squares");
    i += 2;
  }
  if (count != kFiles) return fail(error, "rank of " + std::to_string(count) + " squares");
  return true;
}

}  // namespace

int kindFromCode(const std::string& code) {
  for (int k = 0; k < KindCount; ++k)
    if (info(static_cast<Kind>(k)).code == code) return k;
  return -1;
}

std::string pieceCode(Piece p) {
  std::string code = info(p).code;
  if (colorOf(p) == Gote)
    for (char& c : code) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
  return code;
}

std::string squareName(int sq) {
  return std::to_string(sqX(sq) + 1) + static_cast<char>('a' + sqY(sq));
}

bool parseSquare(const std::string& s, int& out) {
  if (s.size() < 2 || s.size() > 3) return false;
  const char r = s.back();
  if (r < 'a' || r >= 'a' + kRanks) return false;
  const std::string f = s.substr(0, s.size() - 1);
  for (char c : f)
    if (!isDigit(c)) return false;
  if (f[0] == '0') return false;
  const int file = std::stoi(f);
  if (file < 1 || file > kFiles) return false;
  out = makeSq(file - 1, r - 'a');
  return true;
}

std::string moveToString(const Move& m) {
  std::string s = squareName(m.from);
  for (int i = 0; i < m.ncap; ++i) s += squareName(m.caps[i]);
  s += squareName(m.to);
  if (m.promote) s += '+';
  return s;
}

bool parseMove(const std::string& token, Move& out, bool* plus) {
  std::string t = token;
  bool p = false;
  if (!t.empty() && t.back() == '+') {
    p = true;
    t.pop_back();
  }
  std::vector<int> sqs;
  size_t i = 0;
  while (i < t.size()) {
    size_t j = i;
    while (j < t.size() && isDigit(t[j])) ++j;
    if (j == i || j >= t.size()) return false;
    int s;
    if (!parseSquare(t.substr(i, j - i + 1), s)) return false;
    sqs.push_back(s);
    i = j + 1;
  }
  if (sqs.size() < 2 || sqs.size() > 5) return false;
  Move m;
  m.from = static_cast<int16_t>(sqs.front());
  m.to = static_cast<int16_t>(sqs.back());
  m.ncap = static_cast<uint8_t>(sqs.size() - 2);
  for (int k = 0; k < m.ncap; ++k) m.caps[k] = static_cast<int16_t>(sqs[1 + k]);
  m.promote = p;
  out = m;
  if (plus) *plus = p;
  return true;
}

bool parseSfen(const std::string& sfen, Position& out, std::string* error) {
  // Fields: separated by one or more spaces; outer spaces ignored; no other
  // white space (10.1).
  for (char c : sfen)
    if (c != ' ' && std::isspace(static_cast<unsigned char>(c)))
      return fail(error, "white space other than a space");
  std::vector<std::string> f;
  {
    std::string cur;
    for (char c : sfen) {
      if (c == ' ') {
        if (!cur.empty()) f.push_back(cur);
        cur.clear();
      } else {
        cur += c;
      }
    }
    if (!cur.empty()) f.push_back(cur);
  }
  if (f.empty()) return fail(error, "empty SFEN");
  if (f.size() > 4) return fail(error, "more than four fields");
  Position pos;
  {
    std::vector<std::string> ranks;
    std::string cur;
    for (char c : f[0]) {
      if (c == '/') {
        ranks.push_back(cur);
        cur.clear();
      } else {
        cur += c;
      }
    }
    ranks.push_back(cur);
    if (ranks.size() != static_cast<size_t>(kRanks))
      return fail(error, std::to_string(ranks.size()) + " ranks instead of 16");
    for (int y = 0; y < kRanks; ++y)
      if (!parseRank(ranks[y], y, pos, error)) return false;
  }
  pos.sideToMove = Sente;
  if (f.size() >= 2) {
    if (f[1] == "b") pos.sideToMove = Sente;
    else if (f[1] == "w") pos.sideToMove = Gote;
    else return fail(error, "side to move must be b or w");
  }
  if (f.size() >= 3 && f[2] != "-") return fail(error, "third field must be -");
  pos.moveNumber = 1;
  if (f.size() >= 4) {
    const std::string& n = f[3];
    if (n.empty() || n.size() > 9) return fail(error, "bad move number " + n);
    for (char c : n)
      if (!isDigit(c)) return fail(error, "bad move number " + n);
    if (n[0] == '0') return fail(error, "bad move number " + n);
    pos.moveNumber = std::stoi(n);
  }
  out = pos;
  return true;
}

std::string toSfen3(const Position& pos) {
  std::string s;
  for (int y = 0; y < kRanks; ++y) {
    if (y) s += '/';
    int empty = 0;
    for (int x = kFiles - 1; x >= 0; --x) {
      const Piece p = pos.board[makeSq(x, y)];
      if (!p) {
        ++empty;
        continue;
      }
      if (empty) s += std::to_string(empty);
      empty = 0;
      s += pieceCode(p);
    }
    if (empty) s += std::to_string(empty);
  }
  s += pos.sideToMove == Sente ? " b -" : " w -";
  return s;
}

std::string toSfen(const Position& pos) { return toSfen3(pos) + " " + std::to_string(pos.moveNumber); }

std::string diagram(const Position& pos) {
  std::string s = "    ";
  for (int x = kFiles - 1; x >= 0; --x) {
    const std::string f = std::to_string(x + 1);
    s += std::string(4 - f.size(), ' ') + f;
  }
  s += "\n";
  for (int y = 0; y < kRanks; ++y) {
    s += "   |";
    for (int x = kFiles - 1; x >= 0; --x) {
      const Piece p = pos.board[makeSq(x, y)];
      std::string c = p ? pieceCode(p) : ".";
      s += std::string(4 - c.size(), ' ') + c;
    }
    s += "  | ";
    s += static_cast<char>('a' + y);
    s += "\n";
  }
  s += std::string(pos.sideToMove == Sente ? "sente" : "gote") + " to move\n";
  return s;
}

}  // namespace maka
