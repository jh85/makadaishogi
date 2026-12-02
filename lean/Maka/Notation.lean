/-
Move notation (RULES.md 10.2, 10.3).

A move is written as its squares joined without separators: start square,
the squares captured without displacement in order of capture, final
square; `+` is appended when the moving piece changes kind.
-/
import Maka.Turn

namespace Maka

def Move.squares (m : Move) : List Nat := m.src :: m.caps ++ [m.dst]

def Move.bodyChars (m : Move) : List Char := m.squares.flatMap sqChars

/-- The written form without `+`. -/
def Move.body (m : Move) : String := String.ofList m.bodyChars

def plusChars (b : Bool) : List Char := if b then ['+'] else []

/-- The written form, with `+` exactly when the piece changes kind (10.2). -/
def moveChars (o : Options) (p : Position) (m : Move) : List Char :=
  m.bodyChars ++ plusChars (changesKind o p m)

def moveString (o : Options) (p : Position) (m : Move) : String := String.ofList (moveChars o p m)

/-- Splits a written move into square names: each is a run of digits
followed by one letter. -/
def splitSquares : List Char → List Char → Option (List Nat)
  | [], [] => some []
  | [], _ => none
  | c :: rest, ds =>
    if c.isDigit then splitSquares rest (ds ++ [c]) else
    match parseSqChars ds c, splitSquares rest [] with
    | some s, some ss => some (s :: ss)
    | _, _ => none

/-- The move a written string denotes, before the legality check: at least
two squares; `+` at the end optional (10.2: informational). -/
def stripPlus (cs : List Char) : List Char := if cs.getLast? == some '+' then cs.dropLast else cs

def moveOfSquares : List Nat → Option Move
  | a :: rest@(_ :: _) => some ⟨a, rest.dropLast, rest.getLastD a⟩
  | _ => none

def parseMoveChars (cs : List Char) : Option Move :=
  (splitSquares (stripPlus cs) []).bind moveOfSquares

def parseMoveShape (str : String) : Option Move := parseMoveChars str.toList

/-- A written move is accepted iff it denotes a legal move (FINDINGS.md:
the model accepts a `+` that is not due, and only the canonical order of
10.3 for a lion igui of two pieces). -/
def parseMove (o : Options) (p : Position) (str : String) : Option Move :=
  match parseMoveShape str with
  | some m => if (legalMoves o p).contains m then some m else none
  | none => none

end Maka
