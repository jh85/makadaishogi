# Notes on the Lean formalization (step 2)

The executable model of `RULES.md`, the findings it produced, the computed
checks and the proofs. It was written from version 0.3 (2026-12-01) and
brought to versions 0.4, 0.4.1 and 0.4.2 (2026-12-02): all rules of these
versions agree with the model's readings, so the only change to the model is
the 9-digit limit of the move number (10.1, F9). Versions 0.4.1 and 0.4.2
changed no rule. Lean 4 core only (toolchain pinned in `lean-toolchain`:
`leanprover/lean4:v4.36.0`), no Mathlib, no `native_decide`, no `sorry`.

## What is here

| Path | Contents |
|---|---|
| `Maka/Basic.lean` | Board, squares (`y * 19 + x`, `x = file − 1`, `y` = rank index, `a` = 0), sides, relative directions, options, the enemy camp (RULES 1, 2). |
| `Maka/Pieces.lean` | The 50 kinds, codes, counts, groups, `camp` timing, the promotion classes, the piece classes of 6, 7.2, 9.1, 9.2, and the movement table of 3.2 and 3.3 as data (`Movement` components). |
| `Maka/Position.lean` | Positions, square names, the SFEN printer and parser (10.1), the start position (3.4). |
| `Maka/Diagram.lean` | The diagram of 3.4, verbatim, and a reader for it. |
| `Maka/Moves.lean` | One generator per movement component (4, 6, 7.1, 7.3), "may capture" (4, 7.2, 7.4), the canonical lion-igui order (10.3), "can capture" without emperors (9.4). |
| `Maka/Turn.lean` | Turn resolution in the order of section 5 (movement, conversion, promotion, result), the emperor's test (7.3), legal moves, "can capture" (9.4), escape (9.1) and royal (9.2) results. |
| `Maka/Notation.lean` | Written moves (10.2): printer and parser. |
| `Maka/Game.lean` | Games: history, repetition (9.3), "no legal move", the no-royal rule, perft. |
| `Maka/Checks.lean` | The computed checks of phase 2 (`maka-lean check …`). |
| `Main.lean` | `maka-lean`, the line protocol below. |
| `Tests/Regression.lean` | `#guard` checks, run on every build: the example of every finding, the accept and reject cases of 10.1, round trips, the test values of section 11. |
| `Proofs/` | The theorems of phase 3. `Proofs/Summary.lean` prints the axioms of each (`results/axioms.txt`). |
| `Proofs/SamePiece.lean` | v0.4, 10.3: two different moves of the same piece lead to different positions. |
| `Proofs/Parse.lean` | v0.4, 10.2: the move parser accepts exactly the written forms of the legal moves, with or without `+`. |
| `Proofs/V04.lean` | v0.4: counterexamples to two explanatory sentences (F30, F31). |
| `Proofs/V041.lean` | v0.4.1: the restatement of 7.3 and the consequence in 7.2, proved for all positions. |
| `Proofs/Colours.lean` | 11.1: opposing capricorns, bishops and flying dragons never capture each other while unpromoted (all reachable positions). |
| `FINDINGS.md` | The findings: F1–F29 on version 0.3 with their status in 0.4, F30–F35 on version 0.4 with their status in 0.4.1, F36 on version 0.4.1 with its status in 0.4.2. |
| `results/` | Perft, sample positions, outputs of the checks (list below). |

About 1,500 lines of model, checks and `Main.lean`, 4,000 lines of proofs
(of which about 190 are generated one-line kernel checks in
`Proofs/ShortWins.lean`), 400 lines of tests.

## Build and run

```
./build.sh                       # model, maka-lean, Tests, all Proofs
./build.sh Tests                 # model and regression tests only
.lake/build/bin/maka-lean        # line protocol on stdin/stdout
.lake/build/bin/maka-lean check perft 4
lake env lean Proofs/Summary.lean > results/axioms.txt
```

`build.sh` runs `lake build` in a systemd user scope capped at 30 GB
(`MAKA_MEM`, no swap), at `nice` 19, with `LEAN_NUM_THREADS=2`: a kernel check
that runs away is killed alone and the rest of the machine is safe.
`lake env lean …` for a single file should be run the same way
(`systemd-run --user --scope -q -p MemoryMax=20G -p MemorySwapMax=0 …`).

**Time and memory** (v0.4, 2026-12-02, under the cap). A clean build takes
about 20 minutes, almost all of it in `Proofs/ShortWins.lean` (about 1,020 s);
the whole build peaks at 7 GB. The other heavy modules are `Proofs/Pawns.lean`
(150 s), `Proofs/Initial.lean` (85 s) and `Proofs/Immobile.lean` (30 s);
`Proofs/V04.lean` takes 25 s and 2.3 GB at most, `Proofs/SamePiece.lean`,
`Proofs/Parse.lean`, `Proofs/V041.lean` and `Proofs/Colours.lean` a few
seconds each (V041: 3 s, 0.8 GB; Colours: 5 s, 1.4 GB; neither evaluates a
position other than the initial one). `results/` takes about 80 minutes to
regenerate, one process after another (compiled code; 14 MB at most per
process): 66 minutes for `random rich`, 9 for `check short 4`, 2 each for
`random start` and perft 1–4.

## The `maka-lean` protocol

One command per line on stdin, one reply line per command on stdout
(`transitions` and `divide` print several lines and end with `end`).
Squares and moves are written as in RULES.md 10.2. The program starts with
the default options (`escape`, `camp`) and the initial position.

| Command | Reply |
|---|---|
| `options <escape\|royal> <camp\|capture>` | `ok`, or `error bad options`. Keeps the current game; the next `position` parses under the new options. |
| `position startpos [moves m1 m2 …]` | `ok`, or `error <reason>` (illegal move, game over before a move). |
| `position sfen <board> [<side> [- [<n>]]] [moves m1 m2 …]` | as above; the SFEN is parsed under the current `promotion` option (10.1). |
| `legal` | `legal m1 m2 …`: every legal move once, in the canonical form of 10.3, with `+` exactly when the piece changes kind, sorted as strings. Empty after the end of the game. |
| `play <move>` | `ok <canonical move>` or `error illegal move <move>` / `error game over`. The move is accepted with or without `+` (also a `+` that is not due); every other string is rejected, including a two-piece lion igui in the other order (10.2; `parse_iff`). |
| `status` | `status ongoing`, `status win <sente\|gote> <reason>` or `status draw <reason>`; reasons `escape` (9.1), `royal` (9.2, capture of the last royal piece), `noroyal` (9.2, a position without a royal piece), `nomoves` (9.3), `repetition` (9.3). |
| `sfen` | `sfen <board> <side> -` of the current position. |
| `transitions` | one line per legal move: `<move> <sfen of the result> <ongoing \| win … \| draw …>`, sorted; then `end`. The result is that of the move itself (9.1, 9.2), without repetition. |
| `perft <d>` | `perft <n>` from the current position (convention below). |
| `divide <d>` | `<move> <n>` per legal move, then `end`. |
| `bypiece` | `bypiece CODE:n …`: legal moves per moving piece code. |
| `counts` | `counts CODE:n …`: pieces on the board per code. |
| `symcheck` | `symcheck ok` or `symcheck FAIL …` (180° rotation with colours swapped, below). |
| `dupcheck` | `dupcheck a=b …`: pairs of legal moves that lead to the same position (F1). |
| `quit` | ends the program (so does end of input). |

Unknown commands give `error unknown command`.

Command-line forms: `maka-lean check initial | line | short <d> | perft <d> [<win> <prom>] | random <seed> <games> <plies> <every> <file> [rich]`
and `maka-lean roundtrip <file>` (SFEN and move round trips on a file of
sample positions).

**Perft convention.** Perft counts sequences of legal moves of length d.
A move that ends the game (9.1, 9.2) is counted at the last ply and not
expanded before it. Repetition is ignored (perft works on positions, not
games). A position that the no-royal rule of 9.2 has already ended has no
moves. This is the convention of RULES.md since v0.4.1 (11.1), which settles the
second reading that the wording of v0.4 allowed, in which a move that ends
the game before the last ply is also counted (F32). The numbers of 11.1 are
the same under both readings, because no game ends in plies 1–3 from the
initial position; example 12 of 11.3 tells them apart (151, 55, 8,285).

An example session is `results/session_example.in` with its output
`results/session_example.out`.

## Readings the model takes

Version 0.4 states as rules all the readings that version 0.3 left open, and
in each case it adopts the model's reading (FINDINGS.md, status of F1–F29).
Version 0.4.1 adds the perft convention, again the model's (F32):

* "can capture" (9.4) uses the moves allowed by sections 4–8, whether or not
  the game has ended (F6); the emperor's test and condition 4 of 9.1 are made
  in the position after conversion and promotion (F7);
* a `+DS`/`+DV` may capture an unpromoted go-between by igui (F2);
* end conditions (9.3): after a move, the result of the move (9.1, 9.2), then
  repetition, then "no legal move" (F4); before the first move, the no-royal
  rule, then "no legal move" (F5); the start position counts for repetition
  (F8). `Game.play` and `Game.status` (Maka/Game.lean) test exactly in this
  order, for set-up positions under `escape` as well;
* among the captured spirit pieces the last one decides a conversion (F28);
* a move is identified by its written form; moves of different pieces are
  different moves even when they lead to the same position (F1);
* the canonical order of a two-piece lion igui is rank first (`a` to `p`),
  then file (19 to 1) (example 6 of 11.3).

* perft: a game that ends before the last ply contributes nothing (F32,
  "Perft convention" above).

No reading is open in version 0.4.2.

## Status of the targets

"Proved" means checked by Lean without `sorry`, using at most the standard
axioms `propext`, `Classical.choice` and `Quot.sound` (`results/axioms.txt`).
Finite facts are checked by `decide +kernel`, that is by evaluation in the
kernel; this adds no axiom.

| | Target | Status | Lean names |
|---|---|---|---|
| a | Move resolution is total and deterministic | **Proved**, by construction: `applyMove`, `playMove` and `Game.play` are total functions (no `partial`) of the options, the position and the move, and the move is a function of its written form (c). Also proved: the board after a move depends on the captured squares only as a set; the side to move alternates; the board keeps 304 squares; the mover stands on the final square with its colour. | `board_by_set`, `resolution_shape`, `resolution_mover` |
| b | The result is one of four; the end conditions of 9 never conflict given the order of 9.3 | **Proved in part.** The four-way split is by the type (`Option Result`). Version 0.3 stated no order, and two conflicts are real (F4: an escape that is the fourth occurrence; F5: no royal piece and no legal move in a set-up position); version 0.4 states the model's order (9.3). With it: a winning move wins even when it repeats (`play_win_first`); a repetition is reported as such (`status_result`); a finished game offers no move (`legal_after_end`); under `royal` the no-royal rule fires only in a set-up position, never after a move (`royal_static_only_setup`). | as listed |
| c | Written moves are unambiguous; no two emitted moves lead to the same position | **Proved** in the form of version 0.4 (10.2, 10.3). Two moves with on-board squares and the same written form are equal (with or without `+`), so are two legal moves; the parser accepts a string iff it is the written form of a legal move, with or without one trailing `+` (`parse_iff`). **Two different moves of the same piece lead to different positions** (`same_piece_positions`, for every generated move; `same_piece_legal`): from the position after the move one reads off the final square and the set of captured squares, and the order of capture is fixed by the geometry except for a two-piece lion igui with both pieces adjacent to the lion, where both orders are emitted only if they convert the lion differently. Across pieces it is false (F1, `same_position_two_moves`); version 0.4 no longer claims it. | `written_injective`, `legal_written_injective`, `parse_legal`, `parseMoveChars_exact`, `parse_iff`, `same_piece_positions`, `same_piece_legal`, `same_position_two_moves` |
| d | SFEN round trip; the parser accepts and rejects exactly what 10.1 says | **Proved for the start position** (`start_parses`, every option setting) and that the parser always yields a 304-square board (`parseSfen_size`). **Tested**: the round trip print → parse → print on all sample positions (`maka-lean roundtrip`, `results/roundtrip.txt`), and every accept and reject case of 10.1 as `#guard`s. A general proof would need the printer–parser inverse on all boards; it was not attempted (it is routine but long: the run-length encoding of empty squares and the two-letter tokens). | `start_parses`, `parseSfen_size` |
| e | "Can capture" is well defined | **Proved.** `canCapture` and the emperor's test are defined without recursion; the emperor's test looks only at the non-emperor moves of the opponent (`emperorSafe_def`); `canCapture` equals "has a legal move in which that piece is captured" (`canCapture_eq`). | `canCapture_eq`, `emperorSafe_def` |
| f | Invariants of reachable positions | **Proved**: under `camp` no unpromoted enter-type piece stands in its enemy camp; promotion is final and every changed piece is a valid promoted piece of table 3.3 with a non-empty movement; every piece is valid under the options; an unpromoted go-between is never displaced; lion-type pieces never displace; no spirit piece captures a spirit piece; the number of pieces never goes up. **The 7.2 claim is false** and the counterexample is proved (`spirit_claim_false`, F3). | `camp_invariant`, `promotion_final`, `promoted_moves_nonempty`, `valid_invariant`, `gb_not_displaced`, `lion_not_displacing`, `spirit_no_spirit`, `count_le`, `spirit_claim_false` |
| g | No side wins in fewer than three own moves; the line wins | **Proved in part.** Under `escape`, no legal move of plies 1–4 ends the game (`no_early_escape`), so neither side wins by escape in fewer than three own moves. The line of 11 is legal, ends nothing, and then the free king on 4f has exactly the 13 exits of 11, of which the 10 listed win and the 3 others do not because Gote can capture there (`line_escape_camp`, `line_escape_capture`); under `royal` no move after the line ends the game (`line_royal`). **Tested only**: that no position of plies 1–4 lacks a legal move (the 9.3 way to win), and the `royal` setting for plies 1–4 (exhaustive search, `results/short_wins.txt`, all four settings). | `no_early_escape`, `line_escape_camp`, `line_escape_capture`, `line_royal` |
| h | Tables | **Proved** by evaluation: 50 kinds, 96 pieces per side; 29 / 14 / 7 under `camp`, 45 promoting and 5 non-promoting under `capture` (43 promoting under `camp`); the 19 promoted walkers slide where they stepped; the 18 promoted golds; among the 24 walkers only GB and AB share a movement (and none would with the 2017 boar, F, L, R); the mirror and rotation relations of Specification 3; exactly LC, RH, DV, DS are not left–right symmetric. | `base_count`, `codes_ok`, `piece_counts`, `camp_classes`, `promoting_counts`, `promoted_walkers_slide`, `promoted_golds`, `walkers_distinct`, `walkers_distinct_if_boar_FLR`, `mirror_relations`, `asymmetric_kinds` |
| i | Initial position | **Proved** by evaluation: the diagram equals the SFEN; 180° symmetry; counts; four ranks between the pawns, two empty ranks between the go-betweens; colours of CA, BI, FD; 79 moves under every setting, none capturing or promoting, the lion dog's three; the unprotected pawns are exactly 16k, 4k, 16f, 4f (with the reading of "protected" of F14). | `diagram_eq_sfen`, `start_symmetric`, `start_counts`, `start_ranks`, `start_colours`, `start_moves`, `start_quiet`, `start_lion_dog`, `unprotected_pawns` |
| j | Every game terminates | **Proved.** A game played by legal moves from any 304-square position (in particular any position the SFEN parser accepts) has at most 3·\|U\| + 1 positions, U an explicit finite list of positions; the argument is 9.3 plus finiteness. | `game_terminates`, `game_terminates_sfen` |
| k | Immobile pieces | **Proved**: a piece whose movement components reach no square from where it stands has no move in any position, hence no legal move; the complete list, by evaluation over every piece and square: unpromoted PA, LA, ST, IR and promoted +ST, +IR on the far rank; KN on the last two ranks; LC on its 19a, RH on its 1a (Sente; Gote rotated). Under `camp` the unpromoted PA, LA, ST, IR, KN cases arise only in set-up positions (`camp_invariant`); LC, RH (exit-type), +ST and +IR arise in play. Under `capture` all of them arise in play. `+HM`, `+CA` (gold) are never immobile. | `immobile_no_moves`, `immobile_no_legal`, `immobile_list` |

Rotation symmetry (phase 2) is **tested only**: legal moves, the positions
after them and their results commute with a 180° rotation plus colour swap on
every one of the 53,045 sample positions (0 failures, `results/random_*.txt`).
The proof would follow the plan of the Tenjiku notes (NOTES.md there,
"Theorem (g)").

The statements that version 0.4.1 adds to 7.2 and 7.3 are proved for all
positions (`Proofs/V041.lean`; FINDINGS.md, "Proof targets of version
0.4.1"): the restatement of the emperor's rule with "attacked" and
"protected" judged with its start square empty (`emperor_to_empty`,
`emperor_capture`, both from `emperor_rule`), and the numbers of pieces of
the two spirit groups (`group_le`, `group_eq`).

The claim of 11.1 that the opposing capricorns, bishops and flying dragons
never capture each other while unpromoted and unconverted is proved for
every position reachable from the initial one, under every option setting
(`Proofs/Colours.lean`). Every move of such a piece, captures included, stays
on the colour of its start square (`trio_moves_colour`: diagonal slides,
diagonal odori and diagonal hooks change file and rank by the same parity);
so each one stays on the colour it had in the initial position
(`trio_colours`, an invariant like `valid_invariant`), and the opposing ones
of a kind stand on opposite colours (`trio_no_capture`). The claim holds per
kind, as 11.1 says: Sente's capricorn stands on colour 1, Sente's bishops and
flying dragons on colour 0, so a bishop may capture the enemy capricorn
(guard `biCa`).

## Section 11 of RULES.md

RULES.md (v0.4.2) section 11 points here for which of its values the model
confirms and how. Its values come from a Python script; the model was
written independently of it. How:

* **proof**: a theorem checked by the Lean kernel (`decide +kernel` on the
  position, or a general proof), listed in `results/axioms.txt`;
* **guard**: a `#guard` in `Tests/Regression.lean`, evaluated on every build;
* **results**: computed by the compiled program, output in `results/`.

Every value and claim of the section is confirmed. The explanation of
example 12 had a wrong count in v0.4.1 (F36); v0.4.2 corrects it.

| Value or example | Confirmed | How |
|---|---|---|
| 11.1: 192 pieces, 96 per side, 50 kinds, the counts of 3.2 | yes | proof (`start_counts`, `base_count`, `piece_counts`); results (`initial_checks.txt`) |
| 11.1: symmetric under a 180° rotation | yes | proof (`start_symmetric`); guard |
| 11.1: 79 legal moves, for Gote too | yes | proof under all four settings (`start_moves`); guard |
| 11.1: none captures or promotes | yes | proof, default options (`start_quiet`); guard; results (`initial_checks.txt`, both sides to move) |
| 11.1: the breakdown by kind (pawns 17 … reclining dragon 1) | yes | guard; results (`initial_checks.txt`) |
| 11.1: the lion dog's moves `10m10j`, `10m13j`, `10m7j` | yes | proof (`start_lion_dog`); guard |
| 11.1: the unprotected pawns `16k`, `4k`, `16f`, `4f` | yes | proof (`unprotected_pawns`, "protected" of 9.4); guard |
| 11.1: opposing capricorns, bishops, flying dragons on squares of opposite colour | yes | proof (`start_colours`) |
| 11.1: … so they can never capture each other while unpromoted and unconverted | yes | proof for all reachable positions (`trio_no_capture`, from `trio_moves_colour` and `trio_colours`); guard that across kinds a capture is possible (`biCa`) |
| 11.1: the three-move line, the 10 winning exits and the 3 that do not win | yes | proof under `escape`, both promotion rules (`line_escape_camp`, `line_escape_capture`); under `royal` no move after the line ends the game (`line_royal`); guard |
| 11.1: no side wins in fewer than three of its own moves | yes | proof for escape (`no_early_escape`, plies 1–4); results for `royal` and for "no legal move" (`short_wins.txt`, plies 1–4, all four settings) |
| 11.1: perft 1–4 = 79, 6,241, 510,894, 41,823,861, under all four settings | yes | results (`perft.txt`); depth 1 also by proof (`start_moves`) |
| 11.1: no game from the initial position ends within four plies | yes | proof for escape (`no_early_escape`); results (`short_wins.txt`) |
| 11.2: lion: 24 single igui, 44 of two pieces, 56 ordered pairs, 12 with both orders | yes | guard |
| 11.2: lion dog: 56 igui | yes | guard |
| 11.3, 1: `10h9h10h` and `8h9h8h` legal, same position | yes | proof (`same_position_two_moves`); guard |
| 11.3, 2: igui of a go-between by a Buddhist spirit; `10h9h` illegal | yes | guard |
| 11.3, 3: `10j10i10h10j+` leaves one Buddhist spirit | yes | proof (`spirit_claim_false`); guard |
| 11.3, 4: both orders legal, teaching king or Buddhist spirit | yes | proof of the first (`f31_no_dark_spirit`); guard for both |
| 11.3, 5: `10h10g9g10h` legal, `10h9g10g10h` not a legal move text | yes | guard (legal moves and parser) |
| 11.3, 6: `10h10g11h10h`, rank before file | yes | guard (legal moves and parser) |
| 11.3, 7: exactly four moves to `9f` | yes | guard |
| 11.3, 8: no move to `9f` | yes | guard |
| 11.3, 9: `9i9h9f+` converts; `9i9f` changes nothing | yes | guard |
| 11.3, 10: `10i10g` and `10i10h10i`; no jump-and-capture of the go-between | yes | guard |
| 11.3, 11: `10p10h+` legal under `escape`, `10p10h` illegal under `royal` | yes | guard, all four settings |
| 11.3, 12: `10f11g` wins, `10f12f` does not | yes | guard |
| 11.3, 12: perft 151, 55, 8,285 | yes | guard |
| 11.3, 12: 95 first moves win by escape, and `10f1a` leaves Gote without a legal move: 96 end the game | yes | guard (95 escapes; "sente nomoves" after `10f1a`); corrected in v0.4.2 (F36) |
| 11.3, 13: `10c12h` wins, `10c12a` does not | yes | guard |
| 11.3, 14: draw at the twelfth move; the escape that repeats wins | yes | guard |
| 11.3, 15: no legal move, Sente loses | yes | guard; the general fact by proof (`immobile_no_legal`, `immobile_list`) |
| 11.3, 16: `10j10i`, `10j10h` illegal under both win rules; `10j10g+` legal by default | yes | guard, all four settings; the same position without the Gote king by proof (`f30_capture_illegal`); the rule behind it by proof (`emperor_to_empty`, `emperor_capture`) |

## Results

| File | Command | Contents |
|---|---|---|
| `perft.txt` | `maka-lean check perft 4` | perft 1–4, all four settings |
| `initial_checks.txt` | `maka-lean check initial` | section 11 values in the initial position |
| `line_checks.txt` | `maka-lean check line` | the three-move line |
| `short_wins.txt` | `maka-lean check short 4` | game-ending moves and positions without moves, plies 1–4 |
| `random_start.txt`, `sample_positions_start.txt` | `maka-lean check random 1 40 600 5 results/sample_positions_start.txt` | random games from the initial position: symmetry, move identity, invariants |
| `random_rich.txt`, `sample_positions_rich.txt` | `maka-lean check random 7 160 600 5 results/sample_positions_rich.txt rich` | the same from a start with emperors, princes and spirit pieces |
| `roundtrip.txt` | `maka-lean roundtrip <file>` on both sample files (split into chunks run in parallel, summed) | SFEN and move round trips: 53,045 positions, 8,371,779 legal moves, 0 failures |
| `axioms.txt` | `lake env lean Proofs/Summary.lean` | axioms of every main theorem |
| `session_example.in/.out` | `maka-lean < session_example.in` | a protocol session |

Random play picks a capturing move with probability 1/2 when there is one,
otherwise a uniform legal move (`pickMove`, a fixed 64-bit LCG), so that
captures, conversions and endings are reached.

## What was hard, and what it cost

1. **Kernel memory.** `decide +kernel` keeps every intermediate term until
   the declaration is checked. On this 304-square board one evaluation of
   `legalMoves` costs about 2.5 GB, one "can capture" about 1.4 GB, one board
   scan after a move about 1 GB. The first `Proofs/ShortWins.lean` asked for
   hundreds of these in four theorems; it ran out of the machine's memory
   (killed at more than 40 GB under a cap). The fix: one theorem per position
   (158 generated one-line theorems for the first moves), a cheap legality
   test through the moving piece only (`moveOK`, with `legal_of_moveOK`), and
   lemmas that turn local facts into global ones (`noDecider_move`: only the
   moved piece can enter the camp; `royals_pos`: an untouched king keeps the
   count of royal pieces positive). Peak memory went from >40 GB to about 7 GB.
   `Proofs/Pawns.lean` had the same problem (38 "can capture" tests in one
   theorem, 26 GB) and the same fix (one theorem per pawn, 3.5 GB).
   Lesson: in a large variant, state kernel checks per position and per piece,
   and prove the bridge lemmas rather than evaluating whole move lists.
   The v0.4 work met the problem again: `f30_capture_illegal` evaluated
   `legalMoves` in a position with an emperor, which runs the 7.3 test (a
   move, then a scan for captures) for each of its ~300 destinations, and
   went past 20 GB. With the bridge lemma `not_legal_of_unsafe` (a move of an
   emperor that fails the 7.3 test is not legal), the theorem needs one 7.3
   test and 2.3 GB. Without a memory cap this ran the machine out of memory
   (47 GB, with other jobs running). Since then `build.sh` runs under a cap.
2. **Lessons carried over from Tenjiku** (its NOTES.md): squares are plain
   `Nat` (no `abbrev`), so `omega` works; `DecidableEq` everywhere, no derived
   `BEq`; each generator is a top-level function; the SFEN parser and printer
   work on `List Char` with structural recursion so that the kernel can run
   them (`String` functions use well-founded recursion that the kernel does
   not unfold). The board-size hypothesis (`board.size = 304`) still appears
   in many theorems.
3. **Reading literally.** The findings that cost the most thought were those
   where RULES.md is self-referential (F6: "legal move" in "can capture" and
   the end of the game) or where an explanatory sentence is false (F3, F21) —
   an implementation that trusts the explanation diverges from the rule.
4. **Move identity.** Version 0.3 defined identity by the resulting position.
   That is false across pieces (F1) and costly to test; the model defines a
   move by its written form, which made (c) provable, and version 0.4
   adopted it. The same-piece statement of 0.4 needed a proof over every
   generator: each lists its captured squares by strictly increasing distance
   from the start square, except the lion igui of two adjacent pieces.
5. **The 7.3 restatement** (v0.4.1) is a statement about all positions, so it
   could not be evaluated. It compares the position after the emperor's move
   with the same position holding an ordinary piece on the destination. Every
   generator sees that square only through "may capture" and "may displace"
   (colour, spirit piece, unpromoted go-between), except the order rule of a
   two-piece lion igui (10.3), which looks at spirit groups. The way out was to
   show that whether a lion igui captures on a square does not depend on the
   order rule (`lionIgui_captures`), which needed a small geometry lemma
   (two king steps stay within the lion's 24 squares).

## Sorry and native_decide

None.
