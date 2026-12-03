# Findings: RULES.md as an executable Lean 4 model

This file lists every contradiction, gap and forced reading found while
writing the Lean model of `RULES.md` from its text alone, and every
difference between `RULES.md` and `Specification.md`. Neither document was
edited.

* F1–F29 were found in version 0.3 (header: "Version 0.3, 2026-12-01").
  Version 0.4 (2026-12-02) answers them; each entry now ends with its
  **Status (v0.4)**: *resolved*, *resolved in part* (what remains is said) or
  *open*.
* F30–F35 were found in version 0.4, in a second pass over the sections that
  changed (3.1, 3.2, 4, 5, 6.3, 7.2–7.4, 8, 8.3, 9.3, 9.4, 10.1–10.3, 11,
  Appendices B and D) and over `Specification.md` 9.7. They are listed most
  serious first, after F29. Version 0.4.1 (2026-12-02) answers them; each
  ends with its **Status (v0.4.1)**.
* F36 was found in version 0.4.1, in a third pass over the passages that
  changed (4, 7.2, 7.3, 11, Appendix B items 18–19, Appendix D) and over
  `Specification.md` 9.7. The same pass proved the three statements that
  version 0.4.1 adds to 7.2 and 7.3 ("Proof targets of version 0.4.1").
  Version 0.4.2 (2026-12-02) corrects it; it ends with its **Status (v0.4.2)**.
  Version 0.4.2 changes nothing else, and the model was not changed for it.

Kinds:

* **C** contradiction: two statements cannot both hold, or a statement is false;
* **G** gap: the text does not decide a case that the model has to decide;
* **R** reading forced: the text decides, but only under one of several readings,
  or only by combining sections; the model needed a definite choice;
* **E** editorial: a wording, cross-reference or version problem with no
  effect on the game, or a claim that is true only under a qualification.

Each entry gives the text quoted, the readings, what the model does
(where several readings exist the model takes the most conservative one
and records the others), an example SFEN where there is one, and a
suggested fix. Every example is a regression test in
`Tests/Regression.lean`; examples marked *(proof)* are also theorems in
`Proofs/`. Squares are written as in RULES.md; "board" positions put the
listed ranks on an otherwise empty board.

Status: of F1–F29, 28 are resolved by version 0.4 and F3 by version 0.4.1.
F30–F35 are resolved by version 0.4.1. None of the rules of versions 0.4 and
0.4.1 differs from the model's readings, so the only change to the model is
the 9-digit limit of the move number (F9). F36, a wrong count in the
explanation of example 12 of 11.3, is resolved by version 0.4.2. No finding
is open.
A fix that changes a rule needs a decision by the authors of RULES.md; the
suggestions are only proposals.

| # | Kind | Section | Subject | Status (v0.4.2) |
|---|---|---|---|---|
| F1 | C | 10.3 | "Same move iff same position" fails across pieces | resolved |
| F2 | C | 6.3, 7.2, 7.4, 4 | Can a Buddhist spirit or teaching king capture an unpromoted go-between by igui? | resolved |
| F3 | C | 7.2 | "A Buddhist spirit or teaching king never disappears" is false | resolved |
| F4 | C | 9.1, 9.2, 9.3 | A winning move that is also the fourth occurrence | resolved |
| F5 | C | 9.2, 9.3 | No royal piece and no legal move in the same set-up position | resolved |
| F6 | R | 9.4, 7.3, 9.1 | Is the end of the game part of "legal move" in "can capture"? | resolved |
| F7 | G | 7.3 | The emperor's safety test after a conversion | resolved |
| F8 | G | 9.3 | Repetition: does the set-up position count? | resolved |
| F9 | G | 10.1 | Syntax of the move number | resolved |
| F10 | G | 10.1 | Field separators | resolved |
| F11 | G | 10.2, 10.3 | What the move parser accepts | resolved |
| F12 | R | 6.3, 10.2, 10.3 | Lion igui of two pieces: pairs, order, identity | resolved |
| F13 | R | 4, 10.2, 10.3 | Odori: capture or jump, go-betweens, identity | resolved |
| F14 | R | 9.4, 7.3, 11 | "Attacked", "protected", "ordinary enemy piece" | resolved |
| F15 | R | 5, 8.1, 9.1, B.1 | Hook moves through the enemy camp | resolved |
| F16 | E | 5 | "For steps 2–4 only the following matter" | resolved |
| F17 | E | 3.1, 3.3 | `+` followed by the code of the piece it promoted from | resolved |
| F18 | E | 7.3 | "Cannot move onto an enemy go-between" | resolved |
| F19 | E | 8, 7.2 | "Conversion can happen to any piece at any time" | resolved |
| F20 | E | 7.2 | Rule 1 does not mention odori captures | resolved |
| F21 | E | 11 | Capricorns, bishops, flying dragons "can never capture each other" | resolved |
| F22 | E | 8.1, 8.2 | Which pieces become immobile | resolved |
| F23 | E | header | Version number | resolved |
| F24 | E | Spec 2 | "Four empty ranks separate the two rows of pawns" | resolved |
| F25 | C | Spec 9.4 #15, RULES 7.2 | Are spirit pieces captured by odori? | resolved |
| F26 | E | Spec 7.1, 9.6 | "The result depends only on where the pieces stand" | resolved |
| F27 | E | Spec 7.5, 4 table | `+` and the go-between in the specification | resolved |
| F28 | R | 10.2, 7.2 | "The piece captured last decides a conversion" when only one spirit piece is captured | resolved |
| F29 | E | 3.2, 7.4 | "Odori pieces" include the lion and lion dog | resolved |
| F30 | C | 7.3, 9.4 | The emperor's departure opens a line: the 7.3 explanation is not exact | resolved |
| F31 | C | 7.2 | "A spirit piece of the same group appears" is false for two spirit pieces and for exempt pieces | resolved |
| F32 | R | 11.1 | Perft: is a move that ends the game before the last ply counted? | resolved |
| F33 | E | 11.2, 11.3 | Test values marked as checked by one implementation are now checked by two | resolved |
| F34 | E | header, D, Spec 9.7 | "Version 0.4 resolves the 29 findings" | resolved |
| F35 | E | 4 | "A spirit piece on an intermediate square" means an enemy one | resolved |
| F36 | C | 11.3 | Example 12: 96 first moves end the game, not 95 | resolved |

Totals for F1–F29: 6 C, 5 G, 6 R, 12 E. F30–F35: 2 C, 1 R, 3 E. F36: 1 C. F1–F23, F28 and F29 are about
RULES.md alone; F24–F27 are differences between RULES.md and Specification.md. The sections
"Comparison with Specification.md" and "Appendix B" at the end list what was
compared and found to agree.

---

### F1 (C): "Same move iff same position" fails across pieces

**Text.** 10.3: "Two moves are the same move if and only if they lead to the
same position. The generator MUST emit each move once, in the following
canonical form: …"

**Conflict.** Two igui by two different pieces that capture the same piece
leave the same position, but they are written differently (10.2 writes the
start square) and are made by different pieces. Read literally, 10.3 makes
them one move with two written forms, and the generator may emit only one
of them, but 10.3 gives no canonical form for the choice. The same happens
whenever two pieces can each capture one piece by igui and stay where they are.

**Example** *(proof: `same_position_two_moves`)*.
`19/19/19/19/19/19/19/9LIpaLD7/19/19/19/19/19/19/19/19 b - 1`: the lion's
`10h9h10h` and the lion dog's `8h9h8h` both lead to the board with only the
lion and the lion dog. It also happens in play: the random games found 21–30
such pairs per option setting from the initial position and 552–766 from a
start with spirit pieces (`results/random_*.txt`). Two different moves of the
**same** piece never led to the same position in any of the 53,045 sampled
positions.

**Model.** A move is (start square, captured squares, final square). Moves
of different pieces are different moves. Moves of one piece that coincide as
written (a hook move by two routes, a `+DS` slide and lion move to the same
square) are emitted once. Target (c) is proved in the form "two legal moves
with the same written form are equal" (`legal_written_injective`); the
"same position" form is false.

**Fix.** "Two moves **of the same piece** are the same move if and only if
they lead to the same position."

**Status (v0.4): resolved** (10.3): a move is identified by its written form, and moves of different pieces are different moves. The model already did this. The new sentence "Two different moves of the same piece always lead to different positions" is proved (`same_piece_positions`, `same_piece_legal`, Proofs/SamePiece.lean).

### F2 (C): Can a Buddhist spirit or teaching king capture an unpromoted go-between by igui?

**Text.** 6.3: "Igui may capture a go-between." 7.2.3: the Buddhist spirit
makes "a lion igui (section 6.3)", the teaching king "a lion-dog igui
(section 6.3)". 7.4: "An unpromoted go-between can be captured in only two
ways: by the igui of a lion-type piece (section 6.3); by an odori piece that
jumps over it". 6: "The **lion-type** pieces are the lion (`LI`, `+KR`) and
the lion dog (`LD`, `+PH`)."

**Conflict.** `+DS` and `+DV` are not lion-type pieces, so 7.4 forbids what
6.3 and 7.2.3 allow.

**Readings.** (a) 6.3 governs igui of any piece, so `+DS`/`+DV` may capture
the go-between; (b) 7.4 is exhaustive, so they may not.

**Example.** `19/19/19/19/19/19/19/9+DSgb8/19/19/19/19/19/19/19/19 b - 1`:
under (a) `10h9h10h` is legal; under (b) it is not. In both readings `10h9h`
(a displacement) is illegal.

**Model.** (a). This is the less restrictive reading. It was taken because two
explicit statements (6.3 on igui, 7.2.3 "a lion igui (section 6.3)") support it,
while (b) needs 7.4's list to be exhaustive over pieces it does not mention.
Changing to (b) is a one-line change of `capturable` for igui in `Maka/Moves.lean`;
the example's regression test would then flip. **Needs a decision.**

**Fix.** In 7.4: "by igui (section 6.3: lion-type pieces, Buddhist spirit,
teaching king)", or in 6.3: "Igui of a lion-type piece may capture a
go-between; igui of a Buddhist spirit or teaching king may not".

**Status (v0.4): resolved** (6.3, 7.4): reading (a), which the model takes. Example 2 of 11.3.

### F3 (C): "A Buddhist spirit or teaching king never disappears" is false

**Text.** 7.2, after rule 3: "A consequence of rule 2: a Buddhist spirit or a
teaching king never disappears from the board unless the capturing piece is
exempt."

**Conflict.** Rule 2 turns the capturing piece into **one** spirit piece,
whatever the number captured. A lion-dog igui (or a lion igui, or an odori
move) can capture two Buddhist spirits, or a Buddhist spirit and a teaching
king, at once. Then a Buddhist spirit disappears although the capturing piece
is not exempt.

**Example** *(proof: `spirit_claim_false`)*.
`19/19/19/19/19/19/19/9+ds9/9+ds9/9LD9/19/19/19/19/19/19 b - 1`, `10j10i10h10j+`:
two Buddhist spirits are captured and one lion dog becomes a Buddhist
spirit (2 → 1). With `+dv` on `10h` instead
(`19/19/19/19/19/19/19/9+dv9/9+ds9/9LD9/19/19/19/19/19/19 b - 1`), the move
`10j10i10h10j` leaves a teaching king and no Buddhist spirit. The case needs
two spirit pieces in one line or one lion neighbourhood; the sampled random
games (`results/random_rich.txt`, 39,247 positions from a start with spirit
pieces) did not happen to reach it, so its frequency in play is unknown.

**Model.** Rule 2 as written. The sentence is not used.

**Fix.** "… never disappears from the board through a capture of one piece
unless the capturing piece is exempt; a move that captures several spirit
pieces leaves one."

**Status (v0.4): resolved in part.** v0.4 replaces the sentence, and its second half is true, but its first half is again false: see F31.

**Status (v0.4.1): resolved** (7.2): the two groups are defined, and the consequence of rule 2 is restated exactly. Both of its claims are proved: no move raises the number of pieces of a group (`group_le`), and a legal move that captures exactly one spirit piece with a piece that is not exempt leaves both numbers unchanged (`group_eq`; Proofs/V041.lean).

### F4 (C): A winning move that is also the fourth occurrence

**Text.** 9.1: "A side **wins immediately** when one of its deciding pieces
makes a move such that …". 9.2: "A side that captures the opponent's last
royal piece wins immediately." 9.3: "When the same position (board and side to
move) occurs for the fourth time, the game is a draw."

**Conflict.** One move can do both. 9.3 is headed "Rules common to both
settings" and gives no order.

**Example.** `18ki/19/19/19/19/19/9FK9/19/19/19/19/19/19/19/19/19 b - 1` with
`10g10h 1a2a 10h10g 2a1a 10g10h 1a2a 10h10g 2a1a 10g10h 1a2a 10h10e 2a1a 10e10h`:
the last move is an escape (the free king leaves the camp on 10e to the safe
square 10h), and the position after it (free king on 10h, Gote to move) occurs
for the fourth time. Under `royal` the case cannot arise: the winning move
captures, the number of pieces never goes up (`count_le`), so the position
after it is new. The same holds for an escape that captures.

**Readings.** (a) the win, because it is "immediate"; (b) the draw; (c) both
(no result).

**Model.** (a): the result of the move itself first, then repetition
(`play_win_first`).

**Fix.** Add to 9.3: "A move that wins under 9.1 or 9.2 wins even if it
repeats a position for the fourth time."

**Status (v0.4): resolved** (9.3, "Order after a move"): reading (a), which the model takes. Example 14 of 11.3.

### F5 (C): No royal piece and no legal move in the same set-up position

**Text.** 9.2: "A position in which a side has no royal piece is a finished
game, whether it arose in play or was set up from a SFEN: the side that still
has one has won, and if neither side has one the game is a draw." 9.3: "A
player who has no legal move on their turn loses."

**Conflict.** In a set-up position both can apply, with different results.

**Example.** Under `royal`,
`17GBki/17GBGB/19/19/19/19/19/19/19/19/19/19/19/19/19/19 w - 1`: Gote has the
only royal piece (9.2: Gote has won) and, to move, no legal move (9.3: Gote
has lost). `19/19/19/19/19/19/19/19/19/19/19/19/19/19/19/9pa9 b - 1`: neither
side has a royal piece (draw) and Sente has no legal move (Sente loses).

**Model.** 9.2 first (`noroyal`), then "no legal move". In play the conflict
cannot arise: after any move, a side without a royal piece has already lost by
the move itself (`royal_static_only_setup`).

**Fix.** Add to 9.3: "The rule of 9.2 on positions without a royal piece is
applied before this rule."

**Status (v0.4): resolved** (9.3, "Order before the first move"): the order the model takes.

### F6 (R): Is the end of the game part of "legal move" in "can capture"?

**Text.** 9.4: "side X **can capture** the piece on square s if X has a legal
move, as defined by this document, in which that piece is captured". 7.3: the
emperor may move "provided that, in the position after the move, the opponent
cannot capture the emperor (section 9.4) …". 9.1, condition 4: "in the
position after the move, the opponent cannot capture that piece (section 9.4)".

**Problem.** "This document" also defines the end of the game, and a player
has no legal move in a finished game. Taken literally:

* 9.1 is self-referring: if the escape wins, the game is over, the opponent has
  no legal move and so cannot capture the piece, so every escape satisfies
  condition 4 and wins;
* under `royal`, an emperor that captures the opponent's last royal piece ends
  the game, so the opponent cannot capture the emperor, so the emperor may
  capture the last royal piece on any square, protected or not.

**Readings.** (a) "legal move" means a move allowed by sections 4–8,
whether or not the game has ended; (b) the literal reading above.

**Example.** Under `royal`,
`9go9/9ki9/19/19/19/19/19/19/19/19/19/19/19/19/19/9+KI9 b - 1`: the king on
`10b` is protected by the gold on `10a`. Under (a) `10p10b` is illegal; under
(b) it is legal and wins. `10p10h` is legal in both.

**Model.** (a), the only reading under which condition 4 of 9.1 means
anything.

**Fix.** In 9.4: "… if X has a move that is legal under sections 4–8
(whether or not the game has ended) in which …".

**Status (v0.4): resolved** (9.4): reading (a), which the model takes.

### F7 (G): The emperor's safety test after a conversion

**Text.** 7.3: "provided that, in the position after the move, the opponent
cannot capture the emperor (section 9.4) with any piece other than an
emperor."

**Gap.** Under `escape` the emperor is not exempt from conversion. When it
captures a spirit piece it becomes a Buddhist spirit or teaching king (step 2).
Then "the position after the move" can mean after step 1 (the piece is still
an emperor) or after steps 1–3 (it is a spirit piece, which spirit pieces
cannot capture). The test also says "the emperor", and there is no emperor on
the square after step 2.

**Example.** `18ki/19/19/19/19/19/9dv9/9ds9/19/19/19/19/19/19/19/9+KI9 b - 1`:
`10p10h+` captures the dark spirit; the deva on `10g` could capture an emperor
on `10h` but not the Buddhist spirit it becomes. Under the "after steps 1–3"
reading the move is legal under `escape`; under the "after step 1" reading
it is not. Under `royal` the emperor is exempt, stays an emperor, and the move
is illegal in both readings.

**Model.** After steps 1–3: the position is the one the opponent will
actually move in (as in 9.1, condition 4).

**Fix.** "… in the position after the move (after conversion and promotion),
the opponent cannot capture the piece on the emperor's destination …".

**Status (v0.4): resolved** (7.3): the test is made after steps 1–3, as in the model. Example 11 of 11.3. The new explanatory paragraphs of 7.3 are not exact: see F30 (resolved in v0.4.1).

### F8 (G): Repetition: does the set-up position count?

**Text.** 9.3: "When the same position (board and side to move) occurs for the
fourth time, the game is a draw."

**Gap.** Whether the start (or set-up) position counts as an occurrence is
not stated.

**Example.** `18ki/19/19/19/19/19/9FK9/19/19/19/19/19/19/19/19/19 b - 1` with
`10g10h 1a2a 10h10g 2a1a` three times: the start position occurs for the
fourth time after the twelfth move if it counts. If it does not count, the
game goes on, and the draw comes one move later, when the position after
`10g10h` occurs for the fourth time.

**Model.** The start position counts (as in Tenjiku Shogi's and Dai Shogi's
repositories).

**Fix.** "… occurs for the fourth time, counting the start position, …".

**Status (v0.4): resolved** (9.3): the start position counts, as in the model.

### F9 (G): Syntax of the move number

**Text.** 10.1: "**Move number**: informational. It is not part of the rules and
is not used for repetition." The reject list covers the other fields only.

**Gap.** Whether `0`, `007`, `-3` or `abc` is accepted.

**Model.** A non-empty decimal number without sign or leading zero (so at
least 1). `… b - 0` and `… b - abc` are rejected.

**Fix.** "**Move number**: a decimal number of at least 1 without leading
zeros; informational."

**Status (v0.4): resolved** (10.1). The model is changed to the new limit of at most 9 digits (`validMoveNumber`): `999999999` is accepted, `1000000000` rejected.

### F10 (G): Field separators

**Text.** 10.1: `<board> <side to move> <reserved> <move number>`.

**Gap.** Whether fields are separated by exactly one space, and whether leading,
trailing or repeated spaces (or tabs) are allowed.

**Model.** Fields are separated by one or more spaces; leading and trailing
spaces are ignored; other white space is an error (it makes an unknown token).

**Fix.** State the separator, e.g. "separated by single spaces".

**Status (v0.4): resolved** (10.1): one or more spaces, outer spaces ignored, as in the model.

### F11 (G): What the move parser accepts

**Text.** 10.2: "A parser MUST accept a move written with or without it [the
`+`]; a generator MUST write it exactly when the moving piece changes kind."
10.3 gives the canonical form for the generator.

**Gap.**

* A `+` on a move after which the piece does not change kind: "with or
  without it" can be read as covering it (the mark is informational) or not
  (only a due `+` may be omitted).
* A two-piece lion igui written in the non-canonical order when both orders
  lead to the same position (`10h9g10g10h` for `10h10g9g10h`).
* Leading zeros in file numbers (`010k10j`), upper-case rank letters.

**Example.** `19/19/19/19/19/19/9papa8/9LI9/19/19/19/19/19/19/19/19 b - 1`:
the generator writes `10h10g9g10h`; is `10h9g10g10h` accepted?

**Model.** A spurious `+` is accepted (the mark is informational); the
non-canonical igui order, leading zeros and upper-case rank letters are
rejected. Every generated move is accepted with and without `+`
(`parse_legal`).

**Fix.** "A parser MUST accept every legal move in its canonical form, with
or without `+`, and MAY reject any other form."

**Status (v0.4): resolved** (10.2): every other string MUST be rejected. The model now proves this: the accepted strings are exactly the written forms of the legal moves, with or without one trailing `+` (`parse_iff`, Proofs/Parse.lean).

### F12 (R): Lion igui of two pieces: pairs, order, identity

**Text.** 6.3: "two enemy pieces A and B, where A is at distance 1 from the
lion and B is adjacent to A. (B is then at distance 1 or 2 from the lion.)"
10.2: "A (the piece at distance 1) first, then B. If both pieces are at
distance 1 from the lion and adjacent to each other, either order is a
possible order of capture; see section 10.3." Specification 5.2: "igui is a move
that chooses one odori path, captures one or two enemy pieces on that path".

**Reading.** B may itself be at distance 1. On an open board there are
8 × 7 = 56 ordered pairs (A, B), 44 different sets {A, B}, and 12 sets where both
are at distance 1 and adjacent (both orders possible). This is exactly the set of
pairs on a two-step king path from the lion (Specification 5.2), so the two
descriptions agree. With one piece of each spirit group, the order decides the
conversion (7.2) and both orders are emitted (10.3); otherwise the order with
the SFEN-first square first.

**Example.** `19/19/19/19/19/19/9dsdv8/9LI9/19/19/19/19/19/19/19/19 b - 1`:
`10h10g9g10h+` gives a teaching king, `10h9g10g10h+` a Buddhist spirit.

**Model.** As above. This needs no fix; it is recorded because the count of
pairs and the agreement with the path reading are derived, not stated.

**Status (v0.4): resolved** (6.3, 11.2): the counts are now test values, and the model reproduces all of them (F33).

### F13 (R): Odori: capture or jump, go-betweens, identity

**Text.** 4: "An enemy piece there is, at the mover's choice and independently
for each such piece, either captured or jumped." "An enemy go-between on an
intermediate square may be captured in this way. On the landing square it
makes the move illegal." 10.2: the odori form lists the captured intermediate
squares.

**Reading.** Each subset of the enemy pieces on the intermediate squares gives a
different move (a different position), written with exactly those squares. A
spirit piece on an intermediate square of a spirit-free odori piece may be
captured (and converts the mover); every odori piece is a non-spirit piece, so
7.2 rule 1 never forbids it. "Go-between" on the landing square means the
**unpromoted** enemy go-between (7.4); a friendly piece there makes every
move illegal anyway.

**Example.** `19/19/19/19/19/10pa8/10gb8/10pa8/10GU8/19/19/19/19/19/19/19 b - 1`:
the Guardian of the Gods on `9i` has `9i9f`, `9i9h9f`, `9i9g9f`, `9i9h9g9f`
(capturing the go-between on `9g` is allowed). With the go-between on the
landing square, `19/19/19/19/19/10gb8/19/10pa8/10GU8/19/19/19/19/19/19/19 b - 1`,
neither `9i9f` nor `9i9h9f` is legal.

**Model.** As above.

**Status (v0.4): resolved** (4): stated explicitly; examples 7 and 8 of 11.3.

### F14 (R): "Attacked", "protected", "ordinary enemy piece"

**Text.** 9.4: "A square is **attacked** by X if X could capture an enemy piece
standing on it." 7.3: "So the emperor cannot move to a square attacked by an
ordinary enemy piece, and it captures only pieces that are not protected."
11: "the only pawns not protected by a friendly piece are …".

**Problem.** Whether X can capture a piece depends on the piece (a spirit
piece cannot capture a spirit piece; no piece displaces an unpromoted
go-between), so "attacked" needs a hypothetical piece and is undefined for an
occupied square of X's own colour. "Protected" and "ordinary" are not defined.

**Reading.** A piece of side Y on s is protected if, with an enemy piece of an
ordinary kind (the model uses a gold general) put on s and Y to move, Y can
capture it (9.4). "Ordinary enemy piece" means "enemy piece other than an
emperor" (the exception of 9.4).

**Example.** The initial position: with this reading the unprotected pawns are
exactly `4f`, `16f`, `4k`, `16k`, as section 11 says *(proof: `unprotected_pawns`)*.

**Model.** The model uses only "can capture"; "attacked" and "protected" appear
only in explanations (7.3, "So …") and in section 11.

**Fix.** Define "protected" in 9.4 as above, and say "an enemy piece other than
an emperor" in 7.3.

**Status (v0.4): resolved** (9.4): "attacked" and "protected" are defined with an ordinary enemy piece, which is the model's reading (it uses a gold general). The uses in 11.1 agree (`unprotected_pawns`). The use in the 7.3 explanation does not describe the rule exactly: see F30 (resolved in v0.4.1, where the restatement with these words is proved).

### F15 (R): Hook moves through the enemy camp

**Text.** 5: "Squares that the piece merely passes over do not count as
entered or left." B.1: "A hook move that passes through the enemy camp and ends
outside it has neither entered nor left the camp."

**Reading.** An orthogonal hook move (hook mover) cannot leave the camp and come
back, or enter and leave again: the camp is the six ranks at one edge. Only the
capricorn can (e.g. from inside, leave through a corner outside, and end inside
again). The hook mover and capricorn never promote under `camp`, and under
`capture` promotion does not depend on the camp; so B.1 matters only for
escape (9.1), where it says that only the start and final squares count.

**Example.** `18pa/19/19/19/19/9CA9/19/19/19/19/19/19/19/19/19/19 b - 1`:
`10f12f` (out through `11g` and back in) does not escape; `10f11g` does.
`18pa/19/9HM9/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1`: `10c12h` (the
corner `10h` is outside) escapes, `10c12a` does not.

**Model.** Only the start and final squares count.

**Fix.** B.1: "A capricorn move that leaves the enemy camp and returns to it has
not left the camp (no other move can pass through the edge of the camp)."

**Status (v0.4): resolved** (B.1).

### F16 (E): "For steps 2–4 only the following matter"

**Text.** 5: "For steps 2–4 only the following matter: the start square, the
final square, and the pieces captured in order of capture."

**Problem.** Step 4 (end of the game) also depends on the whole position
after the move (9.1, condition 4: "can capture"; 9.2: royal pieces left; 9.3:
legal moves) and on the history (repetition).

**Fix.** "For steps 2 and 3 …; step 4 also uses the position after the move and
the earlier positions of the game."

**Status (v0.4): resolved** (5).

### F17 (E): `+` followed by the code of the piece it promoted from

**Text.** 3.1: "A promoted piece is `+` followed by the code of the piece it
promoted from." 3.3: "`+DS` and `+DV` are written the same way whatever piece
they came from".

**Problem.** A converted piece did not promote from a dark spirit or deva; 3.1
alone would write a pawn that captured a dark spirit as `+PA`, a gold general.

**Fix.** 3.1: "… the piece it promoted from; a converted piece is `+DS` or
`+DV` (section 7.2)."

**Status (v0.4): resolved** (3.1).

### F18 (E): "Cannot move onto an enemy go-between"

**Text.** 7.3: "Like every piece, it cannot move onto an enemy go-between."
4, exception 1 and 7.4 say "unpromoted".

**Fix.** "… onto an enemy unpromoted go-between."

**Status (v0.4): resolved** (7.3).

### F19 (E): "Conversion can happen to any piece at any time"

**Text.** 8: "Conversion (section 7.2) is not a promotion; it can happen to any
piece at any time and takes precedence."

**Problem.** Under `royal` the king, emperor, prince and drunk elephant are
exempt (7.2, 9.2).

**Example.** Under `royal`,
`18ki/19/19/19/19/9ds9/9KI9/19/19/19/19/19/19/19/19/19 b - 1`, `10g10f+`:
the king captures the dark spirit and promotes to emperor on entering the
camp; under `escape` it becomes a Buddhist spirit.

**Fix.** "… it can happen to any piece not exempt under 7.2, at any time …".

**Status (v0.4): resolved** (8).

### F20 (E): Rule 1 does not mention odori captures

**Text.** 7.2, rule 1: "A spirit piece can never capture an enemy spirit piece,
neither by displacement nor by igui." Rule 2 lists three ways of capturing,
including "an odori capture of a jumped piece".

**Problem.** None. No spirit piece moves by odori, so the omission has no effect.
Recorded because rule 2 lists three ways and rule 1 two.

**Fix.** "… by any means" or no change.

**Status (v0.4): resolved** (7.2, rule 1).

### F21 (E): Capricorns, bishops, flying dragons "can never capture each other"

**Text.** 11: "The opposing capricorns stand on squares of opposite colour, and
so do the opposing bishops and the opposing flying dragons. They can never
capture each other."

**Problem.** The first sentence is true *(proof: `start_colours`)*. The second
holds only while the pieces stay what they are: under `camp`, a bishop or a flying
dragon promotes to gold general when it leaves the enemy camp; under `capture`
all three promote to gold on capturing; and any of them can convert to a
Buddhist spirit or teaching king. A gold general or spirit piece changes colour.

**Example.** `18ki/19/19/19/19/19/9bi9/9+BI9/19/19/19/19/19/19/19/19 b - 1`:
Sente's promoted bishop on `10h` (colour 0) captures Gote's bishop on `10g`
(colour 1) with `10h10g`.

**Fix.** "… They can never capture each other while unpromoted and unconverted."

**Status (v0.4): resolved** (11.1) and in Specification 4 and 9.6.

The corrected claim is proved for every position reachable from the initial
position (`trio_no_capture`, Proofs/Colours.lean): every move of an
unpromoted capricorn, bishop or flying dragon stays on the colour of its
start square, captures included (`trio_moves_colour`), so each such piece
stays on the colour it had in the initial position (`trio_colours`). The
claim holds kind by kind, which is how 11.1 states it: Sente's capricorn
stands on colour 1 but Sente's bishops and flying dragons on colour 0, so a
bishop may capture the enemy capricorn (regression test `biCa`).

### F22 (E): Which pieces become immobile

**Text.** 8.1: "A piece that can never move again, such as a free stone or free
iron on the far rank, stays on the board with no legal move." 8.2: "An
unpromoted pawn, lance, knight or other piece that reaches a square from which it
can never move again stays there as an immobile piece."

**Result** *(proof: `immobile_list`, `immobile_no_legal`)*. Exactly these
(Sente; Gote rotated) have no move in any position: pawn, lance, stone
general, iron general, free stone, free iron on the far rank; knight on the last
two ranks; left chariot on `19a` and right chariot on `1a`. Under `camp` the
unpromoted pawn, lance, stone and iron generals and knight cannot get there in a
game (they promote on entering, `camp_invariant`), but the left chariot and right
chariot can (they are exit-type) as well as the free stone and free iron. Under
`capture` all of them can.

**Problem.** Correct as written ("such as", "or other piece"), but the
unpromoted chariots in the corners are not mentioned, and Specification 4 says
"only pieces such as a free stone or free iron" and Specification 6.2 "A pawn,
lance or knight that reaches the far rank" (the knight is already immobile on the
second-last rank; the stone and iron generals are missing).

**Example.** `LC18/19/19/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1` and
`18RH/19/19/19/19/19/19/19/19/19/19/19/19/19/19/19 b - 1` (an unpromoted chariot in
its far corner): no legal move.

**Fix.** List the cases, or point to section 8 without examples.

**Status (v0.4): resolved** (8.3): the table is exactly `immobile_list`, and the paragraph on which cases arise in a game agrees with the model. Example 15 of 11.3.

### F23 (E): Version number

**Text.** RULES.md, line 3: "Version 0.3, 2026-12-01." The task refers to RULES.md
v0.3.1.

**Fix.** Update the version line.

**Status (v0.4): resolved.**

### F28 (R): "The piece captured last decides a conversion" when only one spirit piece is captured

**Text.** 10.2: "The piece captured last is the one that decides a conversion
(section 7.2)." 7.2, rule 2: "A piece that captures an enemy dark spirit or
Buddhist spirit becomes a Buddhist spirit (`+DS`). … If one move captures
pieces of both groups, the piece captured **last** decides". 10.3: both orders
of a lion igui "lead to the same position unless one piece is a dark spirit or
Buddhist spirit and the other a deva or teaching king".

**Problem.** Read alone, 10.2 says that the last captured piece decides even
when it is not a spirit piece. A move that captures a dark spirit and then a
pawn would then not convert, and a lion igui of a dark spirit and a pawn, both
adjacent to the lion and to each other, would give two different positions
depending on the order.

**Readings.** (a) Among the captured **spirit pieces** the last one decides,
and the order matters only when both groups are captured (7.2, and the
exception in 10.3, which agrees only with this reading); (b) the last captured
piece decides, and a non-spirit piece captured last prevents the conversion.

**Example.** `19/19/19/19/19/10pa8/19/10ds8/10GU8/19/19/19/19/19/19/19 b - 1`:
the Guardian of the Gods on `9i` captures the dark spirit on `9h` by odori and
the pawn on `9f` by displacement (`9i9h9f`). Under (a) it becomes a Buddhist
spirit (`9i9h9f+`); under (b) it stays a Guardian of the Gods under `camp`
and promotes to gold general under `capture`. `9i9f` (the dark spirit jumped)
promotes under `capture` (`9i9f+`) and changes nothing under `camp`.

**Model.** (a).

**Fix.** 10.2: "Of the captured spirit pieces, the one captured last decides a
conversion (section 7.2)."

**Status (v0.4): resolved** (7.2, 10.2): reading (a), which the model takes. Example 9 of 11.3.

### F29 (E): "Odori pieces" include the lion and lion dog

**Text.** 3.2: "the 12 kinds from `LI` to `DN` are **odori pieces**." 7.4: an
unpromoted go-between can be captured "by an odori piece that jumps over it
and chooses to capture it (section 4)". 6.1: the lion "leaps: pieces of either
side between the two squares are ignored." Specification.md, terms: "Odori
piece: A piece that moves by odori".

**Problem.** By 3.2 the lion and lion dog are odori pieces, and they jump over
pieces (6.1, 6.2), but they have no odori move. Read with 3.2's definition,
7.4 would let a lion jumping over a go-between capture it. The reference to
section 4 and the word "ignored" in 6.1 and 6.2 exclude that, so there is no
effect on the game.

**Example.** `19/19/19/19/19/19/19/9gb9/9LI9/19/19/19/19/19/19/19 b - 1`: the
lion has `10i10g` (over the go-between, which stays) and the igui `10i10h10i`,
but no move that jumps over the go-between and captures it.

**Model.** Only odori moves (section 4) capture a jumped piece.

**Fix.** 3.2: "the 12 kinds from `LI` to `DN` are the **odori group** (the
lion and lion dog move by section 6, the others by odori)", or say "a piece
making an odori move" in 7.4.

**Status (v0.4): resolved** (3.2, 7.4). Example 10 of 11.3.

---

## Findings on RULES.md v0.4

### F30 (C): The emperor's departure opens a line: the 7.3 explanation is not exact

**Text.** 7.3, rule: "provided that, in the position after the move has been
completed (steps 1–3 of section 5), the opponent cannot capture the piece on
the destination square (section 9.4) with any piece other than an emperor."
Explanation: "So the emperor cannot move to an empty square that is attacked
by an enemy piece other than an emperor, and it cannot capture a piece that
is protected by a piece other than an emperor (both words are defined in
section 9.4; the one exception follows)." And: "Such a capture is therefore
legal when the captured piece was protected by spirit pieces only."

**Conflict.** "Attacked" and "protected" (9.4) are properties of the
position before the move, in which the emperor still stands on its start
square. The rule tests the position after the move, in which that square is
empty. A line through it, closed before the move, is open after it. So:

* the "So" sentence is a necessary condition only. With "the one exception
  follows" it reads as an exact description, and it is not one: the emperor
  can also be barred from a square that is neither attacked nor protected;
* the sentence "Such a capture is therefore legal …" is false.

**Example** *(proof: `f30_protected`, `f30_by_spirit_only`,
`f30_capture_illegal`, Proofs/V04.lean)*.
`19/19/19/19/19/19/9dv9/9ds9/9+KI9/19/9ro9/19/19/19/19/19 b - 1`: Sente
emperor on `10i`, Gote rook on `10k`, Gote dark spirit on `10h`, Gote deva on
`10g`. The dark spirit is protected, by the deva only: without the deva,
`10h` is not protected, because the emperor closes the rook's file. The
emperor would become a Buddhist spirit, which the deva cannot capture, yet
`10i10h+` is illegal: after the move the rook captures on `10h` through
`10i`. Without the rook the capture is legal (example 11 of 11.3). Without
the dark spirit and the deva, `10h` is not attacked by Gote, yet `10i10h` is
illegal, while `10i11h` is legal.

**Model.** The rule, as written; the explanation is not used. The rule and
the model agree.

**Fix.** "So the emperor cannot move to an empty square that is attacked by
an enemy piece other than an emperor, and it cannot capture a piece that is
protected by a piece other than an emperor. Because the test is made after
the move, a line through the emperor's start square counts as open: for
example, the emperor cannot step away from an enemy rook along the rook's
file." And: "Such a capture can therefore be legal when the captured piece
was protected by spirit pieces only."

**Status (v0.4.1): resolved** (7.3): the explanation is now a restatement
with "attacked" and "protected" judged with the emperor's start square empty,
followed by the two points that need care (the opened line, the converted
emperor). Both statements of the restatement are proved
(`emperor_to_empty`, `emperor_capture`; "Proof targets of version 0.4.1").
Example 16 of 11.3 is the example above with a Gote king added, so that the
position is not a finished game under `royal`; both are regression tests.

### F31 (C): "A spirit piece of the same group appears" is false for two spirit pieces and for exempt pieces

**Text.** 7.2, after rule 3: "A consequence of rule 2: when a spirit piece is
captured, a spirit piece of the same group appears on the capturing piece's
square and belongs to the capturing side. The number of pieces of a group on
the board goes down only when the capturing piece is exempt, or when one move
captures more than one spirit piece."

**Conflict.** The first sentence fails in exactly the two cases that the
second sentence names:

* one move captures spirit pieces of both groups: the capturing piece takes
  the group of the last one, and no piece of the other group appears;
* the capturing piece is exempt (`royal`): no spirit piece appears at all.

The second sentence is true: a piece that captures a spirit piece is never a
spirit piece (rule 1, `spirit_no_spirit`), so when it captures one spirit
piece and converts, one piece of that group leaves and one appears.

"Group" is also no longer defined. Version 0.3 used it in rule 2 ("pieces of
both groups"); version 0.4 removed that phrase. The two groups are
{dark spirit, Buddhist spirit} and {deva, teaching king}. Section 3.2 now uses
"odori group" in a different sense.

**Example** *(proof: `f31_no_dark_spirit`, Proofs/V04.lean)*. Example 4 of
11.3, `19/19/19/19/19/19/9dsdv8/9LI9/19/19/19/19/19/19/19/19 b - 1`,
`10h10g9g10h+`: the dark spirit is captured first, the lion becomes a teaching
king, and no dark spirit or Buddhist spirit is left (1 → 0). Under `royal`,
`18ki/19/19/19/19/9ds9/9KI9/19/19/19/19/19/19/19/19/19 b - 1`, `10g10f+`: the
king captures the dark spirit and promotes to emperor; no spirit piece appears
(the position of F19).

**Model.** Rule 2 as written; the sentence is not used.

**Fix.** "A consequence of rule 2: when a piece that is not exempt captures a
single spirit piece, a spirit piece of the same group (the dark spirit and
Buddhist spirit form one group, the deva and teaching king the other) appears
on the capturing piece's square …"

**Status (v0.4.1): resolved** (7.2): the dark-spirit group and the deva group
are defined, and the consequence is restated. Both of its claims are proved
(`group_le`, `group_eq`; "Proof targets of version 0.4.1").

### F32 (R): Perft: is a move that ends the game before the last ply counted?

**Text.** 11.1: "Perft(d) counts the move sequences of length d. A move that
ends the game is counted and not expanded, and repetition is ignored."

**Problem.** For a move that ends the game before ply d the two sentences
disagree: it starts no sequence of length d, but "is counted".

**Readings.** (a) Perft(d) counts the sequences of d legal moves in which no
move but the last ends the game; a move that ends the game earlier adds 0.
(b) A move that ends the game is one leaf at whatever ply it is played.

**Example.** From the four values of 11.1 the two readings cannot be told
apart: no move of plies 1–3 from the initial position ends the game (escape:
`no_early_escape`; no legal move and `royal`: `results/short_wins.txt`). They
differ in set-up positions. Example 12 of 11.3,
`18pa/19/19/19/19/9CA9/19/19/19/19/19/19/19/19/19/19 b - 1`: perft 1 = 151
under both readings; 95 of the 151 moves win by escape; perft 2 = 55 under
(a) and 150 under (b); perft 3 = 8,285 under (a) and 8,380 under (b).

**Model.** (a) (`perft`, Maka/Game.lean; NOTES.md "Perft convention").

**Fix.** Say which. For (a): "Perft(d) counts the sequences of d legal moves
in which no move before the last ends the game. Repetition is ignored."

**Status (v0.4.1): resolved** (11.1, B.18): reading (a), which the model
takes. Example 12 of 11.3 now gives 151, 55 and 8,285, a regression test.
Its explanation of these values had a wrong count: F36 (resolved in v0.4.2).

### F33 (E): Test values marked as checked by one implementation are now checked by two

**Text.** 11.2: "The pair counts of the lion (56, 44, 12) are also derived in
`lean/FINDINGS.md` (F12); the other counts are from the Python script only."
11.3, example 6: "*Python script only.*" Example 11: "With `win_rule = royal`
the move is illegal (*Lean model only*)."

**Result.** The Lean model reproduces every value of 11.2 by evaluation:
24 single and 44 two-piece lion igui, 56 ordered pairs, 12 pairs with both
orders, 56 lion-dog igui. It also reproduces example 6: `10h10g11h10h` is
legal, and `10h11h10g10h` is neither legal nor accepted by the parser. All of
these are regression tests (`Tests/Regression.lean`, sections "11.2" and
"11.3"). So these marks can go.

Example 11 under `royal` is from this model, so a second run of it confirms
nothing new. By hand, from the text: under `royal` the emperor is exempt
(7.2), so after `10p10h` it is still an emperor on `10h`. The Gote deva on
`10g` steps F, which for Gote is towards rank `p`, so it can capture on
`10h`. A deva is not an emperor, so 7.3 forbids the move. The value is right,
but the mark "*Lean model only*" stays until another implementation checks it.

**Fix.** Remove the two "Python script only" marks; keep the mark on example 11.

**Status (v0.4.1): resolved** (11): every mark is removed, including the one on
example 11, which the Python script now checks under `royal`. Which values the
model confirms, and how, is now recorded in NOTES.md ("Section 11 of
RULES.md"), as section 11 says.

### F34 (E): "Version 0.4 resolves the 29 findings"

**Text.** RULES.md, introduction: "Version 0.4 resolves the 29 findings of
the Lean 4 formalization of version 0.3". Appendix D, F3: "Sentence replaced
by an exact one". Specification.md 9.7: "`RULES.md` version 0.4 resolves all
of them".

**Problem.** F3 is resolved only in part: the replacement sentence is again
false (F31). The new 7.3 explanation (F7, F14) is not exact (F30). The rules
themselves are resolved. Specification.md 9.7 says it correctly elsewhere:
its table says a spirit piece protected only by spirit pieces "may be
captured", not "is". Everything else in 9.7 agrees with the model and with
`results/`: the counts of findings by kind, the qualifications of 9.6, perft
1–4 under all four settings, and the six decided points.

**Fix.** After F30 and F31 are fixed, no change is needed. Otherwise:
"resolves the 29 findings; two explanatory sentences are corrected in
version 0.5".

**Status (v0.4.1): resolved** (introduction, Appendix D, Specification 9.7):
each version is said to resolve its own findings, and the F3 row says it was
made exact in 0.4.1. Specification 9.7 agrees with this file: six findings in
the second pass (two contradictions in explanatory text, one forced reading,
three editorial points), and its two sentences on the notation say exactly
what `parse_iff` and `same_piece_positions` prove. Its table row on the
converted emperor ("enemy spirit pieces do not count as protectors") is the
second statement of `emperor_capture`.

### F35 (E): "A spirit piece on an intermediate square" means an enemy one

**Text.** 4, odori: "A spirit piece (section 7.2) on an intermediate square is
treated like any other enemy piece: it may be jumped or captured, and
capturing it converts the mover."

**Problem.** A friendly spirit piece on an intermediate square is jumped, like
any friendly piece. The sentence does not say "enemy". The bullet above it
decides the case, so the game is not affected.

**Model.** Friendly pieces are always jumped.

**Fix.** "An enemy spirit piece (section 7.2) on an intermediate square …".

**Status (v0.4.1): resolved** (4).

---

## Findings on RULES.md v0.4.1

### F36 (C): Example 12: 96 first moves end the game, not 95

**Text.** 11.3, example 12: "Perft from this position is 151, 55 and 8,285
for depths 1 to 3: 95 of the 151 first moves win at once and contribute
nothing to the greater depths (section 11.1)."

**Problem.** The three values are right, but 96 first moves win at once: the
95 escapes, and `10f1a`, by which the capricorn captures the pawn on `1a`,
Gote's only piece. Gote then has no legal move and loses (9.3). With 95 the
arithmetic fails: 151 − 95 = 56 positions would remain, Gote has a move in
each of them, and Perft(2) would be at least 56. With 96, 55 positions
remain, each with one Gote move, which gives 55. F32 said "95 of the 151
moves win by escape", which is true; the words "by escape" were lost.

**Example** (regression test, example 12 in `Tests/Regression.lean`). 95 of
the 151 first moves end the game by their own result, and after `10f1a` the
game is over with "sente nomoves".

**Model.** Not affected: Perft counts every game-ending move the same way.

**Fix.** "… 95 of the 151 first moves win by escape, and `10f1a` captures
Gote's only piece, which leaves Gote without a legal move (section 9.3).
These 96 moves contribute nothing to the greater depths (section 11.1)."

**Status (v0.4.2): resolved** (11.3, example 12; Appendix D,
Specification 9.7): the explanation now counts 95 escapes and `10f1a`, 96
moves that end the game.

No other problem was found in the changed passages: section 4, 7.2, 7.3,
11.1, the new and changed examples 6, 11, 12 and 16, Appendix B items 18
and 19, Appendix D, and Specification.md 9.7. Every value and claim there
agrees with the model (NOTES.md, "Section 11 of RULES.md") or is proved
below.

## Proof targets of version 0.4.1

All three hold and are proved for every position whose board has 304 squares
(Proofs/V041.lean). In them, "attacked" and "protected" (9.4) are
`threatens p d f`: the side to move of `p` could capture an ordinary enemy
piece (a gold general, as in `protects`) put on `d`, with a piece other than
an emperor for which `f` holds. With `f` always true this is the test of 9.4
without the opponent's emperors (`threatens_all`). "Judged with the
emperor's start square empty" is `vacated p s`: the start square `s`
emptied, the opponent to move.

1. **7.3, first statement** (`emperor_to_empty`). For an emperor of the side
   to move on `s` and an empty square `d ≠ s`, the move `s` → `d` is legal
   iff `threatens (vacated p s) d (fun _ => true) = false`.
2. **7.3, second statement, with the converted emperor** (`emperor_capture`).
   For an enemy piece `e` on `d` that is not an unpromoted go-between, the
   capture is legal iff
   `threatens (vacated p s) d (fun r => !(o.win == .escape && e.spirit && r.spirit)) = false`:
   under `escape`, when `e` is a spirit piece, enemy spirit pieces do not
   count as protectors; every other piece counts. Both statements are cases
   of `emperor_rule`: the pieces that count are those that could capture the
   emperor as it stands on `d` after the move.
3. **7.2** (`group_le`, `group_eq`). No move raises the number of pieces of a
   base on the board (`group_le`: any move with a piece on its start square,
   any base, so both groups). A legal move that captures exactly one spirit
   piece, made by a piece that is not exempt, leaves the numbers of both
   groups unchanged (`group_eq`). The third case of the sentence in 7.2, a
   move that captures no spirit piece, is not a separate theorem: no spirit
   piece is then captured or converted, and the moving piece keeps its base.

How the 7.3 proof works: the position after the emperor's move and
`vacated p s` with an ordinary piece on `d` differ only on `d`. Every move
generator sees the piece on `d` only through `canLand` and `capturable`
(colour, spirit piece, unpromoted go-between), except the order rule for
two-piece lion igui (10.3), which looks at spirit groups. Whether a lion igui
captures on `d` does not depend on that rule (`lionIgui_captures`). So the
capture test gives the same answer in both positions, except that an enemy
spirit piece cannot capture a converted emperor (`canCaptureNE_agree`).

---

## Comparison with Specification.md

### F24 (E): "Four empty ranks separate the two rows of pawns"

**Text.** Specification 2: "Four empty ranks separate the two rows of pawns and two
empty ranks separate the go-betweens." RULES 3.4: "Ranks `h` and `i` are empty."

**Problem.** The pawns stand on `f` and `k`; between them are ranks `g` `h` `i`
`j`, but `g` and `j` hold the go-betweens. Four ranks separate the pawns, two
**empty** ranks separate the go-betweens *(proof: `start_ranks`)*.
Specification 9.6 says it correctly ("four ranks separate the pawns").

**Fix.** "Four ranks separate the two rows of pawns (the go-betweens stand on the
outer two), and two empty ranks separate the go-betweens."

**Status (v0.4): resolved** in Specification 2.

### F25 (C): Are spirit pieces captured by odori?

**Text.** Specification 9.4, point 15: "The dark spirit and the other three kinds
are jumped without capture (Blog 02 post 58)." Specification 5.5: "They can be
jumped over by odori". RULES 7.2, rule 2: conversion happens "for every way of
capturing (displacement, an odori capture of a jumped piece, igui)".

**Readings.** (a) Spirit pieces may be jumped (Specification 5.5) and, by the
general odori rule, also captured; (b) spirit pieces on intermediate squares are
always jumped and never captured (Specification 9.4, point 15, read as a rule).

**Model.** (a), as RULES.md states it.

**Fix.** Specification 9.4, point 15: "… may be jumped without capture (Blog 02
post 58)", or add the restriction to RULES 4 and 7.2 if (b) is meant.

**Status (v0.4): resolved** in Specification 5.5 and 9.4 (point 15): reading (a).

### F26 (E): "The result depends only on where the pieces stand"

**Text.** Specification 7.1: "Under the provisional rules both promotion and the
result of the game depend only on where the pieces stand, so no extra state is
needed." 9.6: "Promotion and the result of the game depend only on where the
pieces stand".

**Problem.** Repetition (9.3) depends on the earlier positions. The SFEN does
not need extra state for it, but the result is not a function of the position.

**Fix.** "… depend only on where the pieces stand, apart from repetition".

**Status (v0.4): resolved** in Specification 7.1 and 9.6 ("repetition aside").

### F27 (E): `+` and the go-between in the specification

**Text.** Specification 7.5: "Trailing `+`: The piece promotes on this move".
RULES 10.2: "with `+` appended when the moving piece changes kind on that move
(promotion or conversion)". Specification 5.1: "A piece cannot land on a square
that holds a go-between"; 5.7: "No piece can move onto the square of a
go-between".

**Problem.** The specification omits conversion and "enemy unpromoted"
(RULES 4, 7.4).

**Fix.** Align the specification's wording with RULES.md.

**Status (v0.4): resolved** in Specification 4, 5.7 and 7.5.

### What agrees

Checked by evaluation (`Proofs/Tables.lean`, `Proofs/Initial.lean`) or by
reading, with no difference found:

* the 50 codes and names, 24 walkers / 14 runners / 12 kinds of the odori group, the
  counts per kind (96 per side), and the movements of every unpromoted and
  promoted kind (RULES 3.2, 3.3 vs Specification 3, 7.2, 7.3);
* the promotion classes: 29 enter-type, 14 exit-type, 7 never under `camp`
  (`camp_classes`); 43 promoting kinds under `camp`, 45 under `capture`
  (`promoting_counts`);
* the options and their four combinations (RULES 1 vs Specification 6.1, 6.2);
  the deciding pieces per setting; the royal pieces;
* the initial position: the diagram of 3.4, the SFEN of 3.4, Specification 7.4
  and the table of Specification 2 (`diagram_eq_sfen`, `start_parses`); 180°
  symmetry (`start_symmetric`); colours of capricorns, bishops, flying dragons
  (`start_colours`); unprotected pawns (`unprotected_pawns`, with F14's reading);
* the 9.6 table facts: only the go-between and angry boar share a movement
  (`walkers_distinct`), the mirror and rotation relations of the revised pieces
  (`mirror_relations`), the promoted walkers slide where they stepped
  (`promoted_walkers_slide`).

## Appendix B

Which conventions of Appendix B (version 0.4.2, unchanged since 0.4.1) the model needs. B.1–B.9 were
in version 0.3; the remarks on them refer to that version and are resolved.
B.10–B.18 are new in version 0.4 and add the conventions that version 0.3
lacked. B.19 is new in version 0.4.1, and B.18 changed.

| | Convention | Needed? |
|---|---|---|
| B.1 | Only start and final squares count; only a capricorn crosses the camp edge twice | Yes, for escape; for promotion it has no case (F15) |
| B.2 | Enter-type promotes on any move ending in camp | Yes, for set-up positions (`setupPawn`) |
| B.3 | Conversion before promotion; converted piece does not win | Yes |
| B.4 | Igui geometry, lion move = leap within distance 2 | Yes (F12) |
| B.5 | Order of capture, canonical form, `+` for conversion; identity by written form | Yes (F1; v0.3 defined identity by position) |
| B.6 | Emperor cannot stay; "can capture" by sections 4–8 | Yes (F6) |
| B.7 | `+HM`, `+CA` only under `capture` | Yes |
| B.8 | Under `royal`, no royal piece = finished game, before "no legal move" | Yes (F5) |
| B.9 | Ply limit, adjudication are engine settings | No (the model has no limit; target (j) proves that games end anyway) |
| B.10 | Order after a move: win, repetition, no legal move | Yes (F4); the model's order |
| B.11 | The start position counts for repetition | Yes (F8) |
| B.12 | Emperor's test on the completed move | Yes (F7); its restatement in 7.3 is proved (F30; `emperor_to_empty`, `emperor_capture`) |
| B.13 | The last captured spirit piece decides a conversion | Yes (F28) |
| B.14 | Igui of a go-between by any igui piece; only odori captures a jumped piece | Yes (F2, F29) |
| B.15 | "Attacked", "protected" with an ordinary enemy piece | No rule uses them; the checks of 11.1 do (F14) |
| B.16 | The list of immobile pieces | No; it is a theorem of the model (`immobile_list`) |
| B.17 | SFEN separators, move number, what a move parser accepts | Yes (F9, F10, F11; `parse_iff`) |
| B.18 | Perft convention | For the checks only; reading (a), as the model (F32) |
| B.19 | The two groups of spirit pieces | No rule depends on the names; the consequence in 7.2 is proved (`group_le`, `group_eq`) |
