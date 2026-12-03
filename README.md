# Maka dai shogi (摩訶大将棋) in C++

A C++17 implementation of maka dai shogi (19×16, 192 pieces, 50 kinds)
following [docs/RULES.md](docs/RULES.md) (v0.4.2), which is normative. It
is built in stages:

1. **Position, SFEN, move notation and the legal move generator** (done),
   with both rule options selectable at run time.
2. **A random player that plays complete games to a result** (done): the
   end-of-game rules of section 9 and the engine settings of 9.5.
3. **A mate solver as an aid to the random player** (done): BNS search with
   check and mate defined from the game results.
4. Next: a tournament between simple players, then an AlphaZero agent.

The layout, command line and tests follow
[tenjikushogi](https://github.com/jh85/tenjikushogi). [lean/](lean/) holds
an independent Lean 4 model of RULES.md (`maka-lean`), used as an oracle.

```
src/            engine (no dependencies beyond the C++17 standard library)
  types.*         piece table (tables 3.2, 3.3), coordinates, rule options
  position.*      board and the turn sequence of section 5 (capture,
                  conversion, promotion)
  notation.*      SFEN and move parsing and output (section 10), diagrams
  movegen.*       legal move generator, "can capture" (9.4), the result of
                  a move (9.1, 9.2), perft
  game.*          game record, end of the game (9.3), random player and the
                  engine settings of 9.5
  mate.*          mate solver: BNS search (ported from tenjikushogi), check
                  and mate predicates, the stage 3 move chooser
  main.cpp        command-line tool `maka`
tests/
  unit_tests.cpp  notation, the initial position, every value and example
                  of section 11, one or more checks for every rule
  slow_movegen.*  an independent, literal move generator used as a reference
  selfcheck.cpp   perft, random games, dense and sparse random positions
                  under all four option settings (see below)
  gamecheck.cpp   game rules; results recomputed from the game record
  mate_test.cpp   mate solver against exhaustive search, predicates against
                  the literal definitions
  positions.h     random test positions (dense, sparse)
  leancheck.py    comparison with maka-lean (make leancheck)
  mutation_check.py  break one rule at a time; the tests must notice
docs/FORMAT.md  formats, command line, batch protocol, engine settings,
                check and mate
```

## Build and test

```sh
make                 # builds ./maka (g++ or clang++ with C++17)
make test            # unit, self-consistency, game and mate tests (~2 min)
make leancheck       # comparison with maka-lean (~4 min on 30 cores)
make selfcheck-long SEED=7          # a longer self-consistency run
make mate-test SEED=7               # a longer mate solver run
make mutation-check                 # 48 rule mutants; all must be caught
```

`make leancheck` needs `lean/.lake/build/bin/maka-lean`; build it with
`lean/build.sh` (see `lean/NOTES.md`). `make test` does not need Lean.

## Rule options (RULES.md section 1)

Every command takes

```
--win-rule escape|royal       (default escape)
--promotion camp|capture      (default camp)
```

The options are process-wide.

## Commands

```sh
./maka show startpos                         # diagram, SFEN, number of legal moves
./maka moves startpos --by-piece             # legal moves counted per piece kind
./maka moves startpos 9k9j 19f19g            # legal moves after some moves
./maka moves "<sfen>" --win-rule royal
./maka perft 3 startpos --divide
./maka play --seed 42                        # one game of the random player
./maka play --seed 1 --games 1000 --quiet    # 1000 games, results and summary
./maka play --mate-nodes 0                   # uniform random play (stage 2)
./maka mate "<sfen>" --ply 5                 # mate search for the side to move
./maka batch < commands.txt                  # line protocol, see docs/FORMAT.md
```

## Random games (stage 2)

`maka play` plays random against random from `startpos` (or `--sfen`).
Each side draws from its own splitmix64 stream derived from the game seed,
so a seed reproduces a game exactly; game *i* of a run uses seed
`seed + i - 1`. For each game the tool prints the result, the number of
plies, the start SFEN, the moves and the final SFEN (`--quiet`: the result
only).

Results follow section 9, tested in this order after every move (9.3):

| Token | Rule | Result |
|---|---|---|
| `escape` | 9.1, a deciding piece left its enemy camp and cannot be captured | the mover wins |
| `royal` | 9.2, the move captured the opponent's last royal piece | the mover wins |
| `repetition` | 9.3, the fourth occurrence of a position (the start counts) | draw |
| `noroyal` | 9.2, royal rule, a side without a royal piece (set-up positions) | that side loses |
| `nomoves` | 9.3, the side to move has no legal move | it loses |

Two engine settings of 9.5 can stop a game; a stopped game has no result
under the rules and is reported as `cutoff` or `adjudicated`, not as a
draw: `--max-plies N` (default 4000; 0 = none) and `--adjudicate on|off`
(default on: under the escape rule, stop when neither side has a deciding
piece left, so that no side can win by 9.1 any more). The ply limit is
above the length of 99 % of uniform random games in every setting.

## Mate solver (stage 3)

RULES.md has no check. The engine defines it from the game results
(docs/FORMAT.md): a move *wins at once* if it wins under 9.1 or 9.2; a
player is *in check* if the opponent, on move, would have a move that wins
at once; a player on move is *mated* if in check and every legal move
leaves it in check. Under the escape rule a check is an enemy deciding piece
in its enemy camp with a safe way out; under the royal rule, one enemy move
that captures every royal piece left.

`maka mate [SFEN|startpos] [moves...] [--ply N] [--nodes N]` asks whether
the side to move can force a win by checks: the attacker tries a win at
once, a move that leaves the defender without a legal move (9.3), and
otherwise checking moves only; the defender tries every move, and a move
that wins at once for it refutes the attack. A reported mate is a forced
win under section 9, repetition aside; its line is re-validated move by
move. The answer is `mate` with the line, `nomate` (no checking sequence
wins, at any length) or `unknown` (node limit, ply limit, or the game is
already over). The search engine is tenjikushogi's BNS port (branch number
arithmetic, transposition table keyed by ply, cycle and ply-limit taint,
PV extraction with a re-solving fallback).

The random player uses it (`maka play`):

* `--mate-nodes N` (default 30; 0 = off): run the solver first with a
  budget of N nodes and play the first move of a proved mate; otherwise
  move at random. A move that wins at once is always found.
* `--avoid-mate 0|win|1|3` (default 0): leave out the moves after which the
  opponent can win at once (`win`), or also has a mate in 1 or 3 (ply limits
  3 and 5); if nothing is left, choose among all moves.

Measured cost per move at the default (one core, `make`'s `-O2`): the mate
search with 30 nodes costs 2.3 ms under escape/camp, 0.9 ms under
escape/capture, 0.7 ms under royal/camp and 0.6 ms under royal/capture
(uniform random play: 13–25 µs per ply). `--avoid-mate win` adds about
0.2 ms; `--avoid-mate 1` or `3` runs a mate search for every candidate move
and costs 0.2 to 1 s per move, so it is off by default.

**Does it do its job?** 2,000 games per setting (seeds 1–2000) with the
uniform random player (`--mate-nodes 0`) and with the default player
(`--mate-nodes 30`); default ply limit 4000 and adjudication on:

| Setting | player | result reached | escape | royal | nomoves | cutoff | adjudicated | plies/game (mean / median / max) |
|---|---|---|---|---|---|---|---|---|
| escape/camp | uniform | 1988 | 1988 | – | 0 | 0 | 12 | 297 / 240 / 2244 |
| escape/camp | mate 30 | 2000 | 2000 | – | 0 | 0 | 0 | 58 / 43 / 368 |
| escape/capture | uniform | 1912 | 1911 | – | 1 | 0 | 88 | 539 / 431 / 2758 |
| escape/capture | mate 30 | 2000 | 2000 | – | 0 | 0 | 0 | 80 / 56 / 629 |
| royal/camp | uniform | 1996 | – | 1996 | 0 | 4 | – | 1121 / 1040 / 4000 |
| royal/camp | mate 30 | 2000 | – | 2000 | 0 | 0 | – | 358 / 326 / 1739 |
| royal/capture | uniform | 1996 | – | 1996 | 0 | 4 | – | 1273 / 1184 / 4000 |
| royal/capture | mate 30 | 2000 | – | 2000 | 0 | 0 | – | 458 / 424 / 1595 |

Sente and Gote win about equally often in every row (Sente between 48.6 %
and 50.9 % of the results). No game ended by repetition. With the mate search every
game ends under the rules, and games are 3 to 7 times shorter: the uniform
player mostly misses the wins it has (a deciding piece standing in its
enemy camp with a safe exit, an exposed king), and the mate search takes
them, along with the occasional mate in 1 (under escape/camp 3,154 of
about 116,000 moves came from the search).

A larger budget hardly helps. The same 2,000 seeds per setting with
`--mate-nodes 3000` and `300000`:

| Setting | budget | Sente / Gote wins | plies/game (mean / median / max) | mate moves | s per game |
|---|---|---|---|---|---|
| escape/camp | 30 | 995 / 1005 | 58 / 43 / 368 | 3154 | 0.21 |
| escape/camp | 3,000 | 995 / 1005 | 57 / 43 / 368 | 3168 | 0.72 |
| escape/camp | 300,000 | 995 / 1005 | 57 / 43 / 368 | 3170 | 1.5 |
| escape/capture | 30 | 984 / 1016 | 80 / 56 / 629 | 3404 | 0.17 |
| escape/capture | 3,000 | 984 / 1016 | 79 / 56 / 619 | 3414 | 0.24 |
| escape/capture | 300,000 | 985 / 1015 | 79 / 56 / 619 | 3417 | 0.28 |
| royal/camp | 30 | 1012 / 988 | 358 / 326 / 1739 | 2095 | 0.56 |
| royal/camp | 3,000 | 1011 / 989 | 357 / 326 / 1739 | 2120 | 0.98 |
| royal/camp | 300,000 | 1013 / 987 | 357 / 326 / 1739 | 2126 | 1.8 |
| royal/capture | 30 | 998 / 1002 | 458 / 424 / 1595 | 2117 | 0.53 |
| royal/capture | 3,000 | 992 / 1008 | 456 / 424 / 1427 | 2151 | 1.0 |
| royal/capture | 300,000 | 993 / 1007 | 456 / 424 / 1427 | 2160 | 2.0 |

Every game reached a result at every budget. Ten thousand times the
budget finds under 2 % more mates and leaves the game lengths unchanged,
at 1.6 to 7 times the time per game (one core, measured with other jobs
on the machine, so the times are rough). In random play nearly every
available win is a win at once or a short mate, which 30 nodes find; most
searches end long before the budget, so the cost grows far less than the
budget does.

Mate avoidance works against this aim: when both sides leave out the moves
that hand the opponent a win, games get longer again. On 100 games with
`--mate-nodes 30 --avoid-mate win`: 104 plies per game under escape/camp
(54 without avoidance), 122 under escape/capture (76), 1034 under royal/camp
(355) and 1242 under royal/capture (464), with the first repetition draws.
`--avoid-mate 1` took 0.27 s per move under escape/camp (2 games, 312 plies
per game) and 0.16 s under royal/camp (2 games, 1807 plies per game);
`--avoid-mate 3` took 0.94 s per move under escape/camp (2 games, 677 plies
per game), and 2 games under royal/camp did not finish in 25 minutes.

## Tests

`tests/unit_tests` pins down the notation (every SFEN rejection required by
10.1, the move parser), the initial position (piece counts, symmetry, the
79 moves and their breakdown, the unprotected pawns, the colours of the
capricorns, bishops and flying dragons, the fastest win and its ten exits),
perft 1–4 under all four settings, the counts of 11.2, all 16 examples of
11.3 (example 12 with its perft 1–3), and one or more checks for every
rule: immobile pieces, promotion under both rules, conversion and the
royal-rule exemption, odori and go-betweens, hook moves, the emperor, "can
capture", and escapes that an emperor or a conversion prevents. Every test
position is also checked against the slow generator.

`tests/selfcheck` runs under all four option settings:

* perft from the initial position, with the slow generator compared at the
  root and at every node of depth 1;
* random games from the initial position and random dense positions packed
  with lion-types, spirit pieces, go-betweens, emperors, odori and hook
  pieces, and sparse positions. At every position the engine's moves must
  equal the slow generator's, SFEN and moves must round-trip, rotating the
  board by 180° with colours swapped must map the move list onto itself
  (a two-piece lion igui compared as a set, since its written order is
  canonical) and applying a move must commute with the rotation, "can
  capture" must equal the literal definition (every move played out) on
  every occupied square, with and without emperors, and `hasLegalMove`
  must agree with the move list. (There is no left–right mirror symmetry:
  `LC`, `RH`, `DS` and `DV` are not symmetric.)

`tests/gamecheck` checks repetition (the start position counts, the side
to move is part of the position), the order of 9.3 (a winning move that
also repeats a position for the fourth time wins), `nomoves` and `noroyal`;
and, for random games under all four settings, determinism, the documented
derivation of the two random streams, the engine settings, and the result
recomputed from the game record by an independent implementation
(positions as SFEN text, escapes by playing out every reply). With the mate
search on, every position where a win at once exists must see one played.

`tests/mate_test` compares, under all four settings, "can win at once",
"in check" and "mated" with the literal definitions (every reply played
out, escapes and royal captures decided from the rule text) on dense,
sparse, random-game and "net" positions (built so that checks are common),
and requires two-royal checks, mated positions and refutations to occur;
and the solver's verdict (fresh and reused solver) with an exhaustive
search of the same model, at ply limit 3 on positions near the end of
random games, sparse positions and nets, and at ply limit 5 on nets. Every
proved mate's line is checked against the definitions, and the proof is
replayed under the full rules against every defender reply. Hand-made
cases add a win by leaving no legal move, mates in 3, a check refuted only
by the defender's win, a side with no safe move that is not in check, and a
no-mate that rests on cycles.

`make leancheck` compares the engine with `maka-lean` on the 53,045 sample
positions of `lean/results/` (legal move sets, the position after every
legal move and its result, the status) and on replayed random games of the
engine, half with the mate search (each move, the position after it, the
status after it, the legal moves every 5 plies, and the final result).

`tests/mutation_check.py` breaks one rule at a time in a copy of the
sources (48 mutants: movement, capture, escape, conversion, promotion, the
piece table, notation, the game rules, the random streams, check, mate and
the solver) and requires one of the test programs to fail.

The slow generator decides each written move separately from the rule
text: it enumerates every `<from>…<to>` form and checks it against the
movement definitions. It shares only the piece table and
`Position::apply` (conversion, promotion) with the engine; mutants there
are caught by the unit tests and the invariants.

## Results (stage 1)

| | perft 1 | perft 2 | perft 3 | perft 4 |
|---|---|---|---|---|
| all four settings | 79 | 6,241 | 510,894 | 41,823,861 |

These are the values of RULES.md section 11.1.
