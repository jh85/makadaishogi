/-
Positions and SFEN (RULES.md sections 3.4 and 10.1).

A position is the board (304 cells) and the side to move. Nothing else is
part of a position (10.1: the third field is reserved, the move number is
informational; 9.3: repetition compares board and side to move).
-/
import Maka.Pieces

namespace Maka

structure Position where
  board : Array (Option Piece)
  stm : Color
  deriving DecidableEq, Repr, Inhabited

def Position.at (p : Position) (s : Nat) : Option Piece := (p.board[s]?).join

def Position.set (p : Position) (s : Nat) (x : Option Piece) : Position :=
  { p with board := p.board.setIfInBounds s x }

def Position.isEmpty (p : Position) (s : Nat) : Bool := (p.at s).isNone

def Position.pieces (p : Position) : List (Nat × Piece) :=
  allSquares.filterMap fun s => (p.at s).map (s, ·)

def Position.count (p : Position) : Nat := allSquares.countP fun s => (p.at s).isSome

def Position.royals (p : Position) (c : Color) : Nat :=
  allSquares.countP fun s => match p.at s with
    | some q => q.color == c && q.royal
    | none => false

def emptyBoard : Array (Option Piece) := Array.replicate 304 none

def digitsVal (ds : List Char) : Nat := ds.foldl (fun a c => 10 * a + (c.toNat - 48)) 0

/-! ### Square names (section 2) -/

def rankChar (y : Nat) : Char := Char.ofNat ('a'.toNat + y)
def sqChars (s : Nat) : List Char := Nat.toDigits 10 (sqX s + 1) ++ [rankChar (sqY s)]
def sqName (s : Nat) : String := String.ofList (sqChars s)

/-- A square name: a file number 1-19 without leading zero, then a rank
letter a-p. -/
def parseSqChars (ds : List Char) (r : Char) : Option Nat :=
  if ds.isEmpty || ds.length > 2 || !ds.all Char.isDigit || ds.head? == some '0' then none else
  let f := digitsVal ds
  if 1 ≤ f && f ≤ 19 && 'a' ≤ r && r ≤ 'p' then some (mkSq (f - 1) (r.toNat - 'a'.toNat)) else none

def parseSq (str : String) : Option Nat :=
  match str.toList.reverse with
  | r :: rds => parseSqChars rds.reverse r
  | [] => none

/-! ### Character utilities

The SFEN parser and printer work on `List Char` with structural recursion
only, so that the kernel can evaluate them (`decide +kernel`; the `String`
functions of core Lean use well-founded recursion on UTF-8 bytes, which the
kernel does not unfold). -/

/-- Splits a character list at every occurrence of `sep`. -/
def splitChars (sep : Char) : List Char → List (List Char)
  | [] => [[]]
  | c :: rest =>
    match splitChars sep rest with
    | r :: rs => if c == sep then [] :: r :: rs else (c :: r) :: rs
    | [] => [[c]]

/-- Decimal digits of a number (1-19 on a board). -/
def numChars (n : Nat) : List Char := Nat.toDigits 10 n

/-! ### SFEN printer -/

def flushRun (n : Nat) : List Char := if n == 0 then [] else numChars n

/-- One rank, files `xs` (x values, file 19 first), `n` empty squares pending. -/
def rankCharsAux (p : Position) (y : Nat) : List Nat → Nat → List Char
  | [], n => flushRun n
  | x :: xs, n =>
    match p.at (mkSq x y) with
    | none => rankCharsAux p y xs (n + 1)
    | some q => flushRun n ++ q.codeChars ++ rankCharsAux p y xs 0

def files19to1 : List Nat := (List.range 19).reverse

def rankChars (p : Position) (y : Nat) : List Char := rankCharsAux p y files19to1 0

def boardChars (p : Position) : List Char := ['/'].intercalate ((List.range 16).map (rankChars p))

def boardField (p : Position) : String := String.ofList (boardChars p)

def sideField (c : Color) : String := if c == .sente then "b" else "w"

/-- The position part of a SFEN (board, side, reserved field). -/
def Position.sfen3 (p : Position) : String := boardField p ++ " " ++ sideField p.stm ++ " -"

def Position.sfen (p : Position) (moveNo : Nat := 1) : String := p.sfen3 ++ " " ++ toString moveNo

/-! ### SFEN parser (10.1) -/

/-- A finished run of digits: a number 1-19 without leading zero (10.1). -/
def emptyRun (ds : List Char) : Except String (List (Option Piece)) :=
  if ds.isEmpty then .ok [] else
  if ds.head? == some '0' then .error "empty-square count 0 or with a leading zero" else
  if digitsVal ds > 19 then .error "empty-square count > 19" else .ok (List.replicate (digitsVal ds) none)

/-- A two-letter piece token (letters a, b; `prom` if preceded by `+`). -/
def pieceTok (o : Options) (prom : Bool) (a b : Char) : Except String Piece :=
  if !(a.isAlpha && b.isAlpha) then .error "bad piece token" else
  let upper := a.isUpper && b.isUpper
  let lower := a.isLower && b.isLower
  if !(upper || lower) then .error "mixed-case code" else
  match Base.ofChars a.toUpper b.toUpper with
  | none => .error "unknown code"
  | some k =>
    if prom && !canPromote o k then .error "+ on a kind that cannot promote" else
    .ok { color := if upper then .sente else .gote, base := k, prom := prom }

/-- One rank's tokens; `ds` are the digits of the run being read. A token is
a number 1-19 (a run of digits is one token), two letters of one case, or
`+` and two letters. -/
def parseRankAux (o : Options) : List Char → List Char → Except String (List (Option Piece))
  | [], ds => emptyRun ds
  | c :: rest, ds =>
    if c.isDigit then parseRankAux o rest (ds ++ [c]) else
    match c, rest with
    | '+', a :: b :: rest' => do
      let e ← emptyRun ds
      let q ← pieceTok o true a b
      let r ← parseRankAux o rest' []
      pure (e ++ some q :: r)
    | '+', _ => .error "'+' without two letters"
    | a, b :: rest' => do
      let e ← emptyRun ds
      let q ← pieceTok o false a b
      let r ← parseRankAux o rest' []
      pure (e ++ some q :: r)
    | _, [] => .error "single letter"

def parseRank (o : Options) (cs : List Char) : Except String (List (Option Piece)) :=
  parseRankAux o cs []

/-- Builds the board from 16 parsed ranks (each listing files 19 → 1). -/
def boardOfRanks (rs : List (List (Option Piece))) : Array (Option Piece) :=
  ((List.range 304).map fun s => ((rs.getD (sqY s) []).getD (18 - sqX s) none)).toArray

def parseBoard (o : Options) (cs : List Char) : Except String (Array (Option Piece)) := do
  let ranks := splitChars '/' cs
  if ranks.length != 16 then throw "number of ranks is not 16"
  let rs ← ranks.mapM (parseRank o)
  if !(rs.all (·.length == 19)) then throw "a rank does not have 19 squares"
  pure (boardOfRanks rs)

/-- Move-number field: FINDINGS.md G7. RULES.md 10.1 says only that it is
informational; the model accepts a decimal number without sign or leading
zero (so at least 1). -/
def validMoveNumber (t : List Char) : Bool :=
  !t.isEmpty && t.all Char.isDigit && t.head? != some '0'

def parseSfenChars (o : Options) (cs : List Char) : Except String Position := do
  let fields := (splitChars ' ' cs).filter (· ≠ [])
  let boardCs ← match fields with
    | b :: _ => pure b
    | [] => throw "empty SFEN"
  if fields.length > 4 then throw "more than four fields"
  let board ← parseBoard o boardCs
  let stm ← match fields[1]? with
    | none => pure Color.sente
    | some ['b'] => pure Color.sente
    | some ['w'] => pure Color.gote
    | some _ => throw "side to move is not b or w"
  match fields[2]? with
  | none => pure ()
  | some ['-'] => pure ()
  | some _ => throw "third field is not -"
  match fields[3]? with
  | none => pure ()
  | some t => if !validMoveNumber t then throw "bad move number"
  pure { board := board, stm := stm }

def parseSfen (o : Options) (str : String) : Except String Position := parseSfenChars o str.toList

/-- The SFEN of RULES.md 3.4, as characters. -/
def startChars : List Char := chars! "laeasttiircosigodskidvgosicoirtisteala/rc1cs1om1rdflbtdebtflcl1cc1cs1rc/1or1ab1ew1bbphlikrbb1ew1ab1or1/dn1kn1vo1fdsdguldwrbdfd1vo1kn1dn/rorhsmsfvmbidhdkhmfkcadkdhbivmsfsmlcro/papapapapapapapapapapapapapapapapapapa/5gb7gb5/19/19/5GB7GB5/PAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPAPA/ROLCSMSFVMBIDHDKCAFKHMDKDHBIVMSFSMRHRO/DN1KN1VO1FDBDWRLDGUSDFD1VO1KN1DN/1OR1AB1EW1BBKRLIPHBB1EW1AB1OR1/RC1CS1CC1CLFLBTDEBTFLRD1OM1CS1RC/LAEASTTIIRCOSIGODVKIDSGOSICOIRTISTEALA b - 1"

def startSfen : String := String.ofList startChars

def startPos : Position :=
  match parseSfenChars {} startChars with
  | .ok p => p
  | .error _ => default

/-- 180° rotation with colours swapped (used by the symmetry tests). -/
def Position.rotate (p : Position) : Position :=
  { board := ((List.range 304).map fun s =>
      (p.at (rotSq s)).map fun q => { q with color := q.color.opp }).toArray,
    stm := p.stm.opp }

end Maka
