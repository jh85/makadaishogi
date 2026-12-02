/-
End of the game (RULES.md section 9).

A game is a start position and the positions after each move, with the
result once a move or a position ends it. Order of the end conditions
(section 9.3 states none; FINDINGS.md C-order):
  * at a move: the immediate win of 9.1 / 9.2 first, then repetition (9.3);
  * at a position: the no-royal rule of 9.2 first, then "no legal move".
-/
import Maka.Notation

namespace Maka

structure Game where
  start : Position
  /-- positions after each move, oldest first -/
  after : List Position := []
  result : Option (Result × String) := none
  deriving Repr

def Game.current (g : Game) : Position := g.after.getLast?.getD g.start
def Game.history (g : Game) : List Position := g.start :: g.after

/-- 9.2, last bullet: under `royal`, a position in which a side has no royal
piece is finished. -/
def staticResult (o : Options) (p : Position) : Option (Result × String) :=
  if o.win == .royal then (outcomeAfter p p.stm.opp).map (·, "noroyal") else none

/-- The result of the current position of a game, if it is over. -/
def Game.status (o : Options) (g : Game) : Option (Result × String) :=
  match g.result with
  | some r => some r
  | none =>
    match staticResult o g.current with
    | some r => some r
    | none =>
      if (legalMoves o g.current).isEmpty then some (.win g.current.stm.opp, "nomoves") else none

def reasonOf (o : Options) : String := if o.win == .royal then "royal" else "escape"

/-- Plays a move: the move's own result first, then 9.3 repetition (the
fourth occurrence of board and side to move). -/
def Game.play (o : Options) (g : Game) (m : Move) : Game :=
  let pl := playMove o g.current m
  let g' := { g with after := g.after ++ [pl.pos] }
  match pl.result with
  | some r => { g' with result := some (r, reasonOf o) }
  | none =>
    if (g'.history.count pl.pos) ≥ 4 then { g' with result := some (.draw, "repetition") } else g'

/-- Legal moves in a game: none once it is over. -/
def Game.legal (o : Options) (g : Game) : List Move :=
  if (g.status o).isSome then [] else legalMoves o g.current

/-- Legal moves in a position taken on its own (perft): none if the
no-royal rule has ended it. -/
def legalIn (o : Options) (p : Position) : List Move :=
  if (staticResult o p).isSome then [] else legalMoves o p

/-- Perft: legal move sequences of length d; a move that ends the game is
counted at the last ply and not expanded before it. Repetition is not
considered (positions, not games). -/
def perft (o : Options) (p : Position) : Nat → Nat
  | 0 => 1
  | d + 1 =>
    (legalIn o p).foldl (fun acc m =>
      if d == 0 then acc + 1 else
      let pl := playMove o p m
      if pl.result.isSome then acc else acc + perft o pl.pos d) 0

/-- A game from a SFEN and a list of written moves. -/
def gameOf (o : Options) (sfen : String) (moves : List String := []) : Except String Game := do
  let p ← parseSfen o sfen
  moves.foldlM (fun g mv =>
    if (g.status o).isSome then throw s!"game over before {mv}" else
    match parseMove o g.current mv with
    | some m => pure (g.play o m)
    | none => throw s!"illegal move {mv}") { start := p }

end Maka
