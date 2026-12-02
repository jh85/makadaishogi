/-
Move generation without the emperor's safety test (RULES.md sections 4, 6,
7.1, 7.2, 7.3, 7.4, 10.3).

A move is its start square, the squares of the pieces captured without
displacement in order of capture (10.2: odori intermediate squares, igui
squares), and its final square (= the start square for igui). A piece on
the final square of a non-igui move is captured by displacement, last.
This is exactly the written form of 10.2, so two moves are equal iff they
are written the same (theorem (c)).

Every generator is a separate top-level function, so that the proofs can
unfold them one at a time (lesson 3 of the Tenjiku notes).
-/
import Maka.Position

namespace Maka

structure Move where
  src : Nat
  caps : List Nat
  dst : Nat
  deriving DecidableEq, Repr, Inhabited

def Move.isIgui (m : Move) : Bool := m.dst == m.src

/-- Squares whose pieces the move captures, in order of capture (10.2). -/
def capturedSquares (p : Position) (m : Move) : List Nat :=
  m.caps ++ (if m.dst != m.src && (p.at m.dst).isSome then [m.dst] else [])

/-! ### Who may capture whom -/

/-- 4 exception 3, 7.2 rule 1: a spirit piece never captures a spirit piece. -/
def mayCapture (q e : Piece) : Bool := e.color != q.color && !(q.spirit && e.spirit)

/-- Capture by displacement (4, 7.4): never an enemy unpromoted go-between. -/
def mayDisplace (q e : Piece) : Bool := mayCapture q e && !e.isGB

/-- A displacement target: empty, or an enemy piece that may be displaced. -/
def canLand (p : Position) (q : Piece) (t : Nat) : Bool :=
  match p.at t with
  | none => true
  | some e => mayDisplace q e

/-- An enemy piece that may be captured by igui or by an odori jump (6.3, 4). -/
def capturable (p : Position) (q : Piece) (t : Nat) : Bool :=
  match p.at t with
  | none => false
  | some e => mayCapture q e

/-! ### Generators -/

def stepMoves (p : Position) (q : Piece) (s : Nat) (d : Dir) : List Move :=
  match stepK q.color s d 1 with
  | none => []
  | some t => if canLand p q t then [⟨s, [], t⟩] else []

/-- The final squares of a slide along `sqs` (4): empty squares, then the
first occupied square if it may be displaced. -/
def slideTargets (p : Position) (q : Piece) : List Nat → List Nat
  | [] => []
  | t :: rest =>
    match p.at t with
    | none => t :: slideTargets p q rest
    | some e => if mayDisplace q e then [t] else []

def slideMoves (p : Position) (q : Piece) (s : Nat) (d : Dir) : List Move :=
  (slideTargets p q (rayFrom q.color s d)).map fun t => ⟨s, [], t⟩

/-- All sublists of a list, order kept (the capture-or-jump choices). -/
def sublistsOf : List Nat → List (List Nat)
  | [] => [[]]
  | x :: xs => (sublistsOf xs).map (x :: ·) ++ sublistsOf xs

/-- odoriN (4): all N squares on the board; the landing square empty or
displaceable; each enemy piece on an intermediate square captured or jumped. -/
def odoriMoves (p : Position) (q : Piece) (s : Nat) (n : Nat) (d : Dir) : List Move :=
  match lineN q.color s d n with
  | none => []
  | some sqs =>
    let land := sqs.getLastD s
    if canLand p q land then
      (sublistsOf ((sqs.take (n - 1)).filter (capturable p q))).map fun cs => ⟨s, cs, land⟩
    else []

/-- The 24 relative vectors of distance 1 or 2. -/
def lionVecs : List (Int × Int) :=
  ([-2, -1, 0, 1, 2].flatMap fun dx => [-2, -1, 0, 1, 2].map fun dy => (dx, dy)).filter (· != (0, 0))

def lionSquares (s : Nat) : List Nat := lionVecs.filterMap fun v => offset s v.1 v.2

def neighbourVecs : List (Int × Int) := lionVecs.filter fun v => v.1.natAbs ≤ 1 && v.2.natAbs ≤ 1

def neighbours (s : Nat) : List Nat := neighbourVecs.filterMap fun v => offset s v.1 v.2

/-- 6.1: any empty square at distance 1 or 2. -/
def lionMoveMoves (p : Position) (s : Nat) : List Move :=
  ((lionSquares s).filter p.isEmpty).map fun t => ⟨s, [], t⟩

/-- 6.2: 1, 2 or 3 squares in a straight line to an empty square. -/
def dogMoveMoves (p : Position) (q : Piece) (s : Nat) : List Move :=
  Dir.all8.flatMap fun d =>
    ((List.range 3).filterMap fun k => stepK q.color s d (k + 1)).filter p.isEmpty
      |>.map fun t => ⟨s, [], t⟩

/-- Spirit group of a captured piece: DS/+DS → `DS`, DV/+DV → `DV`. -/
def spiritBase (e : Piece) : Option Base := if e.spirit then some e.base else none

/-- 10.3: for two pieces both adjacent to the lion and to each other, only
the order with the SFEN-first square first is emitted, unless the two orders
convert the lion differently (one in each spirit group). -/
def pairEmitted (p : Position) (a b : Nat) : Bool :=
  match (p.at a).bind spiritBase, (p.at b).bind spiritBase with
  | some x, some y => x != y || sfenKey a < sfenKey b
  | _, _ => sfenKey a < sfenKey b

/-- 6.3 lion igui: one enemy piece at distance 1 or 2, or A at distance 1
and B adjacent to A. -/
def lionIguiMoves (p : Position) (q : Piece) (s : Nat) : List Move :=
  let singles := ((lionSquares s).filter (capturable p q)).map fun t => (⟨s, [t], s⟩ : Move)
  let pairs := ((neighbours s).filter (capturable p q)).flatMap fun a =>
    ((neighbours a).filter fun b => b != s && capturable p q b &&
        (dist s b != 1 || pairEmitted p a b)).map fun b => (⟨s, [a, b], s⟩ : Move)
  singles ++ pairs

/-- 6.3 lion-dog igui: a direction, then any non-empty set of the enemy
pieces on the first three squares, in order of distance. -/
def dogIguiMoves (p : Position) (q : Piece) (s : Nat) : List Move :=
  Dir.all8.flatMap fun d =>
    let es := ((List.range 3).filterMap fun k => stepK q.color s d (k + 1)).filter (capturable p q)
    ((sublistsOf es).filter (· ≠ [])).map fun cs => ⟨s, cs, s⟩

/-- 7.1: the first leg, then optionally a perpendicular second leg from an
empty corner square. -/
def hookMoves (p : Position) (q : Piece) (s : Nat) (dg : Bool) : List Move :=
  let ds := if dg then Dir.diag else Dir.orth
  ds.flatMap fun d =>
    let leg1 := slideTargets p q (rayFrom q.color s d)
    leg1.flatMap fun c =>
      if (p.at c).isSome then [⟨s, [], c⟩] else
      ⟨s, [], c⟩ :: ((ds.filter (Dir.perp d)).flatMap fun d2 =>
        (slideTargets p q (rayFrom q.color c d2)).map fun t => ⟨s, [], t⟩)

/-- 7.3 before the safety test: any other square, empty or displaceable. -/
def emperorCandidates (p : Position) (q : Piece) (s : Nat) : List Move :=
  (allSquares.filter fun t => t != s && canLand p q t).map fun t => ⟨s, [], t⟩

def componentMoves (p : Position) (q : Piece) (s : Nat) : Movement → List Move
  | .step d => stepMoves p q s d
  | .slide d => slideMoves p q s d
  | .odori n d => odoriMoves p q s n d
  | .lionMove => lionMoveMoves p s
  | .lionIgui => lionIguiMoves p q s
  | .dogMove => dogMoveMoves p q s
  | .dogIgui => dogIguiMoves p q s
  | .hook dg => hookMoves p q s dg
  | .emperor => emperorCandidates p q s

/-- All moves of the piece on s, each once (10.3: the same move reached by
two components or two hook routes is one move). -/
def pieceMoves (p : Position) (s : Nat) : List Move :=
  match p.at s with
  | none => []
  | some q => (q.moves.flatMap (componentMoves p q s)).eraseDups

/-- Squares of the side to move's pieces, split into non-emperors and emperors. -/
def ownSquares (p : Position) (emp : Bool) : List Nat :=
  allSquares.filter fun s => match p.at s with
    | some q => q.color == p.stm && q.emperor == emp
    | none => false

/-- All moves of the side to move's pieces other than emperors. -/
def nonEmperorMoves (p : Position) : List Move := (ownSquares p false).flatMap (pieceMoves p)

/-- Section 9.4 with the 7.3 exception: the side to move can capture the
piece on d with a piece other than an emperor. -/
def canCaptureNE (p : Position) (d : Nat) : Bool :=
  (nonEmperorMoves p).any fun m => (capturedSquares p m).contains d

end Maka
