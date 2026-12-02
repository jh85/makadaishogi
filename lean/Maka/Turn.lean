/-
Turn resolution (RULES.md section 5 with 7.2, 7.3, 8 and 9.1, 9.2), legal
moves and "can capture" (9.4).

Order of the steps of section 5:
  1. movement and capture: `boardAfter`;
  2. conversion: `convertTo`;
  3. promotion unless step 2 changed the piece: `promotes`;
  4. game end: `resultAfter`.

Readings fixed here (FINDINGS.md):
  * M4: the emperor's test (7.3) and the escape test (9.1 condition 4) are
    made in the position after steps 1-3, i.e. with the moved piece already
    converted or promoted;
  * M3: "legal move" in 9.4 means a move allowed by sections 4-8; whether the
    game has ended is not part of it.
-/
import Maka.Moves

namespace Maka

inductive Result where
  | senteWins | goteWins | draw
  deriving DecidableEq, Repr, Inhabited

def Result.win (c : Color) : Result := if c == .sente then .senteWins else .goteWins

/-- Step 2 (7.2 rule 2): the base the moving piece converts to, decided by
the spirit piece captured last; none for an exempt piece under `royal`. -/
def convertTo (o : Options) (q : Piece) (captured : List Piece) : Option Base :=
  if o.win == .royal && q.exemptKind then none
  else (captured.reverse.find? Piece.spirit).map (·.base)

/-- Step 3 (section 8): does the moving piece promote? `captures` is whether
the move captured by displacement or by an odori jump (8.2; igui pieces
have no promoted form, so igui never reaches this test with a promotable
piece). -/
def promotes (o : Options) (q : Piece) (src dst : Nat) (captures : Bool) : Bool :=
  !q.prom && canPromote o q.base &&
  match o.prom with
  | .camp => match q.base.campTiming with
    | .enter => inCamp q.color dst
    | .exit => inCamp q.color src && !inCamp q.color dst
    | .never => false
  | .capture => captures

/-- The moving piece after steps 2 and 3. -/
def newPiece (o : Options) (q : Piece) (m : Move) (captured : List Piece) : Piece :=
  match convertTo o q captured with
  | some b => { q with base := b, prom := true }
  | none =>
    if promotes o q m.src m.dst (m.dst != m.src && !captured.isEmpty) then { q with prom := true } else q

def removeAll (b : Array (Option Piece)) : List Nat → Array (Option Piece)
  | [] => b
  | s :: rest => removeAll (b.setIfInBounds s none) rest

/-- Step 1: captured pieces removed, the piece moved (igui: stays). -/
def boardAfter (p : Position) (m : Move) (q' : Piece) : Array (Option Piece) :=
  ((removeAll p.board (capturedSquares p m)).setIfInBounds m.src none).setIfInBounds m.dst (some q')

def capturedPieces (p : Position) (m : Move) : List Piece := (capturedSquares p m).filterMap p.at

/-- The position after steps 1-3, with the turn passed. A move without a
piece on its start square leaves the position unchanged (never legal). -/
def applyMove (o : Options) (p : Position) (m : Move) : Position :=
  match p.at m.src with
  | none => p
  | some q => { board := boardAfter p m (newPiece o q m (capturedPieces p m)), stm := q.color.opp }

/-- 7.3: the emperor's move is allowed if, after it, the opponent cannot
capture the piece on its destination with a piece other than an emperor. -/
def emperorSafe (o : Options) (p : Position) (m : Move) : Bool :=
  !canCaptureNE (applyMove o p m) m.dst

def emperorMoves (o : Options) (p : Position) : List Move :=
  ((ownSquares p true).flatMap (pieceMoves p)).filter (emperorSafe o p)

/-- Legal moves of the side to move by sections 4-8 (no check rule).
Whether the game is over is decided by `Game` (section 9). -/
def legalMoves (o : Options) (p : Position) : List Move :=
  nonEmperorMoves p ++ emperorMoves o p

/-- 9.4: the side to move can capture the piece on d. Same as
`(legalMoves o p).any (captures d)` (`canCapture_eq`), but tests the
emperor's safety only for the moves that capture on d. -/
def canCapture (o : Options) (p : Position) (d : Nat) : Bool :=
  canCaptureNE p d ||
    (((ownSquares p true).flatMap (pieceMoves p)).filter fun m => (capturedSquares p m).contains d).any
      (emperorSafe o p)

/-- Royal counts after a move (9.2). -/
def outcomeAfter (p : Position) (mover : Color) : Option Result :=
  let mine := p.royals mover
  let theirs := p.royals mover.opp
  if mine == 0 && theirs == 0 then some .draw
  else if theirs == 0 then some (.win mover)
  else if mine == 0 then some (.win mover.opp)
  else none

def deciderAt (o : Options) (p : Position) (s : Nat) : Bool :=
  match p.at s with
  | some r => r.deciding o
  | none => false

/-- 9.1: conditions 1-4 (q: the moving piece; p': the position after steps 1-3). -/
def escapes (o : Options) (p' : Position) (q : Piece) (m : Move) : Bool :=
  q.deciding o && inCamp q.color m.src && !inCamp q.color m.dst && deciderAt o p' m.dst &&
    !canCapture o p' m.dst

/-- Step 4, the part decided by the move itself (9.1, 9.2). -/
def resultAfter (o : Options) (p p' : Position) (m : Move) : Option Result :=
  match p.at m.src with
  | none => none
  | some q =>
    match o.win with
    | .royal => outcomeAfter p' q.color
    | .escape => if escapes o p' q m then some (.win q.color) else none

structure Played where
  pos : Position
  result : Option Result
  deriving Repr

def playMove (o : Options) (p : Position) (m : Move) : Played :=
  let p' := applyMove o p m
  { pos := p', result := resultAfter o p p' m }

/-- Does the moving piece change kind (10.2 `+`)? -/
def changesKind (o : Options) (p : Position) (m : Move) : Bool :=
  match p.at m.src with
  | none => false
  | some q => newPiece o q m (capturedPieces p m) != q

end Maka
