# Maka dai shogi engine: formats and interfaces

The normative definitions are in [RULES.md](RULES.md) (v0.4.2): the
position and move notation in section 10, the end of the game in section
9. This file describes the engine's interfaces: the command line, the
batch protocol, and the random player and its engine settings.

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
            [--sfen SFEN] [--quiet] [--show]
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
