/-
The piece set as data (RULES.md section 3, with the classes of sections 6,
7.2, 8 and 9).

A piece is a colour, a base kind (one of the 50 unpromoted kinds of table
3.2) and a promoted flag. A promoted piece keeps the code of the piece it
promoted from (3.1, 3.3). A converted piece (7.2) is `+DS` or `+DV` whatever
it was before, so conversion sets the base to `DS` or `DV` and the flag.
-/
import Maka.Basic

namespace Maka

/-- The 50 unpromoted kinds, in the order of table 3.2. -/
inductive Base where
  | PA | GB | EA | ST | TI | IR | CO | SI | GO | DV | KI | DS | DE | BT | FL | CL
  | RD | CC | OM | CS | EW | BB | AB | OR
  | LA | RC | RO | BI | VM | SM | SF | LC | RH | HM | CA | DH | DK | FK
  | LI | LD | KR | PH | GU | WR | BD | SD | VO | FD | KN | DN
  deriving DecidableEq, Repr, Inhabited

namespace Base
def all : List Base :=
  [PA, GB, EA, ST, TI, IR, CO, SI, GO, DV, KI, DS, DE, BT, FL, CL, RD, CC, OM, CS, EW, BB, AB, OR,
   LA, RC, RO, BI, VM, SM, SF, LC, RH, HM, CA, DH, DK, FK,
   LI, LD, KR, PH, GU, WR, BD, SD, VO, FD, KN, DN]

/-- The two letters of the SFEN code (3.1, Specification.md 7.2). -/
def chars : Base → List Char
  | PA => ['P', 'A'] | GB => ['G', 'B'] | EA => ['E', 'A'] | ST => ['S', 'T']
  | TI => ['T', 'I'] | IR => ['I', 'R'] | CO => ['C', 'O'] | SI => ['S', 'I']
  | GO => ['G', 'O'] | DV => ['D', 'V'] | KI => ['K', 'I'] | DS => ['D', 'S']
  | DE => ['D', 'E'] | BT => ['B', 'T'] | FL => ['F', 'L'] | CL => ['C', 'L']
  | RD => ['R', 'D'] | CC => ['C', 'C'] | OM => ['O', 'M'] | CS => ['C', 'S']
  | EW => ['E', 'W'] | BB => ['B', 'B'] | AB => ['A', 'B'] | OR => ['O', 'R']
  | LA => ['L', 'A'] | RC => ['R', 'C'] | RO => ['R', 'O'] | BI => ['B', 'I']
  | VM => ['V', 'M'] | SM => ['S', 'M'] | SF => ['S', 'F'] | LC => ['L', 'C']
  | RH => ['R', 'H'] | HM => ['H', 'M'] | CA => ['C', 'A'] | DH => ['D', 'H']
  | DK => ['D', 'K'] | FK => ['F', 'K'] | LI => ['L', 'I'] | LD => ['L', 'D']
  | KR => ['K', 'R'] | PH => ['P', 'H'] | GU => ['G', 'U'] | WR => ['W', 'R']
  | BD => ['B', 'D'] | SD => ['S', 'D'] | VO => ['V', 'O'] | FD => ['F', 'D']
  | KN => ['K', 'N'] | DN => ['D', 'N']

def code (b : Base) : String := String.ofList b.chars

/-- The kind with the given two upper-case letters. -/
def ofChars (a b : Char) : Option Base := all.find? (·.chars == [a, b])

def ofCode (s : String) : Option Base :=
  match s.toList with
  | [a, b] => ofChars a b
  | _ => none


/-- Counts per side (table 3.2). -/
def count : Base → Nat
  | PA => 19 | DV | KI | DS | DE | CL | RD | CC | OM => 1
  | LC | RH | HM | CA | FK | LI | LD | KR | PH | GU | WR | BD | SD => 1
  | _ => 2

inductive Group where
  | walker | runner | odori
  deriving DecidableEq, Repr

/-- 3.2, last paragraph. -/
def group : Base → Group
  | LA | RC | RO | BI | VM | SM | SF | LC | RH | HM | CA | DH | DK | FK => .runner
  | LI | LD | KR | PH | GU | WR | BD | SD | VO | FD | KN | DN => .odori
  | _ => .walker

inductive Timing where
  | enter | exit | never
  deriving DecidableEq, Repr

/-- The `camp` timing column of table 3.2 (= the lists of 8.1). -/
def campTiming : Base → Timing
  | RO | BI | VM | SM | SF | LC | RH | GU | WR | BD | SD | VO | FD | DN => .exit
  | FK | DK | DH | LI | LD | HM | CA => .never
  | _ => .enter

/-- The five kinds that never promote under either setting (8.1, 8.2, 10.1). -/
def neverPromotes : Base → Bool
  | FK | DK | DH | LI | LD => true
  | _ => false
end Base

/-- 3.1: a kind has a promoted form. `HM` and `CA` only with `capture`. -/
def canPromote (o : Options) (b : Base) : Bool :=
  match o.prom with
  | .camp => b.campTiming != .never
  | .capture => !b.neverPromotes

structure Piece where
  color : Color
  base : Base
  prom : Bool := false
  deriving DecidableEq, Repr, Inhabited

namespace Piece
/-- Section 7.2: dark spirit, deva, Buddhist spirit, teaching king. -/
def spirit (q : Piece) : Bool := q.base == .DS || q.base == .DV
/-- 7.4: an unpromoted go-between. -/
def isGB (q : Piece) : Bool := q.base == .GB && !q.prom
/-- Section 6: lion (`LI`, `+KR`) and lion dog (`LD`, `+PH`). -/
def lionType (q : Piece) : Bool :=
  (!q.prom && (q.base == .LI || q.base == .LD)) || (q.prom && (q.base == .KR || q.base == .PH))
/-- 9.2: king, emperor, prince. -/
def royal (q : Piece) : Bool := q.base == .KI || (q.base == .DE && q.prom)
/-- 7.2 rule 2: exempt from conversion under `royal`: KI, +KI, +DE, DE. -/
def exemptKind (q : Piece) : Bool := q.base == .KI || q.base == .DE
def emperor (q : Piece) : Bool := q.base == .KI && q.prom
/-- 9.1: an unpromoted piece of a kind that never promotes under the setting. -/
def deciding (o : Options) (q : Piece) : Bool := !q.prom && !canPromote o q.base
/-- A piece that may stand on the board under the setting (3.1, 10.1). -/
def valid (o : Options) (q : Piece) : Bool := !q.prom || canPromote o q.base
end Piece

/-- Movement components (sections 4, 6, 7). -/
inductive Movement where
  | step (d : Dir)
  | slide (d : Dir)
  | odori (n : Nat) (d : Dir)
  | lionMove          -- 6.1
  | lionIgui          -- 6.3
  | dogMove           -- 6.2
  | dogIgui           -- 6.3
  | hook (diag : Bool) -- 7.1
  | emperor           -- 7.3
  deriving DecidableEq, Repr

open Dir Movement

def steps (ds : List Dir) : List Movement := ds.map Movement.step
def slides (ds : List Dir) : List Movement := ds.map Movement.slide
def odoris (n : Nat) (ds : List Dir) : List Movement := ds.map (Movement.odori n)

/-- Directions in which a walker steps (table 3.2, walkers only). -/
def walkerDirs : Base → List Dir
  | .PA => [F]
  | .GB => [F, B, L, R]
  | .EA => [F, B]
  | .ST => [FL, FR]
  | .TI => [B, FL, FR]
  | .IR => [F, FL, FR]
  | .CO => [F, B, FL, FR]
  | .SI => [F, B, L, R, BL, BR]
  | .GO => [F, B, L, R, FL, FR]
  | .DV => [F, B, L, R, FL, BL]
  | .KI => all8
  | .DS => [F, B, L, R, FR, BR]
  | .DE => [F, L, R, FL, FR, BL, BR]
  | .BT => [B, L, R, FL, FR, BL, BR]
  | .FL => [F, B, FL, FR, BL, BR]
  | .CL => [B, L, R, FL, FR]
  | .RD => [F, FL, FR, BL, BR]
  | .CC => [F, L, R, BL, BR]
  | .OM => [B, FL, FR, BL, BR]
  | .CS => [FL, FR, BL, BR]
  | .EW => [F, L, R, FL, FR]
  | .BB => [L, R, FL, FR, BL, BR]
  | .AB => [F, B, L, R]
  | .OR => [F, BL, BR]
  | _ => []

def goldDirs : List Dir := [F, B, L, R, FL, FR]

/-- Table 3.2: movement of the unpromoted kinds. -/
def unpromotedMoves (b : Base) : List Movement :=
  match b with
    | .LA => slides [F]
    | .RC => slides [F, B]
    | .RO => slides orth
    | .BI => slides diag
    | .VM => slides [F, B] ++ steps [L, R]
    | .SM => slides [L, R] ++ steps [F, B]
    | .SF => slides [L, R] ++ steps diag
    | .LC => slides [F, FR, BL] ++ steps [L]
    | .RH => slides [F, FL, BR] ++ steps [R]
    | .HM => [hook false]
    | .CA => [hook true]
    | .DH => slides diag ++ steps orth
    | .DK => slides orth ++ steps diag
    | .FK => slides all8
    | .LI => [lionMove, lionIgui]
    | .LD => [dogMove, dogIgui]
    | .KR => odoris 2 orth ++ steps diag
    | .PH => odoris 2 diag ++ steps orth
    | .GU => odoris 3 orth ++ steps diag
    | .WR => odoris 3 diag ++ steps orth
    | .BD => odoris 3 [FL, FR] ++ steps [B, L, R]
    | .SD => odoris 3 [L, R] ++ steps [B, FL, FR]
    | .VO => odoris 2 orth
    | .FD => odoris 2 diag
    | .KN => odoris 2 [FL, FR]
    | .DN => odoris 2 [F, B] ++ steps [L, R]
    | _ => steps (walkerDirs b)

/-- Table 3.3: movement of the promoted kinds. The promoted walkers other
than +PA, +KI, +DE, +DS, +DV slide where the unpromoted piece steps (the
sentence after table 3.3); the table lists the same directions row by row,
which `Proofs/Tables.lean` checks. -/
def promotedMoves (b : Base) : List Movement :=
  match b with
  | .PA | .LA | .RC | .RO | .BI | .VM | .SM | .SF | .LC | .RH
  | .GU | .WR | .BD | .SD | .VO | .FD | .KN | .DN | .HM | .CA => steps goldDirs
  | .DE => steps all8
  | .KI => [emperor]
  | .DS => slides all8 ++ [lionMove, lionIgui]
  | .DV => slides all8 ++ [dogMove, dogIgui]
  | .KR => [lionMove, lionIgui]
  | .PH => [dogMove, dogIgui]
  | .FK | .DK | .DH | .LI | .LD => []   -- no promoted form (never on the board)
  | _ => slides (walkerDirs b)

def Piece.moves (q : Piece) : List Movement :=
  if q.prom then promotedMoves q.base else unpromotedMoves q.base

/-! ### SFEN codes -/

def Piece.codeChars (q : Piece) : List Char :=
  (if q.prom then ['+'] else []) ++
    (match q.color with
     | .sente => q.base.chars
     | .gote => q.base.chars.map Char.toLower)

def Piece.code (q : Piece) : String := String.ofList q.codeChars

end Maka
