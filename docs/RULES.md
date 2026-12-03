# Maka Dai Shogi (摩訶大将棋) — Adopted Rules

Version 0.4.2, 2026-12-02. This is the normative rule specification for implementing Maka Dai Shogi. It is self-contained: a developer should be able to implement the game from this file alone.

Maka Dai Shogi (also written 摩訶大大将棋, Maka Dai Dai Shogi) has no official rules. The historical sources are terse and modern descriptions disagree. This document fixes one rule set. It follows the recent reconstruction by the Takami laboratory (Osaka Electro-Communication University), which differs considerably from the commonly known rules of Wikipedia and Shogitter (Appendix C). Two options switch back to the commonly known winning condition and promotion method.

Sources, confidence levels and the reasoning behind each choice are in `Specification.md`. Appendix A lists the points where this document had to choose, and Appendix B the conventions it adds for implementers.

Version 0.4 resolved the 29 findings of the Lean 4 formalization of version 0.3 (`lean/FINDINGS.md`), version 0.4.1 resolved the six findings of the second pass (F30–F35), and version 0.4.2 corrects one count in an example (F36). No rule of the game was redesigned; the changes remove contradictions, close gaps and fix wording. Appendix D maps each finding to its change.

"MUST", "MAY" and "cannot" are used in their plain sense.

## 1. Options

Two rules are switchable. Everything else is fixed.

| Option | Values | Default | Section |
|---|---|---|---|
| `win_rule` | `escape` / `royal` | `escape` | 9 |
| `promotion` | `camp` / `capture` | `camp` | 8 |

The four combinations are all valid. The default pair (`escape`, `camp`) is the recent Takami-laboratory version. The pair (`royal`, `capture`) is the closest to the commonly known rules.

## 2. Board, sides and coordinates

* The board has 19 files and 16 ranks. There are no drops; a captured piece leaves the game.
* **Sente** (先手, black) moves first, starts at the bottom and moves towards rank `a`. **Gote** (後手, white) starts at the top. The sides move alternately, one move each.
* **Files** are numbered 1–19 from Sente's right to Sente's left, so a diagram shows 19, 18, …, 1 from left to right. **Ranks** are the letters `a`–`p` from top (Gote's back rank) to bottom (Sente's back rank).
* A **square** is the file number followed by the rank letter: `10p` is Sente's king, `10a` Gote's king, `1a` the top-right corner, `19p` the bottom-left corner.
* Directions are always given from the mover's own point of view: `F` forward, `B` backward, `L` left, `R` right, and the diagonals `FL`, `FR`, `BL`, `BR`. For Sente, `F` is towards rank `a` and `L` is towards file 19. For Gote everything is rotated by 180°: `F` is towards rank `p` and `L` is towards file 1.
* Not every piece is left–right symmetric: `LC`, `RH`, `DV` and `DS` are not.
* "Distance" always means Chebyshev distance. Two squares are **adjacent** if their distance is 1 (the eight king neighbours).
* The **enemy camp** of a side is the six ranks farthest from it: ranks `a`–`f` for Sente, ranks `k`–`p` for Gote. It includes the rank on which the opponent's pawns start.

The Takami laboratory's own software writes files as letters `A`–`S` (`A` is file 1) and ranks as `a`–`p`; its "Nk" is `14k` here.

## 3. Pieces

### 3.1 Piece codes

A piece code is exactly two letters, uppercase for Sente and lowercase for Gote. A promoted piece is `+` followed by the code of the piece it promoted from. The one exception is a converted piece (section 7.2): it is written `+DS` or `+DV` whatever it was before. Codes shared with dai shogi and tenjiku shogi are identical to those of the `daishogi` and `tenjikushogi` repositories; the same code may still move or promote differently in each variant.

There are 50 unpromoted kinds. With `promotion = camp`, 43 of them have a promoted form; with `promotion = capture`, 45 (the hook mover and capricorn also promote).

### 3.2 Unpromoted pieces

Movement terms are defined in section 4. Counts are per side (96 pieces). The last column gives the promotion timing under `promotion = camp` (section 8.1): `enter`, `exit` or `—` for a piece that never promotes.

| Code | Piece | 駒 | # | Movement | Promotes to | `camp` timing |
|---|---|---|---|---|---|---|
| `PA` | Pawn | 歩兵 | 19 | step: F | `+PA` Gold general | enter |
| `GB` | Go-between | 仲人 | 2 | step: F, B, L, R | `+GB` Free goer | enter |
| `EA` | Earth general | 土将 | 2 | step: F, B | `+EA` Free earth | enter |
| `ST` | Stone general | 石将 | 2 | step: FL, FR | `+ST` Free stone | enter |
| `TI` | Tile general | 瓦将 | 2 | step: B, FL, FR | `+TI` Free tile | enter |
| `IR` | Iron general | 鉄将 | 2 | step: F, FL, FR | `+IR` Free iron | enter |
| `CO` | Copper general | 銅将 | 2 | step: F, B, FL, FR | `+CO` Free copper | enter |
| `SI` | Silver general | 銀将 | 2 | step: F, B, L, R, BL, BR | `+SI` Free silver | enter |
| `GO` | Gold general | 金将 | 2 | step: F, B, L, R, FL, FR | `+GO` Free gold | enter |
| `DV` | Deva | 提婆 | 1 | step: F, B, L, R, FL, BL | `+DV` Teaching king | enter |
| `KI` | King | 玉将 | 1 | step: all 8 | `+KI` Emperor | enter |
| `DS` | Dark spirit | 無明 | 1 | step: F, B, L, R, FR, BR | `+DS` Buddhist spirit | enter |
| `DE` | Drunk elephant | 酔象 | 1 | step: F, L, R, FL, FR, BL, BR | `+DE` Prince | enter |
| `BT` | Blind tiger | 盲虎 | 2 | step: B, L, R, FL, FR, BL, BR | `+BT` Free tiger | enter |
| `FL` | Ferocious leopard | 猛豹 | 2 | step: F, B, FL, FR, BL, BR | `+FL` Free leopard | enter |
| `CL` | Coiled serpent | 蟠蛇 | 1 | step: B, L, R, FL, FR | `+CL` Free serpent | enter |
| `RD` | Reclining dragon | 臥龍 | 1 | step: F, FL, FR, BL, BR | `+RD` Free dragon | enter |
| `CC` | Chinese cock | 淮鶏 | 1 | step: F, L, R, BL, BR | `+CC` Wizard stork | enter |
| `OM` | Old monkey | 古猿 | 1 | step: B, FL, FR, BL, BR | `+OM` Mountain witch | enter |
| `CS` | Cat sword | 猫又 | 2 | step: FL, FR, BL, BR | `+CS` Free cat | enter |
| `EW` | Evil wolf | 悪狼 | 2 | step: F, L, R, FL, FR | `+EW` Free wolf | enter |
| `BB` | Blind bear | 盲熊 | 2 | step: L, R, FL, FR, BL, BR | `+BB` Free bear | enter |
| `AB` | Angry boar | 嗔猪 | 2 | step: F, B, L, R | `+AB` Free boar | enter |
| `OR` | Old rat | 老鼠 | 2 | step: F, BL, BR | `+OR` Bat | enter |
| `LA` | Lance | 香車 | 2 | slide: F | `+LA` Gold general | enter |
| `RC` | Reverse chariot | 反車 | 2 | slide: F, B | `+RC` Gold general | enter |
| `RO` | Rook | 飛車 | 2 | slide: F, B, L, R | `+RO` Gold general | exit |
| `BI` | Bishop | 角行 | 2 | slide: FL, FR, BL, BR | `+BI` Gold general | exit |
| `VM` | Vertical mover | 竪行 | 2 | slide: F, B; step: L, R | `+VM` Gold general | exit |
| `SM` | Side mover | 横行 | 2 | slide: L, R; step: F, B | `+SM` Gold general | exit |
| `SF` | Side flier | 横飛 | 2 | slide: L, R; step: FL, FR, BL, BR | `+SF` Gold general | exit |
| `LC` | Left chariot | 左車 | 1 | slide: F, FR, BL; step: L | `+LC` Gold general | exit |
| `RH` | Right chariot | 右車 | 1 | slide: F, FL, BR; step: R | `+RH` Gold general | exit |
| `HM` | Hook mover | 鉤行 | 1 | hook move, orthogonal (7.1) | — (`+HM` Gold general if `promotion = capture`) | — |
| `CA` | Capricorn | 摩羯 | 1 | hook move, diagonal (7.1) | — (`+CA` Gold general if `promotion = capture`) | — |
| `DH` | Dragon horse | 龍馬 | 2 | slide: FL, FR, BL, BR; step: F, B, L, R | — | — |
| `DK` | Dragon king | 龍王 | 2 | slide: F, B, L, R; step: FL, FR, BL, BR | — | — |
| `FK` | Free king | 奔王 | 1 | slide: all 8 | — | — |
| `LI` | Lion | 師子 | 1 | lion move and igui (6) | — | — |
| `LD` | Lion dog | 狛犬 | 1 | lion-dog move and igui (6) | — | — |
| `KR` | Kirin | 麒麟 | 1 | odori2: F, B, L, R; step: FL, FR, BL, BR | `+KR` Lion | enter |
| `PH` | Phoenix | 鳳凰 | 1 | odori2: FL, FR, BL, BR; step: F, B, L, R | `+PH` Lion dog | enter |
| `GU` | Guardian of the Gods | 金剛 | 1 | odori3: F, B, L, R; step: FL, FR, BL, BR | `+GU` Gold general | exit |
| `WR` | Wrestler | 力士 | 1 | odori3: FL, FR, BL, BR; step: F, B, L, R | `+WR` Gold general | exit |
| `BD` | Buddhist devil | 羅刹 | 1 | odori3: FL, FR; step: B, L, R | `+BD` Gold general | exit |
| `SD` | She-devil | 夜叉 | 1 | odori3: L, R; step: B, FL, FR | `+SD` Gold general | exit |
| `VO` | Violent ox | 猛牛 | 2 | odori2: F, B, L, R | `+VO` Gold general | exit |
| `FD` | Flying dragon | 飛龍 | 2 | odori2: FL, FR, BL, BR | `+FD` Gold general | exit |
| `KN` | Knight | 桂馬 | 2 | odori2: FL, FR | `+KN` Gold general | enter |
| `DN` | Donkey | 驢馬 | 2 | odori2: F, B; step: L, R | `+DN` Gold general | exit |

The 24 kinds from `PA` to `OR` are **walkers**, the 14 kinds from `LA` to `FK` are **runners**, and the 12 kinds from `LI` to `DN` form the **odori group**. Ten of the twelve have an odori movement (section 4); the lion and lion dog move by section 6 instead and have no odori movement.

### 3.3 Promoted pieces

| Code | Piece | 駒 | Movement |
|---|---|---|---|
| `+PA` `+LA` `+RC` `+RO` `+BI` `+VM` `+SM` `+SF` `+LC` `+RH` `+GU` `+WR` `+BD` `+SD` `+VO` `+FD` `+KN` `+DN` | Gold general | 金将 | step: F, B, L, R, FL, FR |
| `+GB` | Free goer | 奔人 | slide: F, B, L, R |
| `+EA` | Free earth | 奔土 | slide: F, B |
| `+ST` | Free stone | 奔石 | slide: FL, FR |
| `+TI` | Free tile | 奔瓦 | slide: B, FL, FR |
| `+IR` | Free iron | 奔鉄 | slide: F, FL, FR |
| `+CO` | Free copper | 奔銅 | slide: F, B, FL, FR |
| `+SI` | Free silver | 奔銀 | slide: F, B, L, R, BL, BR |
| `+GO` | Free gold | 奔金 | slide: F, B, L, R, FL, FR |
| `+BT` | Free tiger | 奔虎 | slide: B, L, R, FL, FR, BL, BR |
| `+FL` | Free leopard | 奔豹 | slide: F, B, FL, FR, BL, BR |
| `+CL` | Free serpent | 奔蛇 | slide: B, L, R, FL, FR |
| `+RD` | Free dragon | 奔龍 | slide: F, FL, FR, BL, BR |
| `+CC` | Wizard stork | 仙鶴 | slide: F, L, R, BL, BR |
| `+OM` | Mountain witch | 山母 | slide: B, FL, FR, BL, BR |
| `+CS` | Free cat | 奔猫 | slide: FL, FR, BL, BR |
| `+EW` | Free wolf | 奔狼 | slide: F, L, R, FL, FR |
| `+BB` | Free bear | 奔熊 | slide: L, R, FL, FR, BL, BR |
| `+AB` | Free boar | 奔猪 | slide: F, B, L, R |
| `+OR` | Bat | 蝙蝠 | slide: F, BL, BR |
| `+DE` | Prince | 王子 | step: all 8 |
| `+KI` | Emperor | 自在王 | emperor move (7.3) |
| `+DS` | Buddhist spirit | 法性 | slide: all 8, or lion move and igui (7.2) |
| `+DV` | Teaching king | 教王 | slide: all 8, or lion-dog move and igui (7.2) |
| `+KR` | Lion | 師子 | as `LI` (6); not a deciding piece |
| `+PH` | Lion dog | 狛犬 | as `LD` (6); not a deciding piece |

The 18 promoted gold generals keep the code of their original piece and all move alike. With `promotion = capture` there are two more: `+HM` and `+CA`.

Every promoted walker except `+PA`, `+KI`, `+DE`, `+DS` and `+DV` slides in exactly the directions in which the unpromoted piece steps.

`+DS` and `+DV` are written the same way whatever piece they came from, because any piece can turn into one (section 7.2). Their number on the board is not fixed.

### 3.4 Initial position

```
      19 18 17 16 15 14 13 12 11 10  9  8  7  6  5  4  3  2  1
   |  la ea st ti ir co si go ds ki dv go si co ir ti st ea la  | a
   |  rc  . cs  . om  . rd fl bt de bt fl cl  . cc  . cs  . rc  | b
   |   . or  . ab  . ew  . bb ph li kr bb  . ew  . ab  . or  .  | c
   |  dn  . kn  . vo  . fd sd gu ld wr bd fd  . vo  . kn  . dn  | d
   |  ro rh sm sf vm bi dh dk hm fk ca dk dh bi vm sf sm lc ro  | e
   |  pa pa pa pa pa pa pa pa pa pa pa pa pa pa pa pa pa pa pa  | f
   |   .  .  .  .  . gb  .  .  .  .  .  .  . gb  .  .  .  .  .  | g
   |   .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  | h
   |   .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  .  | i
   |   .  .  .  .  . GB  .  .  .  .  .  .  . GB  .  .  .  .  .  | j
   |  PA PA PA PA PA PA PA PA PA PA PA PA PA PA PA PA PA PA PA  | k
   |  RO LC SM SF VM BI DH DK CA FK HM DK DH BI VM SF SM RH RO  | l
   |  DN  . KN  . VO  . FD BD WR LD GU SD FD  . VO  . KN  . DN  | m
   |   . OR  . AB  . EW  . BB KR LI PH BB  . EW  . AB  . OR  .  | n
   |  RC  . CS  . CC  . CL FL BT DE BT FL RD  . OM  . CS  . RC  | o
   |  LA EA ST TI IR CO SI GO DV KI DS GO SI CO IR TI ST EA LA  | p
```

Gote's set-up is Sente's rotated by 180°. Ranks `h` and `i` are empty. SFEN (section 10.1):

```
laeasttiircosigodskidvgosicoirtisteala/rc1cs1om1rdflbtdebtflcl1cc1cs1rc/1or1ab1ew1bbphlikrbb1ew1ab1or1/dn1kn1vo1fdsdguldwrbdfd1vo1kn1dn/rorhsmsfvmbidhdkhmfkcadkdhbivmsfsmlcro/papapapapapapapapapapapapapapapapapapa/5gb7gb5/19/19/5GB7GB5/PAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPA/ROLCSMSFVMBIDHDKCAFKHMDKDHBIVMSFSMRHRO/DN1KN1VO1FDBDWRLDGUSDFD1VO1KN1DN/1OR1AB1EW1BBKRLIPHBB1EW1AB1OR1/RC1CS1CC1CLFLBTDEBTFLRD1OM1CS1RC/LAEASTTIIRCOSIGODVKIDSGOSICOIRTISTEALA b - 1
```

## 4. Basic movement

A piece never moves onto a square occupied by a friendly piece. Moving onto a square occupied by an enemy piece captures it (capture by **displacement**), with three exceptions:

1. No piece may move onto the square of an enemy unpromoted go-between (section 7.4).
2. Lion and lion-dog moves never capture by displacement (section 6).
3. The four kinds of section 7.2 cannot capture one another.

Any other piece may be captured, including a king. There is no check rule: a player may leave any piece where it can be captured.

* **step** (direction): move one square in that direction.
* **slide** (direction): move any number of squares in that direction over empty squares; the move may end on the first occupied square if it holds an enemy piece that may be captured by displacement. The piece cannot pass over any piece.
* **odoriN** (direction), N = 2 or 3: the piece travels exactly N squares in that direction, one square at a time. Call the squares s1, …, sN.
  * All N squares must be on the board.
  * The landing square sN must be empty or hold an enemy piece that may be captured by displacement; that piece is captured.
  * The intermediate squares s1, …, s(N−1) may hold any pieces. A friendly piece there is jumped. An enemy piece there is, at the mover's choice and independently for each such piece, either captured or jumped. Each choice is a different move: with k enemy pieces on the intermediate squares there are 2^k moves to that landing square.
  * The piece cannot stop before sN.

  An enemy unpromoted go-between on an intermediate square may be captured in this way; on the landing square it makes the move illegal (exception 1). An enemy spirit piece (section 7.2) on an intermediate square is treated like any other enemy piece: it may be jumped or captured, and capturing it converts the mover.

A piece with several movements chooses exactly one of them per turn. For example, a kirin either makes an odori2 move orthogonally or steps diagonally.

**No pass.** Every move must change the position: the piece moves to another square, or captures at least one piece by igui (section 6.3).

## 5. Turn structure

A turn consists of one move by one piece, resolved in this order:

1. **Movement and capture.** The piece moves; captures happen as it moves.
2. **Conversion.** If the move captured a dark spirit, Buddhist spirit, deva or teaching king, the moving piece changes kind (section 7.2).
3. **Promotion** (section 8), unless step 2 changed the piece.
4. **Game end** is tested (section 9), and the turn passes to the opponent.

Steps 2 and 3 depend only on the start square, the final square, and the pieces captured in order of capture. Squares that the piece merely passes over do not count as entered or left. Step 4 also uses the whole position after the move and, for repetition, the earlier positions of the game.

## 6. Lion and lion dog

The **lion-type** pieces are the lion (`LI`, `+KR`) and the lion dog (`LD`, `+PH`). The Buddhist spirit (`+DS`) has the lion's powers and the teaching king (`+DV`) the lion dog's, in addition to their slide (section 7.2).

A lion-type piece never captures by moving. It captures only by igui.

### 6.1 Lion move

The lion moves to any **empty** square at distance 1 or 2 (at most 24 squares). It leaps: pieces of either side between the two squares are ignored.

(This is the two-square odori with a free change of direction, i.e. two successive king steps, with jumping allowed over friendly and enemy pieces.)

### 6.2 Lion-dog move

The lion dog moves 1, 2 or 3 squares in a straight line, in any of the eight directions, to an **empty** square (at most 24 squares). It leaps: pieces of either side between the two squares are ignored.

### 6.3 Igui

Igui (居喰い) captures without moving. The piece stays on its square.

* **Lion igui** captures either
  * one enemy piece at distance 1 or 2, or
  * two enemy pieces A and B, where A is at distance 1 from the lion and B is adjacent to A. (B is then at distance 1 or 2 from the lion; B may itself be adjacent to the lion.)
* **Lion-dog igui**: choose one of the eight directions. The lion dog captures any non-empty set of the enemy pieces standing on the first three squares in that direction (one, two or three pieces).

Pieces of either side that stand between the capturing piece and a captured piece do not prevent igui and are not affected. Igui may capture an unpromoted go-between, whichever piece makes the igui: a lion-type piece, a Buddhist spirit or a teaching king (section 7.4). Igui cannot capture a piece that the mover is not allowed to capture: a Buddhist spirit or teaching king cannot capture a spirit piece (section 7.2).

Igui is not a displacement and does not move the piece. It never promotes the capturing piece (no lion-type piece has a promoted form), but conversion (section 7.2) applies.

## 7. Other special pieces

### 7.1 Hook mover (`HM`) and capricorn (`CA`): the hook move

A hook move consists of one or two **legs**. Each leg is a slide: orthogonal (`F`, `B`, `L` or `R`) for the hook mover, diagonal (`FL`, `FR`, `BL` or `BR`) for the capricorn.

* The second leg, if there is one, is perpendicular to the first.
* A second leg may follow only if the first leg ended on an empty square. A leg that captures ends the move.
* The piece may stop after the first leg.

So a hook move captures at most one piece, on its final square, and never ends on its starting square. Two hook moves with the same start and final squares are the same move, whatever the route.

### 7.2 Dark spirit (`DS`), deva (`DV`), Buddhist spirit (`+DS`) and teaching king (`+DV`)

Call these four kinds the **spirit pieces**. The dark spirit and the Buddhist spirit form the **dark-spirit group**; the deva and the teaching king form the **deva group**.

1. **No mutual capture.** A spirit piece can never capture an enemy spirit piece in any way. (Displacement and igui are the only ways it could: no spirit piece has an odori movement.) A Buddhist spirit or teaching king may leap over one with its lion or lion-dog move. Every other piece captures a spirit piece as it captures any piece: by displacement, by an odori capture of a jumped piece, or by igui.
2. **Conversion.** A piece that captures an enemy dark spirit or Buddhist spirit becomes a Buddhist spirit (`+DS`). A piece that captures an enemy deva or teaching king becomes a teaching king (`+DV`). This holds
   * for every kind of capturing piece, promoted or not, including the kinds that never promote and including a lion-type piece capturing by igui;
   * on every square of the board;
   * for every way of capturing (displacement, an odori capture of a jumped piece, igui).

   If one move captures more than one spirit piece, the spirit piece captured **last** decides (order of capture: section 10.2). Other pieces captured on the same move, before or after it, play no part: a move that captures a dark spirit and then a pawn still converts. Conversion replaces promotion: a piece that converts does not also promote on that move. The converted piece keeps no memory of what it was.

   With `win_rule = royal` the king (`KI`), emperor (`+KI`), prince (`+DE`) and drunk elephant (`DE`) are exempt: they do not convert, and the ordinary promotion rule applies to them instead. With `win_rule = escape` there is no exemption.
3. **Movement.**
   * The Buddhist spirit makes, on each turn, one of: a slide in any of the eight directions (capturing by displacement like a free king); a lion move (section 6.1); a lion igui (section 6.3).
   * The teaching king makes, on each turn, one of: a slide in any of the eight directions; a lion-dog move (section 6.2); a lion-dog igui (section 6.3).

A consequence of rule 2: a move that captures exactly one spirit piece, made by a piece that is not exempt, leaves the number of pieces of each group on the board unchanged. The capturing piece takes the captured piece's place in its group, on the capturing side. The number of pieces of a group never goes up, and it goes down only when the capturing piece is exempt or when one move captures more than one spirit piece.

### 7.3 Emperor (`+KI`)

The emperor moves from its square to **any other square of the board** that is empty or holds an enemy piece it may capture by displacement, provided that, in the position after the move has been completed (steps 1–3 of section 5), the opponent cannot capture the piece on the destination square (section 9.4) with any piece other than an emperor.

Attacks by the enemy emperor are ignored for this test. Like every piece, the emperor cannot move onto an enemy unpromoted go-between.

The rule can be restated with the words "attacked" and "protected" of section 9.4, both **judged with the emperor's start square empty**:

* the emperor cannot move to an empty square that an enemy piece other than an emperor attacks;
* the emperor cannot capture a piece that an enemy piece other than an emperor protects.

Two points need care.

* **The start square is empty.** By leaving its square the emperor can open a line for an enemy piece. A destination that no enemy piece attacks while the emperor stands on its start square may be attacked through that square after the move, and the move is then illegal (example 16 of section 11.3).
* **A converted emperor.** With `win_rule = escape` an emperor that captures a spirit piece is converted (section 7.2), and the test is made on the Buddhist spirit or teaching king it has become. Enemy spirit pieces cannot capture that piece, so they do not count as protectors in the second statement. Every other enemy piece counts as usual (example 11 of section 11.3). With `win_rule = royal` the emperor is exempt from conversion and this point does not arise.

### 7.4 Go-between (`GB`)

No piece may move onto a square occupied by an enemy **unpromoted** go-between. An unpromoted go-between can be captured in only two ways:

* by igui (section 6.3), made by a lion-type piece, a Buddhist spirit or a teaching king;
* by a piece making an odori move (section 4) that passes over it and chooses to capture it.

A lion or lion-dog move (sections 6.1, 6.2) that leaps over a go-between leaves it where it is.

The go-between itself moves and captures normally. Once promoted to free goer (`+GB`) it is an ordinary piece and can be captured by displacement.

There is no restriction on two go-betweens, or two pawns, of one side standing on the same file.

## 8. Promotion

Promotion is **compulsory** under both settings: a piece that meets the condition promotes at the end of that move. Promotion is permanent and each piece promotes at most once. Conversion (section 7.2) is not a promotion: it can happen to any piece that is not exempt under section 7.2, promoted or not, on any square, and it takes precedence over promotion.

### 8.1 `promotion = camp` (default)

* **Enter-type** pieces (29 kinds: the 24 walkers, `LA`, `RC`, `KN`, `KR`, `PH`) promote at the end of a move that ends inside the enemy camp.
* **Exit-type** pieces (14 kinds: `RO`, `BI`, `VM`, `SM`, `SF`, `LC`, `RH`, `GU`, `WR`, `BD`, `SD`, `VO`, `FD`, `DN`) promote to gold general at the end of a move that starts inside the enemy camp and ends outside it.
* Seven kinds never promote: `FK`, `DK`, `DH`, `LI`, `LD`, `HM`, `CA`.
* Capturing has nothing to do with promotion.
* Only the start and final squares of the move count (section 5).
* An exit-type piece promotes whenever it leaves the enemy camp, not only on the move right after it entered.

In a game an unpromoted enter-type piece never starts a move inside the enemy camp, because it promoted when it entered. Such a position can be set up by SFEN; the rules above then apply as written.

A piece that can never move again stays on the board (section 8.3).

### 8.2 `promotion = capture`

* A piece promotes at the end of a move in which it captures at least one enemy piece, by displacement or by an odori capture of a jumped piece. A move that captures nothing never promotes. Entering or leaving the enemy camp has no effect.
* Five kinds never promote: `FK`, `DK`, `DH`, `LI`, `LD`. All other kinds promote to the piece given in section 3.2; the hook mover and capricorn promote to gold general (`+HM`, `+CA`).
* A hook mover or capricorn that captures on its first leg stops there (section 7.1) and promotes.
* A piece that reaches a square from which it can never move again stays there (section 8.3).

### 8.3 Immobile pieces

A piece that can never move again stays on the board. It is not removed, it does not promote for that reason, and it simply has no legal move. Exactly the following pieces have no move in any position (given for Sente; rotate by 180° for Gote):

| Piece | Squares |
|---|---|
| `PA`, `LA`, `ST`, `IR`, `+ST`, `+IR` | rank `a` |
| `KN` | ranks `a` and `b` |
| `LC` | `19a` |
| `RH` | `1a` |

With `promotion = camp` the free stone, the free iron and the two chariots can reach these squares in a game. The unpromoted pawn, lance, stone general, iron general and knight cannot, because they promote when they enter the enemy camp; they can stand there only in a set-up position. With `promotion = capture` all of them can.

## 9. End of the game

### 9.1 `win_rule = escape` (default)

The **deciding pieces** are the unpromoted pieces of the kinds that never promote:

* with `promotion = camp`: `FK`, `DK`, `DH`, `LI`, `LD`, `HM`, `CA` (seven kinds);
* with `promotion = capture`: `FK`, `DK`, `DH`, `LI`, `LD` (five kinds).

A lion or lion dog that is a promoted kirin or phoenix (`+KR`, `+PH`) is not a deciding piece. Neither is a Buddhist spirit or teaching king.

A side **wins immediately** when one of its deciding pieces makes a move such that

1. the move starts on a square inside the enemy camp,
2. the move ends on a square outside the enemy camp,
3. the piece is still a deciding piece after the move (it was not converted, section 7.2), and
4. in the position after the move, the opponent cannot capture that piece (section 9.4).

If conditions 1–3 hold but the opponent can capture the piece, nothing happens and the game continues; the piece is now outside the enemy camp and has to enter it again before it can win.

How and when the piece entered the enemy camp does not matter: it may have entered with or without a capture, and any number of moves earlier.

Capturing a king, emperor or prince has no effect on the result. They are ordinary pieces under this setting.

### 9.2 `win_rule = royal`

The **royal pieces** are the king (`KI`), the emperor (`+KI`) and the prince (`+DE`).

* A side that captures the opponent's last royal piece wins immediately. If the king is captured while a prince remains (or the reverse), the game continues.
* There is no check rule. A royal piece may stay in, or move into, a square where it can be captured (but see section 7.3 for the emperor's own movement rule).
* The escape of section 9.1 does not win.
* King, emperor, prince and drunk elephant are exempt from conversion (section 7.2).
* A position in which a side has no royal piece is a finished game, whether it arose in play or was set up from a SFEN: the side that still has one has won, and if neither side has one the game is a draw.

### 9.3 Rules common to both settings

* **No legal move.** A player who has no legal move on their turn loses.
* **Repetition.** When the same position (board and side to move) occurs for the fourth time, the game is a draw. The position before the first move, whether the initial position or a set-up position, counts as its first occurrence.
* **Order after a move.** After each move the conditions are tested in this order, and the first one that applies decides the game: (1) the win of section 9.1 or 9.2 by that move; (2) repetition; (3) no legal move for the player now to move. So a winning move wins even if it brings about a position for the fourth time.
* **Order before the first move.** A set-up position is tested before any move is made: with `win_rule = royal` the rule of section 9.2 on positions without a royal piece is applied first, then the no-legal-move rule. (A set-up position in which the side to move has the only royal piece and no legal move is therefore a win for that side.)

### 9.4 "Can capture"

In a given position, side X **can capture** the piece on square s if X has a move allowed by sections 4–8 in which that piece is captured: by displacement, by an odori capture of a jumped piece, by igui, or by an emperor move. The test asks about X's moves as if it were X's turn, and it does not look at section 9: whether the game has just ended makes no difference. (If it did, condition 4 of section 9.1 would always hold, since nobody has a move in a finished game.)

When this test is applied to an emperor's own destination (section 7.3), moves of the opponent's emperor are ignored. This is the only exception, and it makes the definition free of circularity.

Two more words are used in explanations and test values; no rule depends on them.

* A square is **attacked** by X if X could capture an ordinary enemy piece standing on it. "Ordinary" means a piece without a capture restriction of its own, such as a gold general: not a spirit piece and not an unpromoted go-between.
* A piece of side Y is **protected** if Y could capture an ordinary enemy piece put on its square in its place. In other words, Y could recapture there.

### 9.5 Engine settings (not rules)

Under `win_rule = escape` a game does not end when kings are captured, and a side that has lost all its deciding pieces can no longer win by escape. Self-play therefore needs a ply limit. An engine MAY also adjudicate a draw when neither side has a deciding piece left. Such limits are engine settings; a game stopped by one is reported as a cutoff or a draw by adjudication, not as a result under these rules.

## 10. Notation

### 10.1 SFEN

```
<board> <side to move> <reserved> <move number>
```

1. **Board**: 16 ranks from `a` to `p`, separated by `/`. Each rank lists files 19 → 1. A token is a decimal number 1–19 (that many empty squares), two uppercase letters (Sente piece), two lowercase letters (Gote piece), or `+` followed by two letters (promoted piece). Every rank must add up to exactly 19 squares.
2. **Side to move**: `b` Sente, `w` Gote.
3. **Reserved**: always `-`. (In the `daishogi` format this field is the lion-capture square; Maka Dai Shogi has no such rule and needs no extra state.)
4. **Move number**: a positive decimal integer of at most 9 digits, written without sign or leading zero. It is informational: it is not part of the rules and is not used for repetition.

Fields are separated by one or more space characters. Spaces before the first field and after the last are ignored; no other white space is allowed. Fields may be omitted from the right only. Omitted fields take the values of `b - 1`.

A run of digits is always one number token. The parser MUST reject: a single letter, a mixed-case code, an unknown code, `+` on a kind that cannot promote under the current `promotion` setting (`+LI`, `+LD`, `+FK`, `+DK`, `+DH` always; `+HM`, `+CA` unless `promotion = capture`), a wrong rank length, a number of ranks other than 16, an empty-square count that is 0, greater than 19 or written with a leading zero, a side to move other than `b` or `w`, a third field other than `-`, a move number that is not of the form above (`0`, `007`, `-3`, `abc`), and any field after the fourth.

The parser MUST accept: immobile pieces; any number of pieces of each kind (the number of `+DS` and `+DV` changes during play); positions without a king; and unpromoted pieces standing inside the enemy camp.

### 10.2 Moves

A move is written as squares joined without separators, with `+` appended when the moving piece changes kind on that move (promotion or conversion).

| Move | Form | Example |
|---|---|---|
| Ordinary move or capture: step, slide, hook move, lion move, lion-dog move, emperor move, and an odori move that captures nothing on intermediate squares | `<from><to>` | `10k10j`, `9m9j`, `14g14f+` |
| Odori move that captures on intermediate squares | `<from><c1>[<c2>]<to>` | `9m9l9j` (the Guardian of the Gods captures the piece on `9l` and lands on `9j`) |
| Igui | `<from><c1>[<c2>[<c3>]]<from>` | `10n10m11l10n` (the lion on `10n` captures the pieces on `10m` and `11l`) |

`<c1>`, `<c2>`, `<c3>` are the squares of the pieces captured without displacement, in **order of capture**:

* odori: in order of travel from the start square. A piece captured on the landing square is captured last and is not listed, since `<to>` shows it.
* lion-dog igui: in order of increasing distance.
* lion igui of two pieces: A (the piece at distance 1) first, then B. If both pieces are at distance 1 from the lion and adjacent to each other, either order is a possible order of capture; see section 10.3.

Of the captured spirit pieces, the one captured last decides a conversion (section 7.2).

The `+` is informational, because promotion and conversion are compulsory. A generator MUST write it exactly when the moving piece changes kind. A parser MUST accept every legal move in its canonical form (section 10.3), with or without a trailing `+`; the `+` is ignored, even when the piece does not change kind. A parser MUST reject every other string, including a two-piece lion igui in the non-canonical order, a file number with a leading zero and an upper-case rank letter.

### 10.3 Move identity

A move is identified by its written form without the trailing `+`: the start square, the squares of the pieces captured without displacement in order of capture, and the final square. Two legal moves with the same written form are the same move.

Moves of different pieces are different moves, even when they lead to the same position. For example, a lion on `10h` and a lion dog on `8h` can each capture a pawn on `9h` by igui: `10h9h10h` and `8h9h8h` are two moves with one resulting position. Two different moves of the same piece always lead to different positions.

The generator MUST emit each move once, in this canonical form:

* A hook move is written `<from><to>` whatever the route.
* A lion or lion-dog move is written `<from><to>`. For a Buddhist spirit or teaching king, a slide and a lion or lion-dog move to the same empty square are the same move.
* A lion igui of two pieces that are both at distance 1 from the lion and adjacent to each other could be written in two orders.
  * If one piece is a dark spirit or Buddhist spirit and the other a deva or teaching king, the two orders are two different moves (the lion converts differently) and both are emitted.
  * In every other case there is one move. It is written with the captured square that comes first in SFEN board order (rank `a` to `p`, then file 19 to 1) first. The other order is not a legal move text.

## 11. Test values

The values in this section were computed with a Python script written for this document. The Lean 4 model in `lean/`, written independently of it, is the cross-check: `lean/NOTES.md` records which values the model confirms and how. Neither is the project engine. The values are for the default options unless stated. More regression positions are in `lean/Tests/`.

### 11.1 Initial position

* The initial position has 192 pieces, 96 per side, of 50 kinds, with the counts of section 3.2. It is symmetric under a 180° rotation.
* Legal moves in the initial position: **79** (the same number for Gote if Gote were to move). None captures or promotes. Breakdown: pawns 17 (the pawns on files 14 and 6 are blocked by the go-betweens), angry boars 8, go-betweens 6, dragon horses 6, evil wolves 6, stone generals 4, iron generals 4, lion dog 3 (`10m10j`, `10m13j`, `10m7j`), Chinese cock 3, donkeys 2, Buddhist devil 2, Guardian of the Gods 2, old rats 2, blind bears 2, reverse chariots 2, ferocious leopards 2, earth generals 2, copper generals 2, wrestler 1, kirin 1, coiled serpent 1, reclining dragon 1.
* In the initial position the only pawns not protected by a friendly piece are those on `16k` and `4k` (Sente) and `16f` and `4f` (Gote), in front of the side fliers.
* The opposing capricorns stand on squares of opposite colour, and so do the opposing bishops and the opposing flying dragons. They can never capture each other while they stay unpromoted and unconverted. (A gold general, Buddhist spirit or teaching king reaches squares of both colours.)
* The fastest win takes three moves of one side. After `9k9j 19f19g 10l4f 19g19h` (Sente opens the diagonal and captures the pawn on `4f` with the free king; Gote makes two irrelevant pawn moves), Gote cannot capture the free king on `4f`, and Sente wins with any of `4f4g`, `4f4h`, `4f4i`, `4f4j`, `4f7i`, `4f8j`, `4f9k`, `4f10l`, `4f2h`, `4f1i`. The exits `4f5g`, `4f6h` and `4f3g` do not win, because Gote can capture the free king there. No side can win in fewer than three of its own moves.
* Perft from the initial position. Perft(d) counts the move sequences of length d. A finished game has no legal moves and is not expanded, so a game that ends before ply d contributes nothing to Perft(d); a move that ends the game at ply d is counted. Repetition is ignored.

  | Depth | Perft |
  |---|---|
  | 1 | 79 |
  | 2 | 6,241 |
  | 3 | 510,894 |
  | 4 | 41,823,861 |

  The numbers are the same under all four option settings. No game from the initial position ends within four plies, so these values do not depend on how finished games are counted; example 12 of section 11.3 does.

### 11.2 Igui

* A lion with capturable enemy pieces on all 24 squares within distance 2 has 24 igui of one piece and 44 igui of two pieces. There are 56 ordered pairs (A, B); in 12 of the 44 pairs both pieces are adjacent to the lion and to each other, so both orders describe the same capture (section 10.3).
* A lion dog with capturable enemy pieces on the first three squares in all eight directions has 8 × 7 = 56 igui.

### 11.3 Rule examples

Each example is a set-up position with Sente to move.

1. `19/19/19/19/19/19/19/9LIpaLD7/19/19/19/19/19/19/19/19 b - 1`: `10h9h10h` and `8h9h8h` are both legal. They are two moves with the same resulting position (section 10.3).
2. `19/19/19/19/19/19/19/9+DSgb8/19/19/19/19/19/19/19/19 b - 1`: the Buddhist spirit captures the go-between by igui, `10h9h10h`. The displacement `10h9h` is illegal (sections 6.3, 7.4).
3. `19/19/19/19/19/19/19/9+ds9/9+ds9/9LD9/19/19/19/19/19/19 b - 1`: `10j10i10h10j+` captures two Buddhist spirits and leaves one, the converted lion dog (section 7.2).
4. `19/19/19/19/19/19/9dsdv8/9LI9/19/19/19/19/19/19/19/19 b - 1`: `10h10g9g10h+` makes the lion a teaching king, `10h9g10g10h+` a Buddhist spirit. Both are legal (section 10.3).
5. `19/19/19/19/19/19/9papa8/9LI9/19/19/19/19/19/19/19/19 b - 1`: `10h10g9g10h` is legal; `10h9g10g10h` is not a legal move text (section 10.3).
6. `19/19/19/19/19/19/9pa9/8paLI9/19/19/19/19/19/19/19/19 b - 1`: the igui of both pawns is written `10h10g11h10h`, rank before file (section 10.3).
7. `19/19/19/19/19/10pa8/10gb8/10pa8/10GU8/19/19/19/19/19/19/19 b - 1`: the Guardian of the Gods has exactly four moves to `9f`: `9i9f`, `9i9h9f`, `9i9g9f`, `9i9h9g9f`. Capturing the go-between on the way is allowed (sections 4, 7.4).
8. `19/19/19/19/19/10gb8/19/10pa8/10GU8/19/19/19/19/19/19/19 b - 1`: neither `9i9f` nor `9i9h9f` is legal, because a go-between stands on the landing square.
9. `19/19/19/19/19/10pa8/19/10ds8/10GU8/19/19/19/19/19/19/19 b - 1`: `9i9h9f+` turns the Guardian of the Gods into a Buddhist spirit, although the pawn on `9f` is captured last. `9i9f` jumps the dark spirit and changes nothing (section 7.2).
10. `19/19/19/19/19/19/19/9gb9/9LI9/19/19/19/19/19/19/19 b - 1`: the lion has the leap `10i10g`, which leaves the go-between where it is, and the igui `10i10h10i`. No move jumps the go-between and captures it (section 7.4).
11. `18ki/19/19/19/19/19/9dv9/9ds9/19/19/19/19/19/19/19/9+KI9 b - 1`: `10p10h+` is legal. The emperor becomes a Buddhist spirit, which the deva on `10g` cannot capture (section 7.3). With `win_rule = royal` the emperor is not converted, the deva can capture it, and the move is illegal.
12. `18pa/19/19/19/19/9CA9/19/19/19/19/19/19/19/19/19/19 b - 1`: `10f11g` wins by escape. `10f12f`, which turns on `11g` outside the camp and ends inside it, does not (sections 5, 9.1). Perft from this position is 151, 55 and 8,285 for depths 1 to 3. Of the 151 first moves, 95 win by escape, and `10f1a` captures Gote's only piece, so that Gote has no legal move and loses. These 96 moves end the game and contribute nothing to the greater depths (section 11.1).
13. `18pa/19/9HM9/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1`: `10c12h` wins by escape; `10c12a` does not.
14. `18ki/19/19/19/19/19/9FK9/19/19/19/19/19/19/19/19/19 b - 1`:
    * after `10g10h 1a2a 10h10g 2a1a` played three times, the start position has occurred four times and the game is a draw at the twelfth move (section 9.3);
    * in `10g10h 1a2a 10h10g 2a1a 10g10h 1a2a 10h10g 2a1a 10g10h 1a2a 10h10e 2a1a 10e10h` the last move is an escape that also brings about a position for the fourth time. Sente wins (section 9.3).
15. `LC18/19/19/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1` and `18RH/19/19/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1`: Sente has no legal move and loses (sections 8.3, 9.3).
16. `18ki/19/19/19/19/19/9dv9/9ds9/19/9+KI9/19/19/19/19/19/9ro9 b - 1`: the emperor on `10j` stands between the rook on `10p` and the squares `10i` and `10h`. The move `10j10i` and the capture `10j10h` are illegal under both win rules: once the emperor has left `10j`, the rook can capture on those squares. With the default options `10j10g+` is legal: the emperor becomes a teaching king, which the dark spirit cannot capture, and the dark spirit on `10h` blocks the rook (section 7.3).

## Appendix A. Decision log

Confidence: **A** stated in a recent Takami-laboratory publication (2018 or later); **B** inherited from the laboratory's 2017 paper; **C** taken from another source; **D** no source decides it, chosen here. Details and references are in `Specification.md`.

| # | Point | Adopted | Conf. | Alternative |
|---|---|---|---|---|
| 1 | Board | 19 files × 16 ranks | A | 19×19 (2017 paper, Shogitter, Wikipedia) |
| 2 | Rank `n` of the set-up | Evil wolves on files 14 and 6, blind bears on 12 and 8 | A | Exchanged in the 2017 paper and Shogitter |
| 3 | Movements revised in 2018: `CL`, `CC`, `RD`, `SI`, `DV`, `DS` | The spring-2018 diagram | A | The 2017 movements. The `SI` and `RD` revisions were not in the laboratory software in 2018 |
| 4 | Movement of the angry boar | step: F, B, L, R (inferred from a 2019 paper; equals the go-between) | D | step: F, L, R (2017 paper and the 2018 diagram) |
| 5 | Promoted forms of the revised walkers | Slide where the revised piece steps | D | Keep the 2017 directions |
| 6 | Promotion by entering or leaving the enemy camp; which pieces are enter-type and exit-type | Section 8.1 | A (`SF`, `TI` by analogy: D) | Promotion on capture (option `capture`) |
| 7 | Promotion compulsory | Yes | D | Optional |
| 8 | Exit-type promotion at any later exit | Yes | D | Only on the move after entering |
| 9 | Enemy camp | Six ranks | A | — |
| 10 | Deciding pieces | Seven kinds | A | Five kinds (an earlier laboratory paper) |
| 11 | Escape at any time after entering | Yes | D | Only on the next turn (the wording of the newest source) |
| 12 | Safe escape square | The opponent has no capturing move at all | D | — |
| 13 | Capturing the king does not end the game | Yes (option `royal` restores it) | A; the prince D | — |
| 14 | Lion and lion dog capture only by igui | Yes | A | Capture by moving too (2017 paper) |
| 15 | Igui range | The squares reachable by odori; 2 pieces (lion), 3 pieces (lion dog) | D | Adjacent squares only |
| 16 | Lion and lion dog leap over enemy pieces | Yes | D | No |
| 17 | Odori over an enemy piece | Mover chooses capture or jump | D | Capture compulsory |
| 18 | Go-between | Cannot be displaced; captured by igui or an odori jump | A | Igui only (earlier), no restriction (2017) |
| 19 | Conversion to Buddhist spirit and teaching king | Kept, with no exemption under `escape` | B; exemption D | Dropped |
| 20 | Movement of Buddhist spirit and teaching king | Lion or lion dog plus free king; lion parts capture by igui only | C; igui-only D | Lion parts also capture by moving |
| 21 | Emperor | Any unattacked square; enemy emperor's attack ignored | B, C, D | — |
| 22 | Hook move | Second leg perpendicular, optional; no pass | C, D | — |
| 23 | Two go-betweens on a file | Not restricted | D | Forbidden (Shogitter) |
| 24 | No legal move; repetition | Loss; draw at the fourth occurrence, the start position counting as the first | C; counting the start position D | — |
| 25 | `royal`: royal pieces | King, emperor, prince | D | Shogitter: the emperor is not royal |
| 26 | `capture`: scope | Only the timing follows Shogitter; promoted forms and movements stay as here; `HM` and `CA` promote to gold | D | Shogitter also promotes lion and lion dog and uses other promoted forms for kirin and phoenix |
| 27 | Igui of an unpromoted go-between by a Buddhist spirit or teaching king | Allowed, as for the lion and lion dog | D | Only the lion-type pieces |
| 28 | Emperor that is converted by its own capture | The safety test is made on the completed move, that is, on the converted piece | D | The test is made as if the piece were still an emperor |
| 29 | A winning move that also repeats a position for the fourth time | The win counts | D | Draw |

## Appendix B. Conventions added by this document

`Specification.md` records the rules as collected from the sources. The following points are not spelled out there and are fixed here so that implementations agree.

1. Promotion and the escape win depend only on the start and final squares of a move (sections 5, 8.1, 9.1). Only a capricorn can cross the edge of the enemy camp twice in one move: a capricorn move that starts and ends inside the camp has not left it, and one that starts and ends outside has not entered it. In practice this matters for the escape win only, because the capricorn never promotes under `camp` and the camp plays no part under `capture`.
2. An enter-type piece promotes on any move that *ends* inside the enemy camp, which also covers set-up positions (section 8.1).
3. Conversion takes precedence over promotion, and a converted deciding piece does not win on that move (sections 7.2, 9.1).
4. Exact geometry of igui (section 6.3) and the equivalence of the lion move to a leap to any empty square within distance 2 (section 6.1).
5. The order of capture and the canonical written form of moves (sections 10.2, 10.3), including the use of `+` for conversion. A move is identified by its written form, so moves of different pieces are different moves even when they lead to the same position.
6. The emperor cannot stay where it is. "Can capture" is defined through the moves allowed by sections 4–8, without regard to the end of the game (sections 7.3, 9.4).
7. `+HM` and `+CA` are valid SFEN codes only with `promotion = capture` (section 10.1).
8. Under `royal`, a position in which a side has no royal piece is a finished game (section 9.2). In a set-up position this rule is applied before the no-legal-move rule (section 9.3).
9. The ply limit and the no-deciding-piece adjudication are engine settings, not rules (section 9.5).
10. After a move the end-of-game conditions are tested in a fixed order: win, repetition, no legal move (section 9.3).
11. The position before the first move counts as an occurrence for repetition (section 9.3).
12. The emperor's safety test is made on the completed move, after conversion and promotion (section 7.3).
13. Of the spirit pieces captured in one move, the last decides the conversion; other captured pieces play no part (section 7.2).
14. Igui captures an unpromoted go-between whichever piece makes it, and only an odori move captures a jumped piece (sections 6.3, 7.4).
15. "Attacked" and "protected" are defined with an ordinary enemy piece (section 9.4).
16. The exact list of immobile pieces (section 8.3).
17. SFEN field separators, the syntax of the move number, and what a move parser accepts and rejects (sections 10.1, 10.2).
18. The perft convention: a game that ends before ply d contributes nothing to Perft(d); repetition is ignored (section 11.1).
19. The two groups of spirit pieces (section 7.2).

## Appendix C. Differences from the commonly known rules

The commonly known rules are those of Japanese and English Wikipedia and of Shogitter (rule 61, as implemented in `na2hiro/haitaka-variants`).

* **Board.** 19×16 here; 19×19 there.
* **Winning.** Here a deciding piece escapes from the enemy camp; there the king and prince are captured (option `win_rule = royal`).
* **Promotion.** Here by entering or leaving the enemy camp; there on capture (option `promotion = capture`).
* **Lion and lion dog.** Here they capture only by igui and never promote. Shogitter lets them capture by moving, applies the chu shogi lion-trading rules to the lion, and promotes both.
* **Hook mover and capricorn.** Here they never promote under the default; there they promote to gold general.
* **Go-between.** Here it steps in four directions and cannot be captured by displacement; there it steps forward and backward and is an ordinary piece.
* **Odori.** Here the knight, kirin, phoenix, violent ox, flying dragon, Guardian of the Gods, wrestler, Buddhist devil, she-devil and donkey move by odori. Shogitter gives them leaps or limited slides.
* **Other movements.** 22 kinds of unpromoted pieces move differently from Shogitter; `Specification.md` section 8.2 lists them.
* **Emperor.** Royal here under `royal`; not royal in Shogitter.
* **Set-up.** The evil wolves and blind bears are exchanged.

## Appendix D. Changes since version 0.3

### Version 0.4

Version 0.3 was written as an executable Lean 4 model (`lean/`), and the 29 findings of that work are listed in `lean/FINDINGS.md`. Kinds: **C** contradiction, **G** gap, **R** reading forced, **E** editorial. This table says how each finding is resolved here. F24, F26 and F27 concern only `Specification.md` and are fixed there.

| # | Kind | Subject | Resolution | Section |
|---|---|---|---|---|
| F1 | C | "Same move iff same position" fails for two different pieces | A move is identified by its written form; moves of different pieces are different | 10.3 |
| F2 | C | Igui of a go-between by a Buddhist spirit or teaching king | Allowed | 6.3, 7.4 |
| F3 | C | "A Buddhist spirit or teaching king never disappears" | Sentence replaced; made exact in 0.4.1 (F31) | 7.2 |
| F4 | C | A winning move that is also the fourth occurrence | The win counts; order of tests stated | 9.3 |
| F5 | C | No royal piece and no legal move in a set-up position | The no-royal rule is applied first | 9.3 |
| F6 | R | Does "can capture" look at the end of the game? | No: only sections 4–8 | 9.4 |
| F7 | G | Emperor's safety test after a conversion | Made on the completed move | 7.3 |
| F8 | G | Does the start position count for repetition? | Yes | 9.3 |
| F9 | G | Syntax of the move number | Positive integer, at most 9 digits, no sign or leading zero | 10.1 |
| F10 | G | Field separators | One or more spaces; outer spaces ignored | 10.1 |
| F11 | G | What the move parser accepts | Canonical form with or without `+`; everything else rejected | 10.2 |
| F12 | R | Lion igui of two pieces: pairs and order | Unchanged; counts added as test values | 6.3, 11.2 |
| F13 | R | Odori: subsets, go-between, spirit pieces | Stated explicitly | 4 |
| F14 | R | "Attacked", "protected", "ordinary enemy piece" | Defined | 7.3, 9.4 |
| F15 | R | Hook moves through the enemy camp | Convention reworded: only the capricorn is concerned | B.1 |
| F16 | E | "For steps 2–4 only the following matter" | Limited to steps 2 and 3 | 5 |
| F17 | E | Code of a converted piece | Exception stated | 3.1 |
| F18 | E | "Enemy go-between" without "unpromoted" | Fixed | 7.3 |
| F19 | E | "Conversion can happen to any piece" | Exemption mentioned | 8 |
| F20 | E | Rule 1 does not mention odori | "In any way" | 7.2 |
| F21 | E | "Can never capture each other" | Only while unpromoted and unconverted | 11.1 |
| F22 | E | Which pieces become immobile | Exact list | 8.3 |
| F23 | E | Version number | 0.4 | header |
| F25 | C | Are spirit pieces captured by odori? | Yes, by any piece other than a spirit piece | 4, 7.2 |
| F28 | R | "The piece captured last decides" | The last captured spirit piece decides | 7.2, 10.2 |
| F29 | E | "Odori pieces" include the lion and lion dog | "Odori group"; only an odori move captures a jumped piece | 3.2, 7.4 |

F7 and F28 are points on which two independent implementations of version 0.3 took different readings. Examples 9 and 11 of section 11.3 test them.

### Version 0.4.1

A second pass of the Lean work, on version 0.4, gave six more findings. None of them changes a rule.

| # | Kind | Subject | Resolution | Section |
|---|---|---|---|---|
| F30 | C | The explanation of the emperor rule ignored lines opened when the emperor leaves its square | Restated with the start square empty | 7.3, 11.3 (example 16) |
| F31 | C | "A spirit piece of the same group appears"; "group" was not defined | Groups defined; consequence restated | 7.2 |
| F32 | R | How perft counts finished games | A game that ends before ply d contributes nothing | 11.1, 11.3 (example 12) |
| F33 | E | Verification marks in section 11 out of date | Marks removed; the status is kept in `lean/NOTES.md` | 11 |
| F34 | E | F3 was called resolved while its replacement was inexact | Resolved with F31 | 7.2 |
| F35 | E | "A spirit piece" on an intermediate square | "An enemy spirit piece" | 4 |

### Version 0.4.2

A third pass, on version 0.4.1, proved the restatement of the emperor rule (section 7.3) and the statements on the two groups of spirit pieces (section 7.2). It gave one finding, F36: example 12 of section 11.3 said that 95 of the 151 first moves win at once. In fact 96 moves end the game, 95 by escape and one by leaving Gote without a legal move. The example is corrected; no rule and no test value changed.
