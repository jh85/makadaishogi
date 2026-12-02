/-
Target (i): the initial position (RULES.md 3.4, 11), by evaluation in the
kernel.
-/
import Maka
import Maka.Diagram
import Maka.Checks

namespace Maka

/-- The diagram of 3.4 and the SFEN of 3.4 give the same position. -/
theorem diagram_eq_sfen : diagramPosition = some startPos := by decide +kernel

/-- The SFEN of 3.4 is accepted under every option setting and gives the same position. -/
theorem start_parses : ∀ o ∈ allOptions, (parseSfenChars o startChars).toOption = some startPos := by decide +kernel

/-- 180° rotation with the colours swapped leaves the board unchanged. -/
theorem start_symmetric : startPos.rotate.board = startPos.board := by decide +kernel

theorem start_sente : startPos.stm = .sente := by decide +kernel

/-- Each side has 96 pieces, all unpromoted, and of each kind the number in table 3.2. -/
theorem start_counts : ∀ c ∈ [Color.sente, .gote],
    (startPos.pieces.filter (·.2.color == c)).length = 96 ∧
    startPos.pieces.all (fun (_, q) => !q.prom) ∧
    Base.all.all (fun b => (startPos.pieces.countP fun (_, q) => q.color == c && q.base == b) == b.count) := by
  decide +kernel

def ranksOf (pred : Piece → Bool) : List Nat :=
  ((startPos.pieces.filter fun (_, q) => pred q).map fun (s, _) => sqY s).eraseDups

def emptyRanks : List Nat :=
  (List.range 16).filter fun y => (List.range 19).all fun x => startPos.isEmpty (mkSq x y)

/-- 11: the pawns stand on ranks f and k, the go-betweens on g and j, and
only ranks h and i are empty. So the two rows of pawns are separated by four
ranks (g h i j), and the two pairs of go-betweens by two (h i).
(Specification.md 2 says "four empty ranks"; ranks g and j are not empty:
FINDINGS.md.) -/
theorem start_ranks :
    ranksOf (·.base == .PA) = [5, 10] ∧ ranksOf (·.base == .GB) = [6, 9] ∧ emptyRanks = [7, 8] := by
  decide +kernel

def coloursOf (b : Base) (c : Color) : List Nat :=
  ((startPos.pieces.filter fun (_, q) => q.base == b && q.color == c).map (sqColour ·.1)).eraseDups

/-- 11: the opposing capricorns, bishops and flying dragons stand on squares
of opposite colour: every Sente one on colour 0, every Gote one on colour 1
(colour = (file + rank) mod 2). -/
theorem start_colours : [Base.CA, .BI, .FD].all fun b => coloursOf b .sente == [1] && coloursOf b .gote == [0] ||
    coloursOf b .sente == [0] && coloursOf b .gote == [1] := by
  decide +kernel

/-- 11: 79 legal moves for the side to move (both sides, every option setting). -/
theorem start_moves : ∀ o ∈ allOptions, (legalMoves o startPos).length = 79 ∧
    (legalMoves o { startPos with stm := .gote }).length = 79 := by
  decide +kernel

/-- 11: none of the 79 moves captures or changes the kind of a piece. -/
theorem start_quiet : (legalMoves {} startPos).all fun m => capturedSquares startPos m == [] && !changesKind {} startPos m := by
  decide +kernel

def ldMoves : List (List Char) :=
  ((legalMoves {} startPos).filter fun m => (startPos.at m.src).any (·.base == .LD)).map Move.bodyChars

/-- 11: the lion dog has exactly three moves, 10m10j, 10m13j and 10m7j. -/
theorem start_lion_dog : ldMoves.length = 3 ∧
    [chars! "10m10j", chars! "10m13j", chars! "10m7j"].all ldMoves.contains := by
  decide +kernel

end Maka
