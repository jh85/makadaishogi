/-
Computed checks (phase 2): symmetry, move identity, invariants on sample
positions, the test values of RULES.md section 11, short wins, perft.
Run by `maka-lean check <name>`; outputs are in `results/`.
-/
import Maka.Game
import Maka.Diagram

namespace Maka

def sortStr (l : List String) : List String := (l.toArray.qsort (· < ·)).toList

/-! ### Symmetry: 180° rotation with colours swapped -/

def Move.rot (m : Move) : Move := ⟨rotSq m.src, m.caps.map rotSq, rotSq m.dst⟩

def Result.swap : Result → Result
  | .senteWins => .goteWins
  | .goteWins => .senteWins
  | .draw => .draw

def resStr : Option Result → String
  | none => "-"
  | some .senteWins => "S"
  | some .goteWins => "G"
  | some .draw => "D"

/-- The effect of a move: written form up to the order of a lion igui of
two adjacent pieces (10.3's canonical order uses SFEN order, which rotation
reverses), the position after it and its result. -/
def effectKey (o : Options) (p : Position) (m : Move) : String :=
  let pl := playMove o p m
  let caps := if m.isIgui && m.caps.length == 2 then sortStr (m.caps.map toString) else m.caps.map toString
  s!"{m.src}:{caps}:{m.dst}:{changesKind o p m} {pl.pos.sfen3} {resStr pl.result}"

def effectKeyRot (o : Options) (p : Position) (m : Move) : String :=
  let pl := playMove o p m
  let m' := m.rot
  let caps := if m.isIgui && m.caps.length == 2 then sortStr (m'.caps.map toString) else m'.caps.map toString
  s!"{m'.src}:{caps}:{m'.dst}:{changesKind o p m} {pl.pos.rotate.sfen3} {resStr (pl.result.map Result.swap)}"

def symFailures (o : Options) (p : Position) : List String :=
  let r := p.rotate
  let a := sortStr ((legalIn o p).map (effectKeyRot o p))
  let b := sortStr ((legalIn o r).map (effectKey o r))
  let s1 := (staticResult o p).map (·.1.swap)
  let s2 := (staticResult o r).map (·.1)
  (if a == b then [] else [s!"moves differ ({a.length} vs {b.length}) at {p.sfen3}"]) ++
  (if s1 == s2 then [] else [s!"static result differs at {p.sfen3}"]) ++
  (if r.rotate == p then [] else ["rotation is not an involution"])

/-! ### Move identity (10.3) -/

/-- Pairs of legal moves that lead to the same position. -/
def samePositionPairs (o : Options) (p : Position) : List (String × String) :=
  let ms := (legalIn o p).map fun m => (moveString o p m, (applyMove o p m).sfen3, m.src)
  ms.flatMap fun (a, pa, sa) => (ms.filter fun (b, pb, _) => a < b && pa == pb).map fun (b, _, sb) =>
    (s!"{a}", s!"{b}{if sa == sb then "(same piece)" else ""}")

/-! ### Invariants of a move (target f), checked on sample positions -/

def enterInCamp (p : Position) : List Nat :=
  allSquares.filter fun s => match p.at s with
    | some q => !q.prom && q.base.campTiming == .enter && inCamp q.color s
    | none => false

def moveInvariantFailures (o : Options) (p : Position) (m : Move) : List String :=
  match p.at m.src with
  | none => ["no piece on the start square"]
  | some q =>
    let p' := applyMove o p m
    let caps := capturedPieces p m
    let q' := (p'.at m.dst).getD q
    let disp := if m.dst != m.src then p.at m.dst else none
    let spiritsBefore := p.pieces.countP fun (_, r) => r.spirit && r.prom
    let spiritsAfter := p'.pieces.countP fun (_, r) => r.spirit && r.prom
    (if o.prom == .camp && (enterInCamp p).isEmpty && !(enterInCamp p').isEmpty then ["camp invariant"] else []) ++
    (if p'.pieces.all (fun (_, r) => r.valid o) then [] else ["invalid piece after move"]) ++
    (if q.prom && !q'.prom then ["promotion undone"] else []) ++
    (if p'.count + (capturedSquares p m).length == p.count then [] else ["piece count"]) ++
    (if disp.any Piece.isGB then ["go-between displaced"] else []) ++
    (if q.lionType && disp.isSome then ["lion-type displacement"] else []) ++
    (if q.spirit && caps.any Piece.spirit then ["spirit captured a spirit"] else []) ++
    (if (caps.countP fun e => e.spirit && e.prom) > 0 && !(o.win == .royal && q.exemptKind) &&
        spiritsAfter < spiritsBefore then [s!"7.2 claim: +DS/+DV count {spiritsBefore} -> {spiritsAfter} by {moveString o p m}"] else []) 

/-! ### Protection (section 11): would side c recapture on s? -/

/-- c protects s if, with an enemy gold general on s and c to move, c can
capture it (9.4 "attacked", with an ordinary piece standing on s). -/
def protects (o : Options) (p : Position) (c : Color) (s : Nat) : Bool :=
  let p' := { p.set s (some { color := c.opp, base := .GO }) with stm := c }
  canCapture o p' s

/-! ### Random play with a fixed seed -/

def lcg (s : Nat) : Nat := (s * 6364136223846793005 + 1442695040888963407) % 18446744073709551616

/-- Picks a move: with probability 1/2 a capturing move if there is one,
otherwise uniformly. -/
def pickMove (p : Position) (ms : List Move) (seed : Nat) : Move × Nat :=
  let s1 := lcg seed
  let s2 := lcg s1
  let caps := ms.filter fun m => !(capturedSquares p m).isEmpty
  let pool := if (s1 / 4294967296) % 2 == 0 && !caps.isEmpty then caps else ms
  (pool[(s2 / 4294967296) % pool.length]!, s2)

/-- One random game: the positions met (with the game status at each). -/
def randomGame (o : Options) (start : Position) (seed plies : Nat) : List Position × Option (Result × String) := Id.run do
  let mut g : Game := { start := start }
  let mut s := seed
  let mut out : Array Position := #[start]
  for _ in [0:plies] do
    if (g.status o).isSome then break
    let ms := g.legal o
    let (m, s') := pickMove g.current ms s
    s := s'
    g := g.play o m
    out := out.push g.current
  return (out.toList, g.status o)


/-! ### The `check` subcommands of maka-lean -/

def showMoves (o : Options) (p : Position) (ms : List Move) : String :=
  " ".intercalate (sortStr (ms.map (moveString o p)))

def initialChecks : IO Unit := do
  let o : Options := {}
  let p := startPos
  IO.println s!"diagram equals SFEN: {diagramPosition == some p}"
  IO.println s!"SFEN round trip: {(parseSfen o p.sfen).toOption == some p} ({p.sfen == startSfen})"
  IO.println s!"rotation symmetric: {p.rotate.board == p.board}"
  for c in [Color.sente, Color.gote] do
    let mine := p.pieces.filter fun (_, q) => q.color == c
    let kinds := Base.all.filter fun b => mine.any fun (_, q) => q.base == b
    let bad := Base.all.filter fun b => (mine.countP fun (_, q) => q.base == b && !q.prom) != b.count
    IO.println s!"{repr c}: {mine.length} pieces, {kinds.length} kinds, counts differing from 3.2: {bad.map Base.code}"
  for c in [Color.sente, Color.gote] do
    let pc := { p with stm := c }
    let ms := legalMoves o pc
    let byPiece := Base.all.filterMap fun b =>
      let n := ms.countP fun m => (pc.at m.src).any (·.base == b)
      if n == 0 then none else some s!"{b.code} {n}"
    let caps := ms.countP fun m => !(capturedSquares pc m).isEmpty
    let proms := ms.countP fun m => changesKind o pc m
    IO.println s!"{repr c} to move: {ms.length} legal moves, {caps} capture, {proms} change kind"
    IO.println s!"  by piece: {", ".intercalate byPiece}"
    let ld := ms.filter fun m => (pc.at m.src).any (·.base == .LD)
    IO.println s!"  lion dog: {showMoves o pc ld}"
  for o' in allOptions do
    let n := (legalMoves o' p).length
    IO.println s!"legal moves under {o'.name}: {n}"
  let unprot := allSquares.filter fun s => match p.at s with
    | some q => q.base == .PA && !protects o p q.color s
    | none => false
  IO.println s!"pawns not protected by a friendly piece: {unprot.map sqName}"
  for b in [Base.CA, Base.BI, Base.FD] do
    let sq := p.pieces.filter fun (_, q) => q.base == b
    IO.println s!"{b.code}: {sq.map fun (s, q) => s!"{sqName s}({q.code}) colour {sqColour s}"}"
  let rankOf (pred : Piece → Bool) : List Nat :=
    ((p.pieces.filter fun (_, q) => pred q).map fun (s, _) => sqY s).eraseDups
  IO.println s!"pawn ranks: {(rankOf (·.base == .PA)).map rankChar}, go-between ranks: {(rankOf (·.base == .GB)).map rankChar}"
  let empty := (List.range 16).filter fun y => (List.range 19).all fun x => p.isEmpty (mkSq x y)
  IO.println s!"empty ranks: {empty.map rankChar}"

def lineChecks : IO Unit := do
  let o : Options := {}
  match gameOf o startSfen ["9k9j", "19f19g", "10l4f", "19g19h"] with
  | .error e => IO.println s!"line: {e}"
  | .ok g =>
    let p := g.current
    IO.println s!"after 9k9j 19f19g 10l4f 19g19h: {p.sfen3}, status {repr (g.status o)}"
    let fk := (legalMoves o p).filter fun m => m.src == (parseSq "4f").getD 0
    for m in fk do
      let pl := playMove o p m
      let out := !inCamp .sente m.dst
      if out then
        IO.println s!"  {moveString o p m}: result {resStr pl.result}, Gote can capture: {canCapture o pl.pos m.dst}"
    for o' in allOptions do
      match gameOf o' startSfen ["9k9j", "19f19g", "10l4f", "19g19h"] with
      | .error e => IO.println s!"  {o'.name}: {e}"
      | .ok g' =>
        let wins := (legalMoves o' g'.current).filter fun m => (playMove o' g'.current m).result.isSome
        IO.println s!"  {o'.name}: winning moves {showMoves o' g'.current wins}"

/-- Game-ending moves and game-ending positions in the first `d` plies from
the initial position: list per ply (index 0 = ply 1). Also counts
positions where the side to move has no legal move. -/
partial def endings (o : Options) (p : Position) (d : Nat) : List Nat :=
  if d == 0 then [] else
  let ms := legalIn o p
  let here := (ms.countP fun m => (playMove o p m).result.isSome) + (if ms.isEmpty then 1 else 0)
  let deeper := ms.foldl (fun (acc : List Nat) m =>
    let pl := playMove o p m
    if pl.result.isSome then acc else
    List.zipWith (· + ·) acc (endings o pl.pos (d - 1) ++ List.replicate d 0)) (List.replicate (d - 1) 0)
  here :: deeper

def shortChecks (d : Nat) : IO Unit := do
  for o in allOptions do
    let t0 ← IO.monoMsNow
    let e := endings o startPos d
    let t1 ← IO.monoMsNow
    IO.println s!"{o.name}: game-ending moves (or positions without a legal move) by ply 1..{d}: {e} ({t1 - t0} ms)"

def perftChecks (d : Nat) (only : Option Options := none) : IO Unit := do
  for o in (match only with | some o => [o] | none => allOptions) do
    for k in List.range (d + 1) do
      if k == 0 then continue
      let t0 ← IO.monoMsNow
      let n := perft o startPos k
      let t1 ← IO.monoMsNow
      IO.println s!"{o.name} perft {k} = {n} ({t1 - t0} ms)"
      (← IO.getStdout).flush

/-- A start position with emperors, princes, spirit pieces of both groups and
open centre files, for the random tests of the special rules. -/
def richSfen : String :=
  "laeasttiircosigo+ds+ki+dvgosicoirtisteala/rc1cs1om1rdflbt+debtflcl1cc1cs1rc/1or1ab1ew1bbphlikrbb1ew1ab1or1/dn1kn1vo1fdsdguldwrbdfd1vo1kn1dn/rorhsmsfvmbidhdkhmfkcadkdhbivmsfsmlcro/papapapapapapapa3papapapapapapapa/5gb7gb5/19/19/5GB7GB5/PAPAPAPAPAPAPAPA3PAPAPAPAPAPAPAPA/ROLCSMSFVMBIDHDKCAFKHMDKDHBIVMSFSMRHRO/DN1KN1VO1FDBDWRLDGUSDFD1VO1KN1DN/1OR1AB1EW1BBKRLIPHBB1EW1AB1OR1/RC1CS1CC1CLFLBT+DEBTFLRD1OM1CS1RC/LAEASTTIIRCOSIGO+DV+KI+DSGOSICOIRTISTEALA b - 1"

def randomChecks (start : Position) (seed games plies every : Nat) (posFile : String) : IO Unit := do
  let h ← IO.FS.Handle.mk posFile .write
  for o in allOptions do
    let mut nPos := 0
    let mut symFail := 0
    let mut invFail : List String := []
    let mut crossDup := 0
    let mut sameDup := 0
    let mut results : List String := []
    let mut examples : List String := []
    for gi in List.range games do
      let (ps, st) := randomGame o start (seed + 1000 * gi) plies
      results := results ++ [match st with
        | none => "cutoff"
        | some (r, why) => s!"{resStr (some r)}:{why}"]
      for (p, i) in ps.zipIdx do
        if i % every != 0 then continue
        nPos := nPos + 1
        h.putStrLn s!"{o.name} {gi} {i} {p.sfen3}"
        let fs := symFailures o p
        if !fs.isEmpty then
          symFail := symFail + 1
          if examples.length < 3 then examples := examples ++ fs
        let dups := samePositionPairs o p
        for (_, b) in dups do
          if b.endsWith "(same piece)" then sameDup := sameDup + 1 else crossDup := crossDup + 1
        for m in legalIn o p do
          for f in moveInvariantFailures o p m do
            if !invFail.contains f && invFail.length < 20 then invFail := invFail ++ [f]
    let tally := results.eraseDups.map fun r => s!"{r}×{results.count r}"
    IO.println s!"{o.name}: {nPos} sample positions; symmetry failures {symFail}; same-position pairs: same piece {sameDup}, different pieces {crossDup}"
    IO.println s!"  game ends: {tally}"
    IO.println s!"  invariant failures: {invFail}"
    for e in examples do IO.println s!"  {e}"
    (← IO.getStdout).flush

def runChecks (args : List String) : IO Unit := do
  match args with
  | ["initial"] => initialChecks
  | ["line"] => lineChecks
  | ["short", d] => shortChecks d.toNat!
  | ["perft", d] => perftChecks d.toNat!
  | ["perft", d, w, pr] =>
    let o : Options := { win := if w == "royal" then .royal else .escape, prom := if pr == "capture" then .capture else .camp }
    perftChecks d.toNat! (some o)
  | ["random", seed, games, plies, every, file] =>
    randomChecks startPos seed.toNat! games.toNat! plies.toNat! every.toNat! file
  | ["random", seed, games, plies, every, file, "rich"] =>
    match parseSfen {} richSfen with
    | .ok p => randomChecks p seed.toNat! games.toNat! plies.toNat! every.toNat! file
    | .error e => IO.println e
  | _ => IO.println "usage: check initial | line | short <d> | perft <d> [win prom] | random <seed> <games> <plies> <every> <file>"

end Maka
