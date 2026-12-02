/-
Target (c), first half: written moves are unambiguous. A move whose squares
are on the board is recovered from its written form (with or without `+`),
so two such moves with the same written form are equal; in particular two
legal moves (`legal_onBoard`).

The second half of (c), "the generator never emits two moves that lead to
the same position", is false as RULES.md 10.3 states it: two igui by
different pieces can lead to the same position (`same_position_two_moves`,
FINDINGS.md C1). For moves of the same piece it is tested only
(results/random_*.txt: 0 cases in all sample positions).
-/
import Proofs.Generators
import Proofs.Invariants

namespace Maka

/-- Square names: digits, then a letter; and they decode back. -/
theorem sqChars_facts : ∀ s < 304, (sqChars s).dropLast ≠ [] ∧ (sqChars s).dropLast.all Char.isDigit = true ∧
    (sqChars s).getLast? = some (rankChar (sqY s)) ∧ (rankChar (sqY s)).isDigit = false ∧
    rankChar (sqY s) ≠ '+' ∧ parseSqChars (sqChars s).dropLast (rankChar (sqY s)) = some s := by
  decide +kernel

theorem sqChars_split' : ∀ s < 304, sqChars s = (sqChars s).dropLast ++ [rankChar (sqY s)] := by
  decide +kernel

theorem sqChars_split {s : Nat} (hs : s < 304) :
    sqChars s = (sqChars s).dropLast ++ [rankChar (sqY s)] := sqChars_split' s hs

theorem splitSquares_digits (ds acc rest : List Char) (r : Char) (hd : ds.all Char.isDigit = true)
    (hr : r.isDigit = false) :
    splitSquares (ds ++ r :: rest) acc =
      match parseSqChars (acc ++ ds) r, splitSquares rest [] with
      | some s, some ss => some (s :: ss)
      | _, _ => none := by
  induction ds generalizing acc with
  | nil =>
    simp only [List.nil_append, List.append_nil, splitSquares, hr]
    rfl
  | cons d ds ih =>
    simp only [List.all_cons, Bool.and_eq_true] at hd
    simp only [List.cons_append, splitSquares, hd.1, ite_true]
    rw [ih _ hd.2]
    simp

theorem splitSquares_flatMap (l : List Nat) (hl : ∀ s ∈ l, s < 304) :
    splitSquares (l.flatMap sqChars) [] = some l := by
  induction l with
  | nil => rfl
  | cons s rest ih =>
    have hs := hl s (by simp)
    obtain ⟨_, hd, _, hr, _, hp⟩ := sqChars_facts s hs
    rw [List.flatMap_cons, sqChars_split hs, List.append_assoc, List.singleton_append,
      splitSquares_digits _ _ _ _ hd hr, List.nil_append, hp, ih (fun t ht => hl t (by simp [ht]))]

def Move.onBoard (m : Move) : Prop := m.src < 304 ∧ m.dst < 304 ∧ ∀ t ∈ m.caps, t < 304

theorem squares_onBoard {m : Move} (h : m.onBoard) : ∀ s ∈ m.squares, s < 304 := by
  intro s hs
  simp only [Move.squares, List.cons_append, List.mem_cons, List.mem_append,
    List.not_mem_nil, or_false] at hs
  rcases hs with rfl | hs | rfl
  · exact h.1
  · exact h.2.2 s hs
  · exact h.2.1

theorem bodyChars_last {m : Move} (h : m.onBoard) : m.bodyChars.getLast? = some (rankChar (sqY m.dst)) := by
  obtain ⟨_, _, hl, _⟩ := sqChars_facts m.dst h.2.1
  simp only [Move.bodyChars, Move.squares, List.cons_append, List.flatMap_cons, List.flatMap_append,
    List.flatMap_nil, List.append_nil, List.getLast?_append, hl]
  rfl

theorem stripPlus_body {m : Move} (h : m.onBoard) (b : Bool) : stripPlus (m.bodyChars ++ plusChars b) = m.bodyChars := by
  obtain ⟨_, _, _, _, hp, _⟩ := sqChars_facts m.dst h.2.1
  cases b
  · have e : m.bodyChars ++ plusChars false = m.bodyChars := by simp [plusChars]
    rw [e]; unfold stripPlus; rw [bodyChars_last h]; simp [hp]
  · simp [plusChars, stripPlus]

theorem moveOfSquares_squares (m : Move) : moveOfSquares m.squares = some m := by
  rcases m with ⟨s, caps, d⟩
  simp only [Move.squares, List.cons_append]
  cases caps with
  | nil => rfl
  | cons c cs =>
    simp only [List.cons_append, moveOfSquares]
    rw [← List.cons_append, List.dropLast_concat, List.getLastD_eq_getLast?, List.getLast?_concat]
    rfl

/-- A move on the board is recovered from its written form, with or without `+`. -/
theorem parse_written {m : Move} (h : m.onBoard) (b : Bool) : parseMoveChars (m.bodyChars ++ plusChars b) = some m := by
  unfold parseMoveChars
  rw [stripPlus_body h, Move.bodyChars, splitSquares_flatMap _ (squares_onBoard h)]
  exact moveOfSquares_squares m

/-- Target (c): two moves on the board with the same written form are equal. -/
theorem written_injective {m1 m2 : Move} (h1 : m1.onBoard) (h2 : m2.onBoard) {b1 b2 : Bool}
    (e : m1.bodyChars ++ plusChars b1 = m2.bodyChars ++ plusChars b2) : m1 = m2 := by
  have := parse_written h1 b1
  rw [e, parse_written h2 b2] at this
  exact (Option.some.inj this).symm

theorem legal_onBoard' {o : Options} {p : Position} (hsize : p.board.size = 304) {m : Move}
    (h : m ∈ legalMoves o p) : m.onBoard := legal_onBoard hsize h

/-- Two legal moves of a position with the same written form are the same move. -/
theorem legal_written_injective {o : Options} {p : Position} (hsize : p.board.size = 304) {m1 m2 : Move}
    (h1 : m1 ∈ legalMoves o p) (h2 : m2 ∈ legalMoves o p) (e : moveString o p m1 = moveString o p m2) :
    m1 = m2 := by
  have e' := congrArg String.toList e
  simp only [moveString, String.toList_ofList, moveChars] at e'
  exact written_injective (legal_onBoard' hsize h1) (legal_onBoard' hsize h2) e'

/-- The parser of written moves accepts each legal move in its generated
form and with `+` added or removed. -/
theorem parse_legal {o : Options} {p : Position} (hsize : p.board.size = 304) {m : Move}
    (h : m ∈ legalMoves o p) (b : Bool) : parseMove o p (String.ofList (m.bodyChars ++ plusChars b)) = some m := by
  simp only [parseMove, parseMoveShape, String.toList_ofList, parse_written (legal_onBoard' hsize h)]
  simp [h]

/-! ### The same position from two moves (FINDINGS.md C1) -/

def iguiTwoPos : Position :=
  match parseSfenChars {} (chars! "19/19/19/19/19/19/19/9LIpaLD7/19/19/19/19/19/19/19/19 b - 1") with
  | .ok p => p
  | .error _ => default

/-- 10.3 says two moves are the same iff they lead to the same position, and
that the generator emits each move once. Here two different legal moves
(lion igui `10h9h10h` and lion-dog igui `8h9h8h`) lead to the same position. -/
theorem same_position_two_moves :
    let m1 : Move := ⟨mkSq 9 7, [mkSq 8 7], mkSq 9 7⟩
    let m2 : Move := ⟨mkSq 7 7, [mkSq 8 7], mkSq 7 7⟩
    m1 ∈ legalMoves {} iguiTwoPos ∧ m2 ∈ legalMoves {} iguiTwoPos ∧ m1 ≠ m2 ∧
    applyMove {} iguiTwoPos m1 = applyMove {} iguiTwoPos m2 := by
  decide +kernel

end Maka
