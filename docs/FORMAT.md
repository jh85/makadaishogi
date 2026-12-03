# Maka dai shogi engine: formats and interfaces

The normative definitions are in [RULES.md](RULES.md) (v0.4.2): the
position and move notation in section 10, the end of the game in section
9. This file describes the engine's interfaces: the command line, the
batch protocol, the random player and its engine settings, and the check and mate
model of the mate solver.

## Board, pieces, SFEN and moves

As RULES.md section 10. Files 1–19 from Sente's right to Sente's left,
ranks `a`–`p` from Gote's back rank to Sente's; a square is the file number
and the rank letter (`10p` is Sente's king). Internally a square is
`y * 19 + x` with `x = file - 1` and `y = rank letter - 'a'`.

Piece codes are the two letters of table 3.2, uppercase for Sente and
lowercase for Gote, and `+` with the code of the original piece for a
promoted or converted piece (`+DS`, `+DV`). Free king, dragon king, dragon
horse, lion and lion dog never promote, so `+FK`, `+DK`, `+DH`, `+LI` and
`+LD` are rejected; `+HM` and `+CA` exist only with `--promotion capture`.

```
<board> <side to move> - <move number>
```

Fields may be omitted from the right (defaults `b - 1`), and the parser
rejects everything 10.1 rejects. `startpos` on the command line is the
initial position:

```
laeasttiircosigodskidvgosicoirtisteala/rc1cs1om1rdflbtdebtflcl1cc1cs1rc/1or1ab1ew1bbphlikrbb1ew1ab1or1/dn1kn1vo1fdsdguldwrbdfd1vo1kn1dn/rorhsmsfvmbidhdkhmfkcadkdhbivmsfsmlcro/papapapapapapapapapapapapapapapapapapa/5gb7gb5/19/19/5GB7GB5/PAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPA/ROLCSMSFVMBIDHDKCAFKHMDKDHBIVMSFSMRHRO/DN1KN1VO1FDBDWRLDGUSDFD1VO1KN1DN/1OR1AB1EW1BBKRLIPHBB1EW1AB1OR1/RC1CS1CC1CLFLBTDEBTFLRD1OM1CS1RC/LAEASTTIIRCOSIGODVKIDSGOSICOIRTISTEALA b - 1
```

A move is its squares as in 10.2 (`<from><to>`, `<from><c1>[<c2>]<to>` for
odori captures and lion moves, `<from><c1>[<c2>[<c3>]]<from>` for igui),
with `+` when the piece changes kind (promotion or conversion). On input
the `+` is optional and ignored; legal move lists are printed in the
canonical form, sorted by the order of 10.2.

## Command line

```
maka moves  [SFEN|startpos] [moves...] [--by-piece]
maka perft  DEPTH [SFEN|startpos] [moves...] [--divide]
maka show   [SFEN|startpos] [moves...]
maka play   [--seed N] [--games N] [--max-plies N] [--adjudicate on|off]
            [--mate-nodes N] [--mate-ply N] [--avoid-mate 0|win|1|3]
            [--avoid-nodes N] [--sfen SFEN] [--quiet] [--show]
maka mate   [SFEN|startpos] [moves...] [--ply N] [--nodes N]
maka batch
options of every command: --win-rule escape|royal  --promotion camp|capture
```

The defaults are `--win-rule escape --promotion camp`. A SFEN may be one
quoted argument or separate fields. `perft` counts leaf positions with the
convention of 11.1: a move that ends the game is counted but not expanded,
and a position without a legal move (or, under the royal rule, without a
royal piece) has none. `--divide` marks the game-ending moves.

## Batch protocol

`batch` keeps a game (the position and its history, for repetition) and
reads one command per line. The commands shared with `maka-lean`
(`options`, `position`, `legal`, `transitions`, `sfen`, `status`) give
the same replies, so that `tests/leancheck.py` can compare the two; the
Lean model's `play` is `move` here.

| Command | Reply |
|---|---|
| `options <escape\|royal> <camp\|capture>` | `ok` |
| `position startpos [moves m1 m2 ...]` | `ok`, or `error ...` |
| `position sfen <fields> [moves ...]` | `ok`, or `error ...` (each move is validated; none after the game ended) |
| `legal` | `legal m1 m2 ...` (nothing once the game is over) |
| `transitions` | `<move> <board> <side> - <result>` for each legal move, then `end`; the result of the move alone (9.1, 9.2), without repetition: `ongoing` or `win <sente\|gote> <escape\|royal>` |
| `sfen` | `sfen <current position>` |
| `status` | `status ongoing`, `status win <sente\|gote> <reason>` or `status draw <reason>` |
| `move <move>` | `ok <canonical move>`, or `error ...` |
| `perft <depth>` | `perft <nodes>` |
| `seed <n>` | `ok`; seeds `go random` |
| `go random` | `bestmove <move>` or `bestmove none` |
| `mate <ply> <nodes>` | `mate mate <pv...>`, `mate nomate` or `mate unknown nodes\|ply\|over` (see below) |
| `display` | diagram |
| `quit` | — |

## Game status

The status of a game follows 9.3, tested in this order:

1. the result of the last move: `escape` (9.1) or `royal` (9.2);
2. `repetition`: the position (board and side to move) occurs for the
   fourth time; the start position counts; a draw;
3. `noroyal` (royal rule only): a side has no royal piece; that side loses,
   a draw if neither has one (this can only hold in a set-up position);
4. `nomoves`: the side to move has no legal move and loses.

## Random player and engine settings

`maka play` plays random against random from `startpos` or `--sfen`. Each
side draws from its own splitmix64 stream derived from the game's seed, so
a seed reproduces a game exactly; game *i* of a run uses seed + *i* − 1.

Two engine settings (RULES.md 9.5) can stop a game. A stopped game has no
result under the rules and is reported as such, not as a draw:

| Setting | Default | Meaning |
|---|---|---|
| `--max-plies N` | 4000 | stop after N plies (0 = no limit); reported as `cutoff` |
| `--adjudicate on\|off` | on | escape rule only: stop when neither side has a deciding piece left (no side can win by 9.1 any more; only `nomoves` or repetition could end the game); reported as `adjudicated` |

The ply limit is above the length of 99 % of uniform random games in every
setting (median / 99th percentile over 400 games: escape/camp 228 / 1186,
escape/capture 436 / 1907, royal/camp 1033 / 2669, royal/capture 1164 /
3062). Without these settings a game between random players under the
escape rule need not end (9.5).

Output per game: `game <i> seed <s>: <result> after <n> plies`, then (unless
`--quiet`) the `sfen`, `moves` and `final` lines. With more than one game a
summary counts results by status token (`win sente escape`, ...), `cutoff`
and `adjudicated`.

## Check and mate (stage 3)

These definitions are the engine's, built from the game results of
section 9; RULES.md does not define check.

* A move **wins at once** if it ends the game as a win for the mover under
  9.1 (a deciding piece escapes from the enemy camp) or 9.2 (it captures
  the opponent's last royal piece). Under the escape rule only an exit of a
  deciding piece from its enemy camp can win at once; under the royal rule
  only a capture of all the opponent's royal pieces, with one move (with
  two royals: an odori, lion or lion-dog move taking both).
* Player *c* is **in check** if the opponent, were it the opponent's turn,
  would have a legal move that wins at once. A player without a royal piece
  under the royal rule has already lost and is never in check.
* Player *c*, to move, is **mated** if in check and every legal move of *c*
  leaves *c* in check; a move that wins at once for *c* is never such a
  move. (This is section 10 of tenjikushogi's RULES.md with this game's
  "wins at once".) A player without a legal move loses by 9.3 whether in
  check or not.

`maka mate` asks whether the side to move, the attacker A, can force a win
by checks. The search is tenjikushogi's BNS (branch number search):

* A to move: proved if a move wins at once, or leaves the defender D
  without a legal move (9.3); otherwise only checking moves are searched;
* D to move: proved if D has no legal move or is mated; a move that wins at
  once for D refutes the attack; the other moves that leave D out of check
  are searched.

A reported mate is therefore a forced win under section 9, repetition
aside: whatever D plays, A wins within the line length. The answer is
`mate` with a line that is re-validated move by move, `nomate` (no checking
sequence wins, at any length) or `unknown` with the reason: `nodes` (the
node limit was reached), `ply` (the search finished and found no mate within
the ply limit; a longer one is not excluded) or `over` (the game is already
over at the root: no legal move, or under the royal rule a side without a
royal piece). With `--ply N` (default 41) nodes are searched to ply N − 1,
and a proved mate wins within N plies (N + 1 for even N): `--ply 3` finds a
win at once and the shogi "mate in 1" (a move after which D is mated),
`--ply 5` also the mate in 3. The line printed with `mate in K plies` has K
moves; it ends with a move that wins at once or after which D is mated (or
has no legal move). `--nodes` defaults to 1,000,000.

Repetition and the game history before the root are not modelled: a line
that returns to a position on its own route is not a mate (a proof is
acyclic).

## Random player with mate search (stage 3)

With `--mate-nodes N` (N > 0) the random player first runs the mate search
for the side to move with a budget of N nodes and ply limit `--mate-ply`
(default 41), and plays the first move of a proved mate; otherwise it draws
a move at random. A move that wins at once is always found (it is decided
at the root, which costs one node). `--mate-nodes 0` gives the uniform
random player of stage 2.

`--avoid-mate` removes moves before the random draw: `win` the moves after
which the opponent can win at once, `1` and `3` also those after which the
opponent has a mate in 1 or in 3 (ply limits 3 and 5, `--avoid-nodes`
nodes per candidate move, default 2000). If no move is left, all legal
moves are candidates. A move that itself wins at once is never removed.

| Setting | Default | Cost per move (measured, one core) |
|---|---|---|
| `--mate-nodes` | 30 | 2.3 ms (escape/camp), 0.9 ms (escape/capture), 0.7 ms (royal/camp), 0.6 ms (royal/capture) |
| `--mate-ply` | 41 | (the node budget decides) |
| `--avoid-mate` | 0 (off) | `win`: about 0.2 ms; `1`: 0.16–0.27 s; `3`: about 1 s |

(Uniform random play costs 13–25 µs per ply.)

The budget of 30 nodes finds nearly every mate a larger budget finds in
these games (on 40 games: the same moves from 30 up to 300 nodes, one
fewer with 10) at a fraction of the cost (100 nodes: 3 ms and 1.9 ms). The
mate avoidance of `1` and `3` runs a mate search for every candidate move
and makes games much longer, so it is off by default.

Output of `maka play` with the mate search adds to the summary the number
of moves chosen by the mate search and the number of moves for which the
avoidance removed a candidate.

