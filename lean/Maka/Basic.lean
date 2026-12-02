/-
Board geometry, sides, directions and rule options (RULES.md sections 1, 2).

Squares are plain natural numbers `y * 19 + x`, with `x = file - 1` (file 1,
Sente's right, is x = 0; file 19 is x = 18) and `y` the rank index (`a` = 0,
Gote's back rank; `p` = 15, Sente's back rank). Squares are deliberately not
an `abbrev` of `Nat` (lesson 1 of the Tenjiku notes): every function takes
and returns `Nat`, so `omega` sees through them.
-/
/-- `chars! "..."` is the character list of a string literal, built at
elaboration time, so that the kernel never has to decode a `String`. -/
macro "chars! " s:str : term => do
  let cs : Array (Lean.TSyntax `term) := s.getString.toList.toArray.map fun c => ⟨Lean.Syntax.mkCharLit c⟩
  `(([$cs,*] : List Char))

namespace Maka

/-- Files (section 2). -/
def W : Nat := 19
/-- Ranks (section 2). -/
def H : Nat := 16
/-- Number of squares. -/
def NSq : Nat := 304

inductive Color where
  | sente | gote
  deriving DecidableEq, Repr, Inhabited

def Color.opp : Color → Color
  | .sente => .gote
  | .gote => .sente

@[simp] theorem Color.opp_opp (c : Color) : c.opp.opp = c := by cases c <;> rfl
@[simp] theorem Color.opp_ne (c : Color) : c.opp ≠ c := by cases c <;> decide

inductive WinRule where
  | escape | royal
  deriving DecidableEq, Repr, Inhabited

inductive PromRule where
  | camp | capture
  deriving DecidableEq, Repr, Inhabited

/-- The two switchable rules (section 1). Defaults: `escape`, `camp`. -/
structure Options where
  win : WinRule := .escape
  prom : PromRule := .camp
  deriving DecidableEq, Repr, Inhabited

def allOptions : List Options :=
  [{ win := .escape, prom := .camp }, { win := .escape, prom := .capture },
   { win := .royal, prom := .camp }, { win := .royal, prom := .capture }]

def Options.name (o : Options) : String :=
  (match o.win with | .escape => "escape" | .royal => "royal") ++ "/" ++
  (match o.prom with | .camp => "camp" | .capture => "capture")

def sqX (s : Nat) : Nat := s % 19
def sqY (s : Nat) : Nat := s / 19
def mkSq (x y : Nat) : Nat := y * 19 + x

/-- The square at offset (dx, dy) from s, if it is on the board. -/
def offset (s : Nat) (dx dy : Int) : Option Nat :=
  let x : Int := (sqX s : Int) + dx
  let y : Int := (sqY s : Int) + dy
  if 0 ≤ x ∧ x < 19 ∧ 0 ≤ y ∧ y < 16 then some (mkSq x.toNat y.toNat) else none

def allSquares : List Nat := List.range 304

/-- Chebyshev distance (section 2). -/
def dist (a b : Nat) : Nat :=
  max ((sqX a : Int) - sqX b).natAbs ((sqY a : Int) - sqY b).natAbs

/-- A direction from the mover's point of view: `u` > 0 is to the mover's
left, `v` > 0 is forward. -/
structure Dir where
  u : Int
  v : Int
  deriving DecidableEq, Repr

namespace Dir
def F : Dir := ⟨0, 1⟩
def B : Dir := ⟨0, -1⟩
def L : Dir := ⟨1, 0⟩
def R : Dir := ⟨-1, 0⟩
def FL : Dir := ⟨1, 1⟩
def FR : Dir := ⟨-1, 1⟩
def BL : Dir := ⟨1, -1⟩
def BR : Dir := ⟨-1, -1⟩
def all8 : List Dir := [F, B, L, R, FL, FR, BL, BR]
def orth : List Dir := [F, B, L, R]
def diag : List Dir := [FL, FR, BL, BR]
/-- Perpendicular (dot product zero). -/
def perp (a b : Dir) : Bool := a.u * b.u + a.v * b.v == 0
/-- Forward and backward exchanged ("vertical mirror image", Specification.md 3). -/
def vflip (d : Dir) : Dir := ⟨d.u, -d.v⟩
/-- Left and right exchanged. -/
def hflip (d : Dir) : Dir := ⟨-d.u, d.v⟩
/-- Rotation by 45°: F → FL → L → BL → B → BR → R → FR → F. -/
def rot45 (d : Dir) : Dir :=
  if d = F then FL else if d = FL then L else if d = L then BL else if d = BL then B
  else if d = B then BR else if d = BR then R else if d = R then FR else F
def name (d : Dir) : String :=
  if d = F then "F" else if d = B then "B" else if d = L then "L" else if d = R then "R"
  else if d = FL then "FL" else if d = FR then "FR" else if d = BL then "BL" else "BR"
end Dir

/-- Board offset of a relative vector for a side. Sente faces rank `a`
(decreasing y) and its left is file 19 (increasing x); Gote is rotated by
180° (section 2). -/
def absOf (c : Color) (u v : Int) : Int × Int :=
  match c with
  | .sente => (u, -v)
  | .gote => (-u, v)

/-- The square k steps from s in relative direction d, if on the board. -/
def stepK (c : Color) (s : Nat) (d : Dir) (k : Nat) : Option Nat :=
  offset s (absOf c (d.u * k) (d.v * k)).1 (absOf c (d.u * k) (d.v * k)).2

/-- The squares s+d, s+2d, ... up to the board edge (pieces ignored). -/
def rayFrom (c : Color) (s : Nat) (d : Dir) : List Nat :=
  (List.range 18).filterMap fun k => stepK c s d (k + 1)

/-- The first n squares in direction d, or none if they are not all on the board. -/
def lineN (c : Color) (s : Nat) (d : Dir) (n : Nat) : Option (List Nat) :=
  let l := (List.range n).filterMap fun k => stepK c s d (k + 1)
  if l.length = n then some l else none

/-- Section 2: the enemy camp of side c is the six ranks farthest from it. -/
def inCamp (c : Color) (s : Nat) : Bool :=
  match c with
  | .sente => sqY s < 6
  | .gote => sqY s ≥ 10

/-- 180° rotation of a square. -/
def rotSq (s : Nat) : Nat := mkSq (18 - sqX s) (15 - sqY s)

/-- SFEN board order (10.3): rank a to p, then file 19 to 1. -/
def sfenKey (s : Nat) : Nat := sqY s * 19 + (18 - sqX s)

/-- Square colour (for the capricorn / bishop / flying dragon claim of 11). -/
def sqColour (s : Nat) : Nat := (sqX s + sqY s) % 2

end Maka
