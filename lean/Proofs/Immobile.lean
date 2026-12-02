/-
Target (k): immobile pieces. `reach c s mv` is the set of squares that a
movement component could ever use from s, whatever stands on the board. If
it is empty for every component of a piece, the piece has no move in any
position (`immobile_no_moves`); the kinds and squares where that happens
are listed by evaluation (`immobile_list`).
-/
import Proofs.Generators

namespace Maka

def reach (c : Color) (s : Nat) : Movement → List Nat
  | .step d => (stepK c s d 1).toList
  | .slide d => rayFrom c s d
  | .odori n d => match lineN c s d n with
    | none => []
    | some _ => [s]
  | .lionMove => lionSquares s
  | .lionIgui => lionSquares s ++ neighbours s
  | .dogMove | .dogIgui => Dir.all8.flatMap fun d => (List.range 3).filterMap fun k => stepK c s d (k + 1)
  | .hook dg => (if dg then Dir.diag else Dir.orth).flatMap (rayFrom c s)
  | .emperor => allSquares.filter (· != s)

def Piece.immobileAt (q : Piece) (s : Nat) : Bool := q.moves.all fun mv => reach q.color s mv == []

theorem slideTargets_nil (p : Position) (q : Piece) : slideTargets p q [] = [] := rfl

theorem component_nil {p : Position} {q : Piece} {s : Nat} {mv : Movement} (h : reach q.color s mv = []) :
    componentMoves p q s mv = [] := by
  cases mv with
  | step d =>
    simp only [reach, Option.toList_eq_nil_iff] at h
    simp [componentMoves, stepMoves, h]
  | slide d =>
    simp only [reach] at h
    simp [componentMoves, slideMoves, h, slideTargets_nil]
  | odori n d =>
    simp only [reach] at h
    split at h
    · rename_i hl; simp [componentMoves, odoriMoves, hl]
    · cases h
  | lionMove =>
    simp only [reach] at h
    simp [componentMoves, lionMoveMoves, h]
  | lionIgui =>
    simp only [reach, List.append_eq_nil_iff] at h
    simp [componentMoves, lionIguiMoves, h.1, h.2]
  | dogMove =>
    simp only [reach, List.flatMap_eq_nil_iff] at h
    simp only [componentMoves, dogMoveMoves, List.flatMap_eq_nil_iff, List.map_eq_nil_iff]
    intro d hd; simp [h d hd]
  | dogIgui =>
    simp only [reach, List.flatMap_eq_nil_iff] at h
    simp only [componentMoves, dogIguiMoves, List.flatMap_eq_nil_iff, List.map_eq_nil_iff]
    intro d hd; simp [h d hd, sublistsOf]
  | hook dg =>
    simp only [reach, List.flatMap_eq_nil_iff] at h
    simp only [componentMoves, hookMoves, List.flatMap_eq_nil_iff]
    intro d hd; simp [h d hd, slideTargets_nil]
  | emperor =>
    simp only [reach] at h
    simp only [componentMoves, emperorCandidates, List.map_eq_nil_iff, List.filter_eq_nil_iff]
    intro t ht
    have : t ∉ allSquares.filter (· != s) := by rw [h]; simp
    simp only [List.mem_filter, ht, true_and] at this
    simp [this]

/-- An immobile piece has no move, in any position. -/
theorem immobile_no_moves {p : Position} {s : Nat} {q : Piece} (hq : p.at s = some q)
    (h : q.immobileAt s = true) : pieceMoves p s = [] := by
  unfold pieceMoves
  simp only [hq]
  have : q.moves.flatMap (componentMoves p q s) = [] := by
    rw [List.flatMap_eq_nil_iff]
    intro mv hmv
    exact component_nil (by simpa using List.all_eq_true.mp h mv hmv)
  rw [this]; rfl

/-- So it has no legal move. -/
theorem immobile_no_legal {o : Options} {p : Position} {s : Nat} {q : Piece} (hq : p.at s = some q)
    (h : q.immobileAt s = true) : ∀ m ∈ legalMoves o p, m.src ≠ s := by
  intro m hm e
  obtain ⟨_, _, _, hmem, _⟩ := mem_legalMoves hm
  rw [e, immobile_no_moves hq h] at hmem
  cases hmem

/-- The immobile (kind, promoted, squares) of Sente, over all pieces that
exist under some option setting (the 50 kinds, unpromoted and promoted
except the promoted forms of FK DK DH LI LD) and all 304 squares. -/
def immobileList : List (List Char × List (List Char)) :=
  (([false, true].flatMap fun pr => Base.all.map fun b => (⟨.sente, b, pr⟩ : Piece)).filter
    (·.valid { prom := .capture })).filterMap fun q =>
    match allSquares.filter q.immobileAt with
    | [] => none
    | l => some (q.codeChars, l.map sqChars)

def farRank : List (List Char) := (List.range 19).map fun x => sqChars (mkSq x 0)
def lastTwo : List (List Char) := farRank ++ (List.range 19).map fun x => sqChars (mkSq x 1)

/-- Under `capture` every piece of the list exists; under `camp` the
unpromoted pieces of an enter-type kind (PA LA ST IR KN) cannot stand there in
a game (`camp_invariant`), and +HM/+CA do not exist. -/
theorem valid_kinds : ({ color := .sente, base := .HM, prom := true } : Piece).valid { prom := .camp } = false ∧
    ({ color := .sente, base := .HM, prom := true } : Piece).valid { prom := .capture } = true := by decide

/-- Exactly these are immobile (Sente; Gote by rotation): pawn, lance, stone
general, iron general, +stone general and +iron general on the far rank;
knight on the last two ranks; left chariot on 19a and right chariot on 1a.
Which of them can occur in a game depends on the promotion setting
(NOTES.md, FINDINGS.md). -/
theorem immobile_list : immobileList =
    [(chars! "PA", farRank), (chars! "ST", farRank), (chars! "IR", farRank), (chars! "LA", farRank),
     (chars! "LC", [chars! "19a"]), (chars! "RH", [chars! "1a"]), (chars! "KN", lastTwo),
     (chars! "+ST", farRank), (chars! "+IR", farRank)] := by
  decide +kernel

end Maka
