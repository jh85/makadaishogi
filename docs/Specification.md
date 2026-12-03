# Maka Dai Shogi (摩訶大将棋) — Provisional Specification v0.3

Step 1 of the project: rule collection, following the recent version of the Takami laboratory.

English translation of the Japanese specification v0.4.2 (2026-12-02), which includes the results of the Lean 4 check of the rules (section 9.7). The Japanese document is the original; this file is meant for coding agents and developers. The rules alone, without sources and reasoning, are in `RULES.md` (version 0.4.2), which is normative where the two files differ.

## 1. Purpose of this document

This is a provisional specification of the playing rules of Maka Dai Shogi. It gives top priority to the recent publications of the Takami laboratory (2018 and later). Points that the recent publications do not settle are inherited from the 2017 reconstruction paper (PDF2017). Points that no source settles are marked "unknown" and given a provisional rule (section 9). Version 0.3 adds what was read from the figures that v0.2 could not read (the initial set-up diagrams, the spring-2018 piece movement diagram and the promotion table). Differences from PDF2017 are in section 8.1 and changes since v0.2 in section 8.4.

| Short name | Source | Used for |
|---|---|---|
| IIARS15 | [Yamamoto and Takami, "大型将棋4種のルール復刻の現状" (current state of the rule reconstruction of four large shogi variants)](https://iiiar.org/iiars/doc/iiars_workshop15_2_4.pdf), 15th IIARS workshop; its newest reference is from 2024 | Board, initial set-up diagram (Fig. 3), winning condition, igui, go-between |
| IIARS17 | [Takami, "原摩訶大将棋の復刻および同時手番制の試み" (reconstruction of proto-Maka Dai Shogi and a trial of simultaneous moves)](https://iiiar.org/iiars/doc/iiars_workshop17_3_3.pdf), 17th IIARS workshop | Confirmation of the deciding pieces |
| Nawaten2024 | [Graduation research page of the Takami laboratory](https://2024.nawaten.online/project/4072) (なわてん 2024) | Top priority. Page of academic year 2024; the full text and figures were read. Deciding pieces, go-between, promotion table, initial set-up diagram of the laboratory software |
| Blog | Takami laboratory "摩訶大将棋のブログ": [04](https://www.takami-lab.jp/%E6%91%A9%E8%A8%B6%E5%A4%A7%E5%B0%86%E6%A3%8B%E3%81%AE%E3%83%96%E3%83%AD%E3%82%B0-04/) (2016–2019), [05](https://www.takami-lab.jp/%E6%91%A9%E8%A8%B6%E5%A4%A7%E5%B0%86%E6%A3%8B%E3%81%AE%E3%83%96%E3%83%AD%E3%82%B0-05/) (2020–2022), [post 274](https://www.takami-lab.jp/makadaishogi-190614/), [02](https://www.takami-lab.jp/%E6%91%A9%E8%A8%B6%E5%A4%A7%E5%B0%86%E6%A3%8B%E3%81%AE%E3%83%96%E3%83%AD%E3%82%B0-02/) (2013–2014) | Promotion (post 255), board (posts 243, 245, 247), igui (posts 229, 274), revision of piece movements (posts 227, 229, 232; the figure in post 232 is the spring-2018 movement diagram) |
| Paper2019 | [高見・中根・木子・原, "呪術としての大型将棋に関する考察" (a study of large shogi as ritual)](https://oecu.repo.nii.ac.jp/record/293/files/02-%E9%AB%98%E8%A6%8B%E5%8F%8B%E5%B9%B8%E5%85%88%E7%94%9F.pdf) | Board, list of pieces whose movement was revised |
| Intro articles | [Laboratory introduction at Nawaten 2019](https://nawaten.main.jp/archives/3250), [interview by Itsutsu](https://www.i-tsu-tsu.co.jp/blog/maka-shogi/) | Supporting evidence for the winning condition and the extent of the enemy camp |
| PDF2017 | [Takami, Nakane and Hara, "摩訶大将棋の復刻" (reconstruction of Maka Dai Shogi), 2017](https://oecu.repo.nii.ac.jp/record/236/files/ningen19-05.pdf) | Inherited where the recent publications are silent: movements of the unrevised pieces and the promoted pieces (Figs. 3, 4 and 8) |
| Shogitter | [Rules](https://shogitter.com/rule/%E6%91%A9%E8%A8%B6%E5%A4%A7%E5%A4%A7%E5%B0%86%E6%A3%8B), [piece movements](https://shogitter.com/rule/%E6%91%A9%E8%A8%B6%E5%A4%A7%E5%A4%A7%E5%B0%86%E6%A3%8B/koma), reference engine [haitaka-variants](https://github.com/na2hiro/haitaka-variants) | Filling in details, comparison |
| Report2016 | [Annual report of the Nakayama Foundation (Takami)](https://www.nakayama-zaidan.or.jp/report/h27/b-8.pdf) | History of the go-between rule |
| daishogi | `docs/FORMAT.md` and `docs/SFEN-DESIGN.md` of [jh85/daishogi](https://github.com/jh85/daishogi) | SFEN conventions |

Each rule carries a confidence label.

- **A**: stated in a recent publication (2018 or later).
- **B**: not in the recent publications; inherited from PDF2017.
- **C**: filled in from another source (the 2013 blog, Shogitter and so on).
- **D**: unknown. No source settles it, so a provisional rule was chosen.

The figures that v0.2 could not read were opened in a browser and read: Fig. 3 of IIARS15 (initial set-up), the initial set-up diagram and the table of unpromoted and promoted pieces in Nawaten2024, and the piece movement diagram in post 232 of Blog 04 (the spring-2018 version). Nawaten2024 states as settled the two points that IIARS15 called "under consideration" (the status of the hook mover and capricorn, and whether a go-between can be captured by odori), so it is treated as newer than IIARS15. Two sources are still unread.

- The 2019 book 『摩訶大将棋の復刻』 (Osaka University of Commerce, Institute of Amusement Industry Studies, research series vol. 19). It exists only on paper. IIARS15 refers to it for details.
- Professor Takami's YouTube videos, which IIARS17 cites as the introduction to the rules.

### Terms used in this translation

| Term | Japanese | Meaning |
|---|---|---|
| Sente, Gote | 先手, 後手 | The side that moves first, and the other side |
| File, rank | 筋, 段 | Column and row of the board |
| Walker | 歩き駒 | A piece that only steps one square |
| Runner | 走り駒 | A sliding piece |
| Odori piece | 踊り駒 | One of the 12 kinds of the odori group (section 3). Ten of them move by odori; the lion and lion dog have moves of their own (section 5) |
| Odori | 踊り | "Dance": a move of exactly n squares made as n single steps, which can jump pieces and capture the enemy pieces it passes (section 5.1) |
| Igui | 居喰い | Capturing without moving (sections 5.2 and 5.3) |
| Non-promoting | 不成 | A piece with no promoted form |
| Deciding piece | 勝敗を決める駒 | A piece that can win the game under the default winning condition |
| Enemy camp | 敵陣 | The six ranks on the opponent's side |
| Free piece | 奔駒 | A promoted walker whose name starts with 奔; it slides where the unpromoted piece stepped |
| Attack | 利き | A piece attacks a square if it could capture a piece standing there |

Directions are written from the point of view of the piece's owner: `F` forward, `B` backward, `L` left, `R` right, and the diagonals `FL`, `FR`, `BL`, `BR`. The Japanese document writes them as arrows (↑ is `F`).

## 2. Board and initial set-up

The board has 19 files and 16 ranks. There are 50 kinds of pieces and 96 pieces per side, 192 in all (A, IIARS15). Four ranks separate the two rows of pawns. The go-betweens stand on the outer two of them, and the two empty ranks in the middle separate the go-betweens (A, Blog 04 posts 245 and 247).

The arrangement of the seven ranks of each side was read from Fig. 3 of IIARS15 and from the initial set-up diagram of the laboratory software shown in Nawaten2024 (A). The two diagrams agree. They differ from Fig. 1 of PDF2017 in exactly one point: on rank `n` the evil wolf and the blind bear are exchanged. In the recent version the evil wolves stand on files 14 and 6 and the blind bears on files 12 and 8. This arrangement also agrees with the following statements in the text.

- The opposing capricorns stand on squares of opposite colour, and so do the opposing bishops and the opposing flying dragons. Pieces of the same kind can never capture each other while they stay unpromoted and unconverted (IIARS15). This holds on a board 16 ranks deep and fails on one 19 ranks deep.
- In the initial position no piece attacks the square in front of the side flier, and that square is attacked first (IIARS15). Nawaten2024 likewise says that no piece at all protects the pawns on Pf and Df (`16f` and `4f` in this document). A calculation confirms it: the only pawns not protected by a friendly piece are the two in front of the side fliers, and the diagonal of the opponent's free king points exactly at them.

The table shows Sente's seven ranks. Columns are files (19 on Sente's left, 1 on Sente's right) and rows are SFEN ranks (`p` is Sente's back rank). Gote's set-up is the same rotated by 180°. Gote occupies ranks `a`–`g`, and the two central ranks `h` and `i` are empty.

The laboratory software writes files as letters instead of numbers. File 1, on Sente's right edge, is `A`, and file 19, on Sente's left edge, is `S`. Ranks are `a`–`p` as in this document. The laboratory's "Nk" is `14k` here.

| Rank | 19 | 18 | 17 | 16 | 15 | 14 | 13 | 12 | 11 | 10 | 9 | 8 | 7 | 6 | 5 | 4 | 3 | 2 | 1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| j |  |  |  |  |  | GB |  |  |  |  |  |  |  | GB |  |  |  |  |  |
| k | PA | PA | PA | PA | PA | PA | PA | PA | PA | PA | PA | PA | PA | PA | PA | PA | PA | PA | PA |
| l | RO | LC | SM | SF | VM | BI | DH | DK | CA | FK | HM | DK | DH | BI | VM | SF | SM | RH | RO |
| m | DN |  | KN |  | VO |  | FD | BD | WR | LD | GU | SD | FD |  | VO |  | KN |  | DN |
| n |  | OR |  | AB |  | EW |  | BB | KR | LI | PH | BB |  | EW |  | AB |  | OR |  |
| o | RC |  | CS |  | CC |  | CL | FL | BT | DE | BT | FL | RD |  | OM |  | CS |  | RC |
| p | LA | EA | ST | TI | IR | CO | SI | GO | DV | KI | DS | GO | SI | CO | IR | TI | ST | EA | LA |

The cells are the piece codes of section 7. (The Japanese document uses one-character abbreviations here.)

The set-up is not left–right symmetric in the following places (files as seen by Sente).

| Rank | Left side | Right side |
|---|---|---|
| l | Left chariot (18), capricorn (11) | Hook mover (9), right chariot (2) |
| m | Buddhist devil (12), wrestler (11) | Guardian of the Gods (9), she-devil (8) |
| n | Kirin (11) | Phoenix (9) |
| o | Chinese cock (15), coiled serpent (13) | Reclining dragon (7), old monkey (5) |
| p | Deva (11) | Dark spirit (9) |

## 3. Pieces

The 50 kinds are 24 walkers, 14 runners and 12 odori pieces. The movements are those of Fig. 3 of PDF2017, with the seven kinds revised in the recent publications replaced (marked \* in the tables; see the end of this section). The promoted pieces and the timing of promotion follow the table in Nawaten2024 and Figs. 4 and 8 of PDF2017 (section 4). The codes are the SFEN codes of section 7.

Movement notation:

- **step**: move one square in that direction.
- **slide**: move any number of squares in that direction. The piece cannot pass over another piece.
- **odori2, odori3**: move exactly two or three squares in that direction. The piece cannot stop on a square in between. It jumps friendly pieces on the way and can capture enemy pieces on the way (section 5.1).

### Walkers (24 kinds)

All 24 promote when they enter the enemy camp (A, section 4). The free pieces and the bat, wizard stork and mountain witch slide in the directions in which the unpromoted piece stepped (B; checked for all 19 such pieces in Fig. 4 of PDF2017). The promoted forms of the pieces whose movement was revised are taken to slide in the new directions, by the same principle (D).

| Piece | 駒 | Code | Movement | Promoted piece | Promoted movement |
|---|---|---|---|---|---|
| Pawn | 歩兵 | `PA` | step: F | Gold general (金将) | step: F, B, L, R, FL, FR |
| Go-between | 仲人 | `GB` | step: F, B, L, R | Free goer (奔人) | slide: F, B, L, R |
| Earth general | 土将 | `EA` | step: F, B | Free earth (奔土) | slide: F, B |
| Stone general | 石将 | `ST` | step: FL, FR | Free stone (奔石) | slide: FL, FR |
| Tile general | 瓦将 | `TI` | step: B, FL, FR | Free tile (奔瓦) | slide: B, FL, FR |
| Iron general | 鉄将 | `IR` | step: F, FL, FR | Free iron (奔鉄) | slide: F, FL, FR |
| Copper general | 銅将 | `CO` | step: F, B, FL, FR | Free copper (奔銅) | slide: F, B, FL, FR |
| Silver general | 銀将 | `SI` | step: F, B, L, R, BL, BR \* | Free silver (奔銀) | slide: F, B, L, R, BL, BR |
| Gold general | 金将 | `GO` | step: F, B, L, R, FL, FR | Free gold (奔金) | slide: F, B, L, R, FL, FR |
| Deva | 提婆 | `DV` | step: F, B, L, R, FL, BL \* | Teaching king (教王) | see 5.5 |
| King | 玉将 | `KI` | step: all 8 | Emperor (自在王) | see 5.6 |
| Dark spirit | 無明 | `DS` | step: F, B, L, R, FR, BR \* | Buddhist spirit (法性) | see 5.5 |
| Drunk elephant | 酔象 | `DE` | step: F, L, R, FL, FR, BL, BR | Prince (王子) | step: all 8 |
| Blind tiger | 盲虎 | `BT` | step: B, L, R, FL, FR, BL, BR | Free tiger (奔虎) | slide: B, L, R, FL, FR, BL, BR |
| Ferocious leopard | 猛豹 | `FL` | step: F, B, FL, FR, BL, BR | Free leopard (奔豹) | slide: F, B, FL, FR, BL, BR |
| Coiled serpent | 蟠蛇 | `CL` | step: B, L, R, FL, FR \* | Free serpent (奔蛇) | slide: B, L, R, FL, FR |
| Reclining dragon | 臥龍 | `RD` | step: F, FL, FR, BL, BR \* | Free dragon (奔龍) | slide: F, FL, FR, BL, BR |
| Chinese cock | 淮鶏 | `CC` | step: F, L, R, BL, BR \* | Wizard stork (仙鶴) | slide: F, L, R, BL, BR |
| Old monkey | 古猿 | `OM` | step: B, FL, FR, BL, BR | Mountain witch (山母) | slide: B, FL, FR, BL, BR |
| Cat sword | 猫又 | `CS` | step: FL, FR, BL, BR | Free cat (奔猫) | slide: FL, FR, BL, BR |
| Evil wolf | 悪狼 | `EW` | step: F, L, R, FL, FR | Free wolf (奔狼) | slide: F, L, R, FL, FR |
| Blind bear | 盲熊 | `BB` | step: L, R, FL, FR, BL, BR | Free bear (奔熊) | slide: L, R, FL, FR, BL, BR |
| Angry boar | 嗔猪 | `AB` | step: F, B, L, R \* (inferred) | Free boar (奔猪) | slide: F, B, L, R |
| Old rat | 老鼠 | `OR` | step: F, BL, BR | Bat (蝙蝠) | slide: F, BL, BR |

### Runners (14 kinds)

The lance and the reverse chariot promote to gold general when they enter the enemy camp. The seven kinds from the rook to the right chariot promote to gold general when they enter the enemy camp and afterwards leave it. The hook mover, capricorn, dragon horse, dragon king and free king do not promote and are deciding pieces (A, Nawaten2024; sections 4 and 6).

| Piece | 駒 | Code | Movement | Promotes to | When |
|---|---|---|---|---|---|
| Lance | 香車 | `LA` | slide: F | Gold general (金将) | on entry |
| Reverse chariot | 反車 | `RC` | slide: F, B | Gold general (金将) | on entry |
| Rook | 飛車 | `RO` | slide: F, B, L, R | Gold general (金将) | on exit |
| Bishop | 角行 | `BI` | slide: FL, FR, BL, BR | Gold general (金将) | on exit |
| Vertical mover | 竪行 | `VM` | slide: F, B; step: L, R | Gold general (金将) | on exit |
| Side mover | 横行 | `SM` | slide: L, R; step: F, B | Gold general (金将) | on exit |
| Side flier | 横飛 | `SF` | slide: L, R; step: FL, FR, BL, BR | Gold general (金将) | on exit (by analogy) |
| Left chariot | 左車 | `LC` | slide: F, FR, BL; step: L | Gold general (金将) | on exit |
| Right chariot | 右車 | `RH` | slide: F, FL, BR; step: R | Gold general (金将) | on exit |
| Hook mover | 鉤行 | `HM` | two rook moves in one turn (5.4) | does not promote | — |
| Capricorn | 摩羯 | `CA` | two bishop moves in one turn (5.4) | does not promote | — |
| Dragon horse | 龍馬 | `DH` | slide: FL, FR, BL, BR; step: F, B, L, R | does not promote | — |
| Dragon king | 龍王 | `DK` | slide: F, B, L, R; step: FL, FR, BL, BR | does not promote | — |
| Free king | 奔王 | `FK` | slide: all 8 | does not promote | — |

### Odori pieces (12 kinds)

The lion and the lion dog do not promote and are deciding pieces (A, section 6). The kirin, phoenix and knight promote when they enter the enemy camp. The other seven kinds promote to gold general when they have entered the enemy camp and then leave it (A, Nawaten2024; section 4).

| Piece | 駒 | Code | Movement | Promotes to | When |
|---|---|---|---|---|---|
| Lion | 師子 | `LI` | odori2 in all 8 directions, may change direction midway (5.2) | does not promote | — |
| Lion dog | 狛犬 | `LD` | odori3 in all 8 directions, straight only, may stop after 1 or 2 squares (5.3) | does not promote | — |
| Kirin | 麒麟 | `KR` | odori2: F, B, L, R; step: FL, FR, BL, BR | Lion (師子) | on entry |
| Phoenix | 鳳凰 | `PH` | odori2: FL, FR, BL, BR; step: F, B, L, R | Lion dog (狛犬) | on entry |
| Guardian of the Gods | 金剛 | `GU` | odori3: F, B, L, R; step: FL, FR, BL, BR | Gold general (金将) | on exit |
| Wrestler | 力士 | `WR` | odori3: FL, FR, BL, BR; step: F, B, L, R | Gold general (金将) | on exit |
| Buddhist devil | 羅刹 | `BD` | odori3: FL, FR; step: B, L, R | Gold general (金将) | on exit |
| She-devil | 夜叉 | `SD` | odori3: L, R; step: B, FL, FR | Gold general (金将) | on exit |
| Violent ox | 猛牛 | `VO` | odori2: F, B, L, R | Gold general (金将) | on exit |
| Flying dragon | 飛龍 | `FD` | odori2: FL, FR, BL, BR | Gold general (金将) | on exit |
| Knight | 桂馬 | `KN` | odori2: FL, FR | Gold general (金将) | on entry |
| Donkey | 驢馬 | `DN` | odori2: F, B; step: L, R | Gold general (金将) | on exit |

The piece names follow the spelling of PDF2017. Other sources write 獅子 for 師子 (lion), 摩𩹄 for 摩羯 (capricorn), 自在天王 for 自在王 (emperor), 猫刄 for 猫又 (cat sword) and 太子 for 王子 (prince).

### Pieces whose movement was revised in the recent publications (7 kinds)

The spring-2018 revision changed the movement of six kinds: coiled serpent, Chinese cock, reclining dragon, silver general, deva and dark spirit (A, Blog 04 posts 229 and 232). The new movements were read from the spring-2018 movement diagram in post 232. In that diagram the other 44 kinds move as in Fig. 3 of PDF2017.

| Piece | PDF2017 | Recent version (adopted) | Note |
|---|---|---|---|
| Coiled serpent (蟠蛇) | step: F, B, BL, BR | step: B, L, R, FL, FR | Same as the Chinese cock of PDF2017 |
| Chinese cock (淮鶏) | step: B, L, R, FL, FR | step: F, L, R, BL, BR | Vertical mirror image of the coiled serpent |
| Reclining dragon (臥龍) | step: F, B, L, R, BL, BR | step: F, FL, FR, BL, BR | Vertical mirror image of the old monkey; same as the silver general of PDF2017 |
| Silver general (銀将) | step: F, FL, FR, BL, BR | step: F, B, L, R, BL, BR | Vertical mirror image of the gold general; same as the reclining dragon of PDF2017 |
| Deva (提婆) | step: F, L, R, FL, BL | step: F, B, L, R, FL, BL | Straight back was added |
| Dark spirit (無明) | step: F, L, R, FR, BR | step: F, B, L, R, FR, BR | Straight back was added; left–right mirror image of the deva |
| Angry boar (嗔猪) | step: F, L, R | step: F, B, L, R (inferred) | The 2018 diagram still shows F, L, R; see the explanation below |

Two points need confirmation.

- In 2018 the revisions of the silver general and the reclining dragon were not yet in the laboratory's playing software, "Advanced Maka Dai Shogi" (Blog 04 post 227). It could not be confirmed which movement the current software uses (issue 1 in section 9).
- In the spring-2018 diagram the angry boar still steps F, L, R, as in PDF2017. Paper2019, however, lists the angry boar among the revised pieces and says that the cat sword and the angry boar are related by a 45° rotation. The cat sword steps FL, FR, BL, BR, so the angry boar steps F, B, L, R. This document adopts F, B, L, R. That is the same movement as the go-between, so the 24 walkers have 23 distinct movements. Post 232 also says that three more pieces were likely to change ("あと3駒、動きが変更となりそう"), and it is not known which pieces other than the angry boar changed (issue 2).

The revised movements satisfy every relation given in Paper2019: coiled serpent and Chinese cock, reclining dragon and old monkey, and drunk elephant and blind tiger are vertical mirror images; deva and dark spirit are left–right mirror images; cat sword and angry boar are related by a 45° rotation.

## 4. Promotion

Pieces promote by entering and leaving the enemy camp, not by capturing (A, Blog 04 post 255). A piece that becomes stronger by promoting promotes when it enters the enemy camp. A piece that becomes weaker by promoting promotes when it has entered the enemy camp and then leaves it (A, Nawaten2024).

The classification of each piece was read from the table of unpromoted and promoted pieces in Nawaten2024. The table colours the pieces that promote on leaving the camp and the non-promoting pieces, to set them apart from the rest. The table is for proto-Maka Dai Shogi (原摩訶大将棋), and the same page says that the rules of the two games are largely the same. The table writes the pieces corresponding to the dark spirit and the deva as 右将 and 左将; their promoted forms are 法性 (Buddhist spirit) and 教王 (teaching king). The side flier and the tile general do not exist in proto-Maka Dai Shogi and are not in the table, so they were filled in by analogy.

| Timing | Pieces | Promote to | Confidence |
|---|---|---|---|
| On entering the enemy camp (29 kinds) | The 24 walkers, lance, reverse chariot, knight, kirin, phoenix | Pawn, lance, reverse chariot and knight: gold general. Kirin: lion. Phoenix: lion dog. The others: a piece of their own (section 3) | A. The free tile of the tile general is from PDF2017 (B) |
| On leaving the enemy camp after entering it (14 kinds) | Rook, bishop, vertical mover, side mover, side flier, left chariot, right chariot, Guardian of the Gods, wrestler, Buddhist devil, she-devil, violent ox, flying dragon, donkey | Gold general | A. The side flier is by analogy with the side mover (D) |
| Never (7 kinds) | Free king, dragon king, dragon horse, lion, lion dog, hook mover, capricorn | —. They are the deciding pieces (section 6) | A. IIARS15 still listed the hook mover and capricorn as an open question |

Post 255 of Blog 04 says that walkers promote on entering, that runners and odori pieces promote on leaving, and that there are a few exceptions. Compared with the table, the exceptions are the five kinds lance, reverse chariot, knight, kirin and phoenix.

The details are as follows. Entries with confidence C or D are provisional.

| Point | Provisional rule | Confidence and basis |
|---|---|---|
| Extent of the enemy camp | The six ranks on the opponent's side, up to and including the rank where the opponent's pawns start. Ranks `a`–`f` for Sente, `k`–`p` for Gote | A. Nawaten2024 describes Gote's hook mover entering Nk (`14k`) as an intrusion into the enemy camp. Blog 02 post 58 (2013) says the same |
| Compulsory or optional | Compulsory. A piece that meets the condition always promotes | D |
| When "leaving the enemy camp" counts | Not only on the move after entering; the piece promotes whenever it later leaves | D. Nawaten2024 sets no time limit for promotion |
| King, drunk elephant, dark spirit, deva | Promote to emperor, prince, Buddhist spirit and teaching king on entering the enemy camp | A. They are in the table |
| A piece that captures a dark spirit, Buddhist spirit, deva or teaching king | The capturing piece becomes a Buddhist spirit or a teaching king (the rule of PDF2017 is kept) | B. The recent publications do not mention it |
| Promoting a second time | A promoted piece never promotes again, except for the change into Buddhist spirit or teaching king | C. Shogitter |
| Pieces that can no longer move | Allowed. Pawn, lance and knight become gold generals the moment they enter the enemy camp, so in a game only a free stone or free iron on the far rank, or a left or right chariot in its far corner, becomes immobile. `RULES.md` section 8.3 has the exact list | C |

## 5. Special pieces

The lion and the lion dog cannot capture by moving. They capture only by igui (A, IIARS15). This is the largest change from v0.1. The special lion rules of chu shogi (先獅子, protected lions, 付け喰い) are not used (B).

### 5.1 Odori

- An n-square odori is the repetition, n times, of a one-square step in the same direction (A, Blog 04 post 273). The piece can capture an enemy piece on the square where it lands, and at the same time the enemy pieces it jumped over (A, IIARS15).
- Friendly pieces on the way are jumped (B, PDF2017 note 8).
- Except for the lion dog and the lion, the piece can land only on the square exactly two, or exactly three, squares away (B). If that square holds a friendly piece, the move is not possible.
- Whether an enemy piece on the way can be jumped without being captured is unknown. The provisional rule is that the mover chooses, for each such piece, to capture it or to jump it (D).
- A piece cannot land on a square that holds an enemy unpromoted go-between. It can jump over the go-between and capture it (section 5.7).

### 5.2 Lion (`LI`)

- It moves by a two-square odori in any direction and may change direction midway. This is the same as two successive king moves, and it reaches the 24 surrounding squares (B).
- It cannot capture when it moves. It cannot enter a square that holds an enemy piece (A, IIARS15).
- Its only way of capturing is igui. Igui is a move that captures an enemy piece without moving (A, IIARS15). It can capture up to two pieces at once (A, Blog 04 post 229).
- The squares on which igui can capture are taken to be the squares the lion can reach by odori (D). Post 274 says "enemy pieces within its own range of movement"; post 229 and the 2019 introduction article say adjacent or surrounding pieces.
- Provisionally, igui is a move that chooses one odori path, captures one or two enemy pieces on that path, and leaves the lion on its square (D).
- Whether the lion can jump over enemy pieces when it moves is unknown. The provisional rule is that it can (D).
- A move that does not change the position (a pass) is not allowed (D).

### 5.3 Lion dog (`LD`)

- It moves by a three-square odori in any of the eight directions, in a straight line only. It may land after one, two or three squares, and it reaches 24 squares (B).
- Like the lion, it cannot capture when it moves and captures only by igui (A, IIARS15). It can capture up to three pieces at once (A, Blog 04 post 229).
- Provisionally, igui is a move that chooses one line, captures one to three of the enemy pieces on the first three squares of that line, and leaves the lion dog on its square (D).

### 5.4 Hook mover (`HM`) and capricorn (`CA`)

- The hook mover can make two rook moves, and the capricorn two bishop moves, in one turn (A, Blog 04 post 273). If the first move captures a piece, the second cannot be made (B).
- The second move must be at right angles to the first (C, Shogitter). The piece may stop after the first move.
- A move that returns to the starting square is not allowed (D).
- They do not promote. They are deciding pieces (A, Nawaten2024; sections 4 and 6).

### 5.5 Dark spirit (`DS`), deva (`DV`), Buddhist spirit and teaching king

- The four kinds dark spirit, Buddhist spirit, deva and teaching king cannot capture one another (A, Blog 04 posts 229 and 231). A Buddhist spirit or teaching king can leap over them (C, Blog 02 post 58). Pieces of other kinds capture them like any piece, including by an odori capture, and are then converted.
- The dark spirit promotes to Buddhist spirit and the deva to teaching king on entering the enemy camp (A, table in Nawaten2024).
- A piece that captures a dark spirit or a Buddhist spirit becomes a Buddhist spirit, and a piece that captures a deva or a teaching king becomes a teaching king, whatever kind of piece it is and wherever it happens (B). Because the king no longer decides the game, no exception is made when the capturing piece is a king or a drunk elephant (D). This change is called conversion (転生), to tell it apart from the promotion of section 4. A piece that converts does not also promote on that move.
- The movements of the dark spirit and the deva were revised in spring 2018; they can now also step straight back (A, section 3).
- The Buddhist spirit moves as lion plus free king and the teaching king as lion dog plus free king (C, Shogitter and Wikipedia). With the lion or lion-dog part of the movement they capture only by igui; with the free-king part they capture normally (D).
- If one move captures two or more pieces of these four kinds, the last of them to be captured decides what the capturing piece becomes. Other pieces captured on the same move play no part in the conversion (D).

### 5.6 Emperor and prince

- The king promotes to emperor and the drunk elephant to prince on entering the enemy camp (A, table in Nawaten2024). The movements of the emperor and the prince are not found in the recent publications and are kept as in PDF2017 (B).
- The king is no longer a piece that decides the game (section 6). Provisionally the king, emperor and prince are treated as ordinary pieces (D).
- The emperor can move to any square of the board that no enemy piece attacks (B). It can capture an enemy piece that is not protected (C, Shogitter). Attacks are judged in the position after the move, and attacks by the enemy emperor are not counted (D). The position after the move is the one after conversion and promotion, in which the emperor's start square is empty; an enemy attack that passes through that square counts. Under the default winning condition the emperor is converted like any other piece, so when it captures a dark spirit or one of the other three kinds and changes into a Buddhist spirit or teaching king, attacks by enemy pieces of the four kinds are not counted, because the four kinds cannot capture one another (D).
- The prince steps one square in any of the eight directions (B).

### 5.7 Go-between (`GB`)

- It steps one square forward, backward, left or right (B). On entering the enemy camp it promotes to free goer, which slides forward, backward, left and right (promotion: A, table in Nawaten2024; movement: B).
- No piece can move onto the square of an enemy unpromoted go-between. A go-between can be captured only by the igui of a lion or lion dog, or by a piece that passes over it with an odori move (A, Nawaten2024). The Buddhist spirit and teaching king have the same igui, and this document lets them capture a go-between with it as well (D). At the time of IIARS15 only igui was allowed, and jumping was under consideration.
- Once promoted to free goer it can be captured normally (A, Blog 04 post 229).

### 5.8 Knight, kirin and phoenix

- The knight moves by a two-square odori diagonally forward. It does not move like the knight of modern shogi (B). Recent posts confirm that it is an odori piece that can capture the piece it jumps (A, Blog 05 post 287).
- The kirin and the phoenix are not pieces that merely jump. They are odori pieces that can capture the piece they jump (A, Blog 04 post 229).

## 6. Winning, restrictions and repetition

A side wins at the moment one of its non-promoting pieces, having entered the enemy camp, moves out to a square outside the enemy camp that no enemy piece attacks (A, IIARS15, Nawaten2024). Nawaten2024 gives an example: Gote's hook mover enters Sente's camp at Nk (`14k`), and if Sente can neither capture this hook mover nor prevent its escape, Gote wins. The same page explains this way of winning as a non-promoting piece fulfilling the condition for promotion. A side does not lose when its king is captured (A). The source that says so explicitly is the 2019 introduction article, which states that the rule is not "you lose when your king is taken". Blog 04 post 274 (June 2019, a description of the laboratory's playing software) also says that the deciding pieces are the non-promoting pieces and not the king. IIARS15 and Nawaten2024 give this escape as the only winning condition and do not say what happens when a king is captured (issue 7 in section 9).

If Gote does not defend, Sente's free king can win in three moves at the earliest: advance the pawn on `9k` (or `11k`) to open the diagonal, capture the pawn on `4f` (or `16f`) and so enter the enemy camp, then move out to a safe square outside the camp. This is the line behind the "win in three moves" of the introduction article. IIARS15 also says that games of Maka Dai Shogi are often decided very early in the opening, and gives the square in front of the side flier as the reason.

| Item | Provisional rule | Confidence and basis |
|---|---|---|
| Deciding pieces | Seven kinds: free king, dragon king, dragon horse, lion, lion dog, hook mover, capricorn | A. Nawaten2024. IIARS15 had five kinds and listed the hook mover and capricorn as an open question |
| A lion or lion dog that is a promoted kirin or phoenix | Not a deciding piece | A. IIARS17 says that counting them is where proto-Maka Dai Shogi differs from Maka Dai Shogi |
| The move that enters the enemy camp | May or may not capture | D |
| When the escape must happen | Any time after entering the enemy camp | D. Nawaten2024 says "leave the enemy camp on the next turn" (「次の手番で敵陣から出て」). IIARS15 gives no timing |
| The escape square is attacked | No win; the game continues. The piece is now outside the enemy camp and has to enter it again | D |
| King and prince | The game does not end when they are captured | A for the king; D for the prince |
| Pieces in hand | None. Captured pieces are removed from the game | A. Nawaten2024 |
| No legal move | The side to move loses | C. Shogitter |
| Repetition | Draw when the same position occurs for the fourth time | C. daishogi repository |
| Move limit | Undecided. Capturing the king does not end the game, so self-play needs a limit or a draw rule | D |
| Two go-betweens on one file | No restriction | D. Shogitter forbids it |
| Passing | Not allowed | D |
| Turns | The sides move alternately, one move each, Sente first | C |

The Takami laboratory has also tried simultaneous moves in proto-Maka Dai Shogi (IIARS17). This specification covers alternating moves only.

### 6.1 Option: winning condition

The implementation lets the winning condition be chosen from two settings. The default is `escape`. Promotion, piece movements, board and initial set-up are the same under both.

| Setting | Result | Basis |
|---|---|---|
| `escape` (default) | The rule of this section. The side one of whose seven non-promoting kinds enters the enemy camp and moves out to a safe square outside it wins. The game goes on when a king or prince is captured | Recent version of the Takami laboratory (IIARS15, Nawaten2024) |
| `royal` | The side that has lost all its royal pieces loses. An escaping non-promoting piece does not win | Rule 2 of PDF2017. Shogitter also has the rule of capturing king and prince |

The board stays 19 files by 16 ranks under `royal` as well (decided in December 2026). While the Takami laboratory used the win by capturing the king, its board was 19×19 up to PDF2017. The laboratory changed the board to 19×16 in July 2018 (Blog 04 posts 242 and 243), and the win by capturing the king was still in its rules in January 2019 (post 258). The king stopped being a piece that decides the game in June 2019 (post 274). The grounds for 19×16 are the distance between the rows of pawns and the correspondence with the street grid of Heian-kyō (posts 245 and 247); they have nothing to do with the winning condition. With the board unchanged, the two winning conditions can be compared under the same conditions. If the same game as Shogitter's is wanted, the piece movements and the initial set-up differ as well as the board, so it should be provided as a separate preset and not through this setting.

Details when `royal` is selected:

- The royal pieces are the king `KI`, the emperor `+KI` and the prince `+DE` (D). Shogitter does not count the emperor (自在天王) as royal: there, a king that captures a piece becomes an emperor, and its side then loses unless it has a prince. That treatment is not adopted.
- A side wins at the moment it has captured all the opponent's royal pieces. While one remains, the game continues.
- There is no check rule. A player may leave a royal piece where it can be captured (as in the daishogi and tenjikushogi repositories).
- A king, emperor, prince or drunk elephant that captures a dark spirit, Buddhist spirit, deva or teaching king does not become a Buddhist spirit or teaching king (D). This keeps royal pieces from being lost through that rule; Shogitter likewise exempts king, prince and drunk elephant.
- No legal move, repetition and the move limit are handled as under the default.
- The promotion method is chosen separately (section 6.2). With the default `camp`, the hook mover and capricorn do not promote, and do not become gold generals when they capture.

### 6.2 Option: promotion method

The promotion method can also be chosen from two settings. The default is `camp`. It is chosen independently of the winning condition (section 6.1).

| Setting | When a piece promotes | Basis |
|---|---|---|
| `camp` (default) | The rule of section 4: on entering the enemy camp, or on leaving it after entering | Recent version of the Takami laboratory |
| `capture` | The moving piece always promotes on a move that captures an enemy piece. A move that captures nothing never promotes, and entering or leaving the enemy camp has no effect | Shogitter, Japanese Wikipedia |

Details when `capture` is selected. Only the timing follows Shogitter; the promoted forms and the piece movements stay as in this specification (D).

- The promoted forms are those of the tables in section 3. Under this setting the hook mover and capricorn promote to gold general (PDF2017, Shogitter).
- Five kinds do not promote: lion, lion dog, free king, dragon king, dragon horse (PDF2017). In Shogitter the lion and lion dog also promote, and the kirin and phoenix promote to other pieces; those promoted pieces do not exist in this specification, so that is not adopted. The kirin promotes to lion and the phoenix to lion dog.
- A capture made by jumping over a piece with odori counts as a capturing move. A hook mover or capricorn that captures with its first move stops there and promotes.
- The rule that a piece capturing a dark spirit, Buddhist spirit, deva or teaching king becomes a Buddhist spirit or teaching king is the same as under the default.
- A pawn, lance, stone general or iron general that reaches the far rank without capturing, or a knight that reaches one of the last two ranks, can no longer move. This is allowed (as in Shogitter).
- When the winning condition is `escape`, the deciding pieces are the five non-promoting kinds. The hook mover and capricorn promote to gold general and are not included.

Promotion on capture is not written in the old documents as a rule for all pieces. The only description of the timing of promotion is the entry for the dark spirit in 象戯圖 (a piece that captures a dark spirit becomes a Buddhist spirit, whether inside or outside the enemy camp); nothing is written for the other pieces (PDF2017, section 6). Shogitter and Japanese Wikipedia say that every piece must promote when it captures, and neither gives a source. English Wikipedia gives as its main rule that promotion is compulsory only when the captured piece is a promoted piece, and notes that compulsory promotion on every capture is the version of TSA and Japanese Wikipedia. PDF2017 considered this method and rejected it because runners and odori pieces would turn into gold generals after a single attack.

## 7. SFEN

The conventions of the daishogi repository (two-letter codes, four fields) are extended to the board of 19 files and 16 ranks. The 29 kinds shared with dai shogi keep their codes, and 21 new codes were chosen.

### 7.1 Format

```text
<board> <side to move> <lion-capture square> <move number>
```

- **Board**: 16 ranks from `a` (Gote's back rank) to `p` (Sente's back rank), separated by `/`. Each rank lists files 19 to 1. A run of empty squares is a decimal number from 1 to 19, and each rank adds up to exactly 19 squares.
- **Coordinates**: files are numbered 1–19 from Sente's right. A square is the file number followed by the rank letter. Sente's king is on `10p` and Gote's king on `10a`.
- **Pieces**: always two letters, uppercase for Sente and lowercase for Gote. A promoted piece is `+` followed by the code of the piece it promoted from.
- **Side to move**: `b` is Sente, `w` is Gote.
- **Third field**: always `-`, because the 先獅子 rule is not used. Under the provisional rules both promotion and the result of the game depend only on where the pieces stand (repetition aside), so no extra state is needed. If the escape were restricted to "the move after entering" (section 6), the square of the piece that has just entered the enemy camp would be written here.
- **Move number**: informational. It is not used by the rules or for repetition.

### 7.2 New piece codes (21 kinds)

The English names are those of English Wikipedia. The codes follow the four rules of `docs/SFEN-DESIGN.md`: rule 1, the initials of a two-word name; rule 2, the first two letters of a one-word name; rule 3, the first two letters of X in "X general"; rule 4, on a clash, the first letter and the next consonant.

| Piece | 駒 | Code | How chosen |
|---|---|---|---|
| Earth general | 土将 | `EA` | Rule 3 |
| Tile general | 瓦将 | `TI` | Rule 3 |
| Deva | 提婆 | `DV` | Rule 4. `DE` is the drunk elephant |
| Dark spirit | 無明 | `DS` | Rule 1 |
| Chinese cock | 淮鶏 | `CC` | Rule 1 |
| Coiled serpent | 蟠蛇 | `CL` | Rule 4. `CS` is the cat sword |
| Reclining dragon | 臥龍 | `RD` | Rule 1 |
| Old monkey | 古猿 | `OM` | Rule 1 |
| Old rat | 老鼠 | `OR` | Rule 1 |
| Blind bear | 盲熊 | `BB` | Rule 1 |
| Donkey | 驢馬 | `DN` | Rule 4. `DO` is the dog of tenjiku shogi (checked) |
| Buddhist devil | 羅刹 | `BD` | Rule 1 |
| Wrestler | 力士 | `WR` | Rule 2 |
| Lion dog | 狛犬 | `LD` | Rule 1 |
| Guardian of the Gods | 金剛 | `GU` | `GG` is reserved for the great general, so the first two letters of "Guardian" |
| She-devil | 夜叉 | `SD` | Rule 1 |
| Left chariot | 左車 | `LC` | Rule 1 |
| Right chariot | 右車 | `RH` | Rule 4. `RC` is the reverse chariot and `RG` the rook general of tenjiku shogi |
| Side flier | 横飛 | `SF` | Rule 1 |
| Capricorn | 摩羯 | `CA` | Rule 2 |
| Hook mover | 鉤行 | `HM` | Rule 1 |

It was checked that the 50 codes are distinct and that none clashes with the eight reserved codes of daishogi (`WH` `WL` `HF` `SE` `CP` `FS` `FB` `FO`).

The codes were also checked against the code table of the tenjiku shogi repository ([RULES.md of jh85/tenjikushogi](https://github.com/jh85/tenjikushogi/blob/master/RULES.md), section 3), and there is no conflict. The 22 kinds that exist in both games have the same codes. The codes of the 28 kinds that exist only in Maka Dai Shogi do not coincide with any of the 14 codes that exist only in tenjiku shogi (`DO` `SS` `VS` `CH` `WB` `HF` `SE` `LH` `FE` `BG` `RG` `VG` `GG` `FI`) or with its reserved codes `HT` and `MG`. Dai shogi, tenjiku shogi and Maka Dai Shogi together use 72 codes, and no code denotes two different pieces.

The same code does not mean the same movement or promotion in every variant, however. `+FK`, `+DK`, `+DH` and `+LI` are valid in tenjiku shogi and errors in Maka Dai Shogi; `+KI` is the reverse. `+GO` is a rook in tenjiku shogi and a free gold in Maka Dai Shogi. The free boar (奔猪) is `+SM` (promoted side mover) in tenjiku shogi and `+AB` (promoted angry boar) in Maka Dai Shogi: two different pieces with the same name. A shared parser can use one code table, but it needs a separate table per variant of which pieces can take `+` and what they promote to.

### 7.3 Notation of promoted pieces

| Notation | Piece | Note |
|---|---|---|
| `+GO`, `+SI`, `+OR` and so on | Free gold, free silver, bat and the other promoted walkers | Each has exactly one promoted form |
| `+PA`, `+RO`, `+KN` and so on | Gold general (promoted) | The original piece is kept in the code. All of them move as a gold general |
| `+KR` | Lion (promoted kirin) | Moves as `LI` |
| `+PH` | Lion dog (promoted phoenix) | Moves as `LD` |
| `+DE` | Prince | Promoted drunk elephant |
| `+KI` | Emperor | Invalid in dai shogi, valid in Maka Dai Shogi |
| `+DS` | Buddhist spirit | Written this way whatever piece it came from, because any piece can become a Buddhist spirit |
| `+DV` | Teaching king | Written this way whatever piece it came from |

`LI`, `LD`, `FK`, `DK` and `DH` do not promote, so writing them with `+` is an error. `HM` and `CA` are likewise errors with `+` under the default promotion method `camp`; `+HM` and `+CA` (gold general) are valid only under `capture` (section 6.2). The number of Buddhist spirits and teaching kings on the board changes during a game, so no upper limit on the number of pieces of each kind is checked.

### 7.4 Initial position

```text
laeasttiircosigodskidvgosicoirtisteala/rc1cs1om1rdflbtdebtflcl1cc1cs1rc/1or1ab1ew1bbphlikrbb1ew1ab1or1/dn1kn1vo1fdsdguldwrbdfd1vo1kn1dn/rorhsmsfvmbidhdkhmfkcadkdhbivmsfsmlcro/papapapapapapapapapapapapapapapapapapa/5gb7gb5/19/19/5GB7GB5/PAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPA/ROLCSMSFVMBIDHDKCAFKHMDKDHBIVMSFSMRHRO/DN1KN1VO1FDBDWRLDGUSDFD1VO1KN1DN/1OR1AB1EW1BBKRLIPHBB1EW1AB1OR1/RC1CS1CC1CLFLBTDEBTFLRD1OM1CS1RC/LAEASTTIIRCOSIGODVKIDSGOSICOIRTISTEALA b - 1
```

```text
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

### 7.5 Move notation (proposal)

The USI format of daishogi is generalized by listing the squares of captured pieces between the start and end squares. This identifies a move uniquely even under the rule that an odori piece chooses whether to capture or jump each enemy piece on its way (section 5.1).

| Form | Meaning | Example |
|---|---|---|
| `<from><to>` | An ordinary move or capture. Also an odori move that jumps the pieces on its way without capturing | `10k10j`, `9m9j` |
| `<from><captured square…><to>` | An odori piece moves and captures enemy pieces on intermediate squares | `9m9l9j` (the Guardian of the Gods captures the piece on `9l` and lands on `9j`) |
| `<from><captured square…><from>` | Igui. Up to two squares for the lion, up to three for the lion dog | `10n10m11l10n` |
| Trailing `+` | The piece changes kind on this move, by promotion or by conversion (section 5.5). Both are compulsory, so the mark is informational | `14g14f+` (a go-between enters the enemy camp and becomes a free goer) |

The hook mover and capricorn are written `<from><to>` without the corner square. They can capture only on the square where they land, so different routes give the same result.

## 8. Differences between sources and the choices made

The recent version differs from PDF2017 in seven respects: board, initial set-up, winning condition, promotion, igui, go-between and piece movements. Seven kinds of pieces had their movement revised, and 22 kinds move differently from Shogitter (section 8.2).

### 8.1 Recent version, PDF2017 and Shogitter

| Item | Recent version (adopted) | PDF2017 (v0.1) | Shogitter |
|---|---|---|---|
| Board | 19 files × 16 ranks | 19×19 | 19×19 |
| Rank `n` of the initial set-up | Evil wolves on files 14 and 6, blind bears on files 12 and 8 | Blind bears on files 14 and 6, evil wolves on files 12 and 8 | As PDF2017 |
| Winning | One of the seven non-promoting kinds enters the enemy camp and moves out to a safe square outside it | Capture king and prince | Capture king and prince |
| King | Does not decide the game | Its capture loses (unless there is a prince) | Its capture loses (unless there is a prince) |
| Promotion of walkers | On entering the enemy camp | On capturing an enemy piece | On capturing an enemy piece |
| Promotion of runners and odori pieces | Lance, reverse chariot, knight, kirin and phoenix on entering the enemy camp; the others on leaving it after entering | On capturing an enemy piece inside the enemy camp | On capturing an enemy piece |
| Promotion of hook mover and capricorn | Do not promote; deciding pieces | Gold general | Gold general |
| How lion and lion dog capture | Only by igui; no capture when moving | By odori and by igui | By moving. Restrictions such as 先獅子 apply |
| Promotion of lion and lion dog | Do not promote; deciding pieces | Do not promote | Promote (the lion dog to gold general) |
| Promoted forms of kirin and phoenix | Lion and lion dog | Lion and lion dog | Other pieces |
| Capturing a go-between | Only by igui or by an odori jump | No restriction | No restriction |
| Emperor | Promoted king. Movement inherited from PDF2017 | Promoted king | A piece that is not royal |
| Piece movements | Seven kinds revised from PDF2017 (section 3) | Fig. 3 | 22 kinds differ from the recent version |
| Two go-betweens on one file | Not mentioned | Not mentioned | Forbidden |

### 8.2 Differences in piece movements

"slide≤n" is a slide of at most n squares (it cannot pass over a piece). "leap2" is a jump to the square two squares away that cannot capture the piece jumped. \* marks pieces whose movement was revised in the recent publications.

| Piece | Recent version (adopted) | Shogitter |
|---|---|---|
| Go-between (仲人) | step: F, B, L, R | step: F, B |
| Knight (桂馬) | odori2: FL, FR | the knight leap of modern shogi |
| Kirin (麒麟) | odori2: F, B, L, R; step: FL, FR, BL, BR | leap2: F, B, L, R; step: FL, FR, BL, BR |
| Phoenix (鳳凰) | odori2: FL, FR, BL, BR; step: F, B, L, R | leap2: FL, FR, BL, BR; step: F, B, L, R |
| Violent ox (猛牛) | odori2: F, B, L, R | slide≤2: F, B, L, R |
| Flying dragon (飛龍) | odori2: FL, FR, BL, BR | slide≤2: FL, FR, BL, BR |
| Guardian of the Gods (金剛) | odori3: F, B, L, R; step: FL, FR, BL, BR | slide≤3: F, B, L, R; step: FL, FR, BL, BR |
| Wrestler (力士) | odori3: FL, FR, BL, BR; step: F, B, L, R | slide≤3: FL, FR, BL, BR; step: L, R |
| Buddhist devil (羅刹) | odori3: FL, FR; step: B, L, R | slide≤3: FL, FR; step: B, L, R |
| She-devil (夜叉) | odori3: L, R; step: B, FL, FR | slide≤2: FL, FR, BL, BR; slide≤5: F, B, L, R |
| Donkey (驢馬) | odori2: F, B; step: L, R | leap2: F, B; step: F, B, L, R |
| Old rat (老鼠) | step: F, BL, BR | slide≤2: B, FL, FR |
| Blind bear (盲熊) | step: L, R, FL, FR, BL, BR | step: FL, FR, BL, BR; slide: B |
| Left chariot (左車) | slide: F, FR, BL; step: L | slide: F, FL, BR; step: B |
| Right chariot (右車) | slide: F, FL, BR; step: R | slide: F, FR, BL; step: B |
| Silver general (銀将) \* | step: F, B, L, R, BL, BR | step: F, FL, FR, BL, BR |
| Coiled serpent (蟠蛇) \* | step: B, L, R, FL, FR | step: F, B, BL, BR |
| Reclining dragon (臥龍) \* | step: F, FL, FR, BL, BR | step: F, B, L, R, BL, BR |
| Chinese cock (淮鶏) \* | step: F, L, R, BL, BR | step: B, L, R, FL, FR |
| Deva (提婆) \* | step: F, B, L, R, FL, BL | step: L, FL, FR, BR |
| Dark spirit (無明) \* | step: F, B, L, R, FR, BR | step: R, FL, FR, BL |
| Lion dog (狛犬) | odori3 in a straight line; captures only by igui, up to 3 pieces | up to three steps along one line, may go back and forth |
| Free goer (奔人, promoted go-between) | slide: F, B, L, R | slide: F, B |
| Free boar (奔猪, promoted angry boar) \* | slide: F, B, L, R | slide: L, R, FL, FR, BL, BR |
| Free bear (奔熊, promoted blind bear) | slide: L, R, FL, FR, BL, BR | same directions, but the FL and FR slides jump over pieces |
| Free silver (奔銀, promoted silver general) \* | slide: F, B, L, R, BL, BR | slide: F, FL, FR, BL, BR |
| Free serpent (奔蛇, promoted coiled serpent) \* | slide: B, L, R, FL, FR | slide: F, B, BL, BR |
| Free dragon (奔龍, promoted reclining dragon) \* | slide: F, FL, FR, BL, BR | slide: F, B, L, R, BL, BR |
| Wizard stork (仙鶴, promoted chinese cock) \* | slide: F, L, R, BL, BR | slide: F, FL, FR, BL, BR; step: B |
| Mountain witch (山母, promoted old monkey) | slide: B, FL, FR, BL, BR | slide: B, FL, FR, BL, BR; step: F |

The hook mover and capricorn are described differently but are in effect the same. The lion reaches the same squares and differs in how it captures (section 8.1). The angry boar is the same as in Shogitter if the inference of this document (step: F, B, L, R) is right. At the time of PDF2017, 19 kinds differed; the revision added four (silver general, coiled serpent, reclining dragon, Chinese cock) and removed the angry boar.

### 8.3 Inconsistencies inside PDF2017

| Place | Inconsistency | Adopted |
|---|---|---|
| Promotion of lion and lion dog | The text of section 2.2 reads as "all odori pieces except the kirin and phoenix promote to gold general". Section 6 and Figs. 4 and 8 say they do not promote | Do not promote (section 6) |
| Name of the promoted reclining dragon | Abbreviated 臥 in Fig. 4, 奔龍 in Fig. 8 | 奔龍, free dragon (Fig. 8) |
| Spelling of the coiled serpent | 蟠蛇 in Fig. 1, 幡蛇 in the text of section 3 | 蟠蛇 (Fig. 1) |

### 8.4 Changes since v0.2

After reading the figures and the full text of Nawaten2024, the following were changed.

| Item | v0.2 | v0.3 | Basis |
|---|---|---|---|
| Rank `n` of the initial set-up | Blind bears on files 14 and 6, evil wolves on files 12 and 8 (PDF2017) | Evil wolves on files 14 and 6, blind bears on files 12 and 8 | Fig. 3 of IIARS15, set-up diagram in Nawaten2024 |
| Piece movements | All 50 kinds as in PDF2017 | Seven kinds revised: coiled serpent, Chinese cock, reclining dragon, silver general, deva, dark spirit, angry boar | Figure in Blog 04 post 232, Paper2019 |
| Timing of promotion | Walkers on entering, runners and odori pieces on leaving | Lance, reverse chariot, knight, kirin and phoenix also on entering | Table in Nawaten2024 |
| Hook mover and capricorn | Promote to gold general (provisional) | Do not promote; deciding pieces | Nawaten2024 |
| Deciding pieces | 5 kinds | 7 kinds | Nawaten2024 |
| Capturing a go-between | Igui only | Igui or an odori jump | Nawaten2024 |
| Extent of the enemy camp | Six ranks (confidence C) | Six ranks (confidence A) | Example in Nawaten2024 |
| Open points | 23 | 19 | Section 9 |

## 9. Points the sources do not settle (provisional rules adopted)

The sources leave 19 points undecided. The only way to ask Professor Takami is the contact form on the laboratory's website, and it is not known whether an answer will come. All 19 provisional rules are therefore adopted and the project moves on to the next step (decided in December 2026). If an answer or a new source is obtained, the items concerned will be revised.

Of the 23 points of v0.2, the initial set-up, the extent of the enemy camp, the promotion table, the number of deciding pieces, the promotion of the hook mover and capricorn, and the capture of the go-between were settled by the figures and Nawaten2024. The check of the SFEN codes against the tenjiku shogi code table is also done (section 7.2).

### 9.1 Points read from figures that need confirmation

| # | Point | Provisional rule | Notes |
|---|---|---|---|
| 1 | Are the spring-2018 revisions of the silver general and reclining dragon still in force? | Yes, as in the spring-2018 diagram | They were not in the playing software in 2018 (Blog 04 post 227) |
| 2 | The movement of the angry boar, and the revision of three more pieces announced in post 232 | The angry boar steps F, B, L, R. Everything else as in the spring-2018 version | The angry boar is inferred from Paper2019 and then moves like the go-between. The 2019 book would probably settle this |
| 3 | Promotion of the side flier and the tile general | The side flier becomes a gold general on leaving the enemy camp; the tile general becomes a free tile on entering it | The table is for proto-Maka Dai Shogi and lacks these two pieces |
| 4 | Movement of the promoted forms of the revised pieces (free silver, free serpent, free dragon, wizard stork, free boar) | They slide in the directions of the new movement of the unpromoted piece. For example, the silver general now steps F, B, L, R, BL, BR, so the free silver slides F, B, L, R, BL, BR | Rule 6 of PDF2017 (a free piece slides where the original piece stepped) is applied to the revised movements. No source showing the new movements of the promoted pieces was seen. The other reading keeps the promoted pieces as in PDF2017. Compared with the Shogitter engine definitions: the free silver, free serpent and free dragon of Shogitter also slide exactly where their unpromoted pieces step, so the construction is the same as this provisional rule (Shogitter's unpromoted movements are the pre-revision ones, so its directions equal those of PDF2017). Shogitter's wizard stork and free boar have movements of their own, unrelated to the unpromoted piece, and give no evidence either way (section 8.2) |

### 9.2 Winning

| # | Point | Provisional rule | Other reading, notes |
|---|---|---|---|
| 5 | Must the escape happen on the move after entering the enemy camp? | No | Nawaten2024 says the piece leaves on the next turn. If so, the third SFEN field needs state |
| 6 | Definition of "a square that no enemy piece attacks" | In the position right after the escape, the opponent has no move at all that captures the piece. Igui and odori jump captures count | No definition in the recent publications |
| 7 | Does the game go on when king and prince are captured? | Yes | In March 2018 (Blog 04 post 231) and January 2019 (post 258) capturing the king was still a second way to win. Post 271 (May 2019) says the king is very probably not a deciding piece, and in post 274 (June 2019) and the 2019 introduction article the king no longer decides the game. The two recent sources do not say what happens when a king is captured, so this needs confirmation |
| 8 | Draw rules | Fourth occurrence of a position, or a move limit. A side that has lost all its non-promoting pieces can no longer win, so a rule is also needed for the case that both sides have lost them | Not in the recent publications |

### 9.3 Promotion

| # | Point | Provisional rule | Other reading, notes |
|---|---|---|---|
| 9 | Is promotion compulsory? | Yes | Not in the recent publications |
| 10 | Does a piece that promotes on leaving the enemy camp promote whenever it leaves? | Yes | Same question as point 5 |
| 11 | Does the rule remain that a piece capturing a dark spirit, Buddhist spirit, deva or teaching king becomes a Buddhist spirit or teaching king? | Yes, also when a king or drunk elephant captures | The recent publications only say that these four kinds cannot capture one another |
| 12 | A lion or lion dog captures a dark spirit (and so on) by igui | It becomes a Buddhist spirit or teaching king and is no longer a deciding piece | Depends on point 11 |

### 9.4 Piece movements

| # | Point | Provisional rule | Other reading, notes |
|---|---|---|---|
| 13 | Range and number of pieces for igui | The squares reachable by odori. Up to two pieces on one path for the lion, up to three on one line for the lion dog | A reading that limits igui to adjacent squares (Blog 04 post 229) |
| 14 | Can the lion and lion dog jump over enemy pieces when moving? | Yes | Not in the recent publications |
| 15 | Can odori jump an enemy piece on the way without capturing it? | The mover chooses. The same holds when jumping a go-between | No source decides it. The laboratory's texts consistently say that the jumped enemy piece *can* be captured and never that it must be (PDF2017 section 5.1, Blog 02 post 76, Blog 05 post 287). Blog 02 post 58 describes the dark spirit and the other three kinds being jumped without capture, which is evidence that a jump without capture exists. It is not adopted as a separate rule: a piece of another kind may capture them by odori. The lion of chu shogi can also either capture or jump the piece on the way. On the other hand, post 76 also has wording in which the piece captures as it goes. If capture were compulsory there would be fewer legal moves and the move notation would be simpler |
| 16 | Movement of the Buddhist spirit and teaching king | Lion plus free king, lion dog plus free king. The lion and lion-dog parts capture only by igui | No description of the movement was found in the Takami laboratory's material (Fig. 4 of PDF2017 shows only the names). Lion plus free king and lion dog plus free king are from Shogitter and Wikipedia. Blog 02 post 58 reads as if these two pieces have odori movement, and post 97 ranks them above the lion and lion dog in strength, which fits. The igui-only part is this document's interpretation, obtained by adding together the recent movements of lion and lion dog as they are; it has no source |
| 17 | Movement and role of the emperor | Movement as in PDF2017. It does not decide the game | The recent publications only show that it is the promoted king |
| 18 | Direction of the second move of hook mover and capricorn; passing | At right angles only. No passing | The recent publications only say that the piece is moved twice in a row |

### 9.5 Other

| # | Point | Provisional rule | Other reading, notes |
|---|---|---|---|
| 19 | Two go-betweens on one file; no legal move | Two go-betweens are not restricted. A side with no legal move loses | Shogitter forbids two go-betweens on a file. But Shogitter's go-between only moves forward and backward and there are no pieces in hand, so that rule can never apply from the initial position. The Takami laboratory's material (the rule list of PDF2017, Blogs 02, 04 and 05) does not mention it. The go-between of this document also moves sideways, so a prohibition would be a new rule that really restricts moves |

### 9.6 Properties to verify with Lean

- The initial position is symmetric under a 180° rotation; each side has 96 pieces of 50 kinds; four ranks separate the pawns and two ranks separate the go-betweens.
- The opposing capricorns, bishops and flying dragons can never reach a piece of their own kind while unpromoted and unconverted (opposite colours).
- In the initial position the only pawns not protected by a friendly piece are the two in front of the side fliers.
- If Gote does not defend, Sente has a win in three moves, and no win in two moves or fewer.
- The classification by timing of promotion covers all 50 kinds without gaps (29 on entering, 14 on leaving, 7 never).
- Promotion and the result of the game depend only on where the pieces stand, repetition aside (under the provisional rules for points 5 and 10).
- The definition of "attacked by an enemy piece" is not circular, including igui, odori and the emperor.
- Among the movements of the 24 walkers, the only two that coincide are those of the go-between and the angry boar. If the angry boar stepped F, L, R, all 24 would be distinct.
- The revised movements satisfy the mirror and rotation relations of section 3.
- The 19 pieces that are free pieces, bat, wizard stork or mountain witch slide in exactly the directions in which the unpromoted piece stepped.

### 9.7 Result of the Lean check (2026-12-02)

The English rule book `RULES.md` was written from this specification and formalized as an executable Lean 4 model (`lean/` in the repository; no `sorry`, no `native_decide`). The text was checked in three passes, which gave 36 findings in all (`lean/FINDINGS.md`): 29 on version 0.3 (6 contradictions, 5 gaps, 6 forced readings, 12 editorial points), 6 on version 0.4 and 1 on version 0.4.1. None required a rule of the game to be redesigned, and `RULES.md` version 0.4.2 resolves all of them. Appendix D of `RULES.md` maps each finding to the change.

The properties of section 9.6 all hold, with these qualifications:

- The capricorns, bishops and flying dragons cannot capture each other only kind against kind, and only while unpromoted and unconverted. A bishop, for example, can capture the enemy capricorn.
- The result depends only on where the pieces stand apart from repetition.
- "No win in two own moves or fewer" is proved for the escape win; for the other ways to end a game it is confirmed by exhaustive search of the first four plies.
- "Attacked" and "protected" needed a definition (`RULES.md` section 9.4).

The initial position has 79 legal moves. Perft from it (the number of move sequences) is 79, 6,241, 510,894 and 41,823,861 for depths 1 to 4. The Lean model and an independent Python script agree on these numbers, and the numbers are the same under all four combinations of the options.

The Lean work also proves these properties:

- The move parser accepts a string exactly when it is the text of a legal move (with or without a trailing `+`).
- Two different moves of the same piece always lead to different positions.
- The emperor rule is equivalent to its restatement "attacks are judged with the emperor's start square empty".
- No move increases the number of pieces of the dark spirit and Buddhist spirit group, or of the deva and teaching king group. A move in which a piece that is not exempt from conversion (section 6.1) captures exactly one piece of the four kinds leaves both numbers unchanged.

Points decided while resolving the findings (all confidence D, none covered by a source):

| Point | Rule adopted | Other reading |
|---|---|---|
| Igui of a go-between by a Buddhist spirit or teaching king | Allowed | Only the lion and lion dog |
| Safety test of an emperor that captures a piece of the four kinds and is converted (`escape` only) | The test is made on the converted piece. Enemy pieces of the four kinds do not count as protectors of the captured piece | The test is made as if the piece were still an emperor |
| Conversion when a piece of the four kinds and other pieces are captured in one move | The last captured piece of the four kinds decides | A piece of another kind captured last prevents the conversion |
| A winning move that brings about a position for the fourth time | The win counts | Draw |
| Repetition | The start position counts as the first occurrence | It does not count |
| Set-up position under `royal` with no royal piece and no legal move | The rule on positions without a royal piece (`RULES.md` section 9.2) is applied first | The no-legal-move rule is applied first |

The conventions on notation and counting (move identity, the syntax of the SFEN move number, how perft counts, and others) are in Appendix B of `RULES.md`.
