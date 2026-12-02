/-
The proof targets of the check of RULES.md v0.4.1 (FINDINGS.md, "Findings
on RULES.md v0.4.1"):

  * 7.3 restated, both statements: `emperor_to_empty` and
    `emperor_capture` (from `emperor_rule`), with "attacked" and
    "protected" of 9.4 as `threatens`, judged in `vacated` (the emperor's
    start square empty);
  * 7.2, consequence of rule 2: `group_le` (no move raises the number of
    pieces of a group) and `group_eq` (one spirit piece captured by a piece
    that is not exempt: both numbers unchanged).

No position is evaluated: every statement is about all positions.
-/
import Proofs.SamePiece
import Proofs.V04
import Proofs.Invariants

namespace Maka

/-! ### Geometry: the lion's squares -/

theorem lionVecs_mem : ∀ x y : Int, x.natAbs ≤ 2 → y.natAbs ≤ 2 → (x ≠ 0 ∨ y ≠ 0) →
    (x, y) ∈ lionVecs := by
  intro x y hx hy hne
  have ex : x = -2 ∨ x = -1 ∨ x = 0 ∨ x = 1 ∨ x = 2 := by omega
  have ey : y = -2 ∨ y = -1 ∨ y = 0 ∨ y = 1 ∨ y = 2 := by omega
  rcases ex with rfl | rfl | rfl | rfl | rfl <;> rcases ey with rfl | rfl | rfl | rfl | rfl <;>
    first | decide | (exfalso; omega)

/-- Every square at distance 1 or 2 is a lion square. -/
theorem lion_of_dist {s t : Nat} (_hs : s < 304) (ht : t < 304) (hne : t ≠ s) (hd : dist s t ≤ 2) :
    t ∈ lionSquares s := by
  unfold lionSquares
  rw [List.mem_filterMap]
  refine ⟨((sqX t : Int) - sqX s, (sqY t : Int) - sqY s), ?_, ?_⟩
  · simp only [dist, sqX, sqY] at hd
    apply lionVecs_mem <;> simp only [sqX, sqY] <;> omega
  · simp only [offset]
    split
    · congr 1; simp only [mkSq, sqX, sqY]; omega
    · rename_i h; exfalso; apply h; simp only [sqX, sqY]; omega

theorem dist_triangle (a b c : Nat) : dist a c ≤ dist a b + dist b c := by
  simp only [dist]; omega

theorem neighbour_lion {s a : Nat} (hs : s < 304) (h : a ∈ neighbours s) : a ∈ lionSquares s :=
  lion_of_dist hs (neighbours_lt h) (neighbours_ne h) (by rw [dist_neighbours h]; omega)

theorem neighbour2_lion {s a b : Nat} (hs : s < 304) (ha : a ∈ neighbours s) (hb : b ∈ neighbours a)
    (hne : b ≠ s) : b ∈ lionSquares s :=
  lion_of_dist hs (neighbours_lt hb) hne (by
    have := dist_triangle s a b
    rw [dist_neighbours ha, dist_neighbours hb] at this; omega)

/-! ### Lion igui: which squares it can capture

Whether a lion-igui move captures the piece on d does not depend on the
order rule of 10.3 (`pairEmitted`): it can iff d is a lion square holding a
piece the lion may capture. -/

theorem capturedSquares_igui (p : Position) (s : Nat) (cs : List Nat) :
    capturedSquares p ⟨s, cs, s⟩ = cs := by
  simp [capturedSquares]

theorem lionIgui_captures {p : Position} {q : Piece} {s d : Nat} (hs : s < 304) :
    (lionIguiMoves p q s).any (fun m => (capturedSquares p m).contains d) =
      ((lionSquares s).contains d && capturable p q d) := by
  apply Bool.eq_iff_iff.mpr
  simp only [List.any_eq_true, Bool.and_eq_true, List.contains_iff_mem]
  constructor
  · rintro ⟨m, hm, hc⟩
    simp only [lionIguiMoves, List.mem_append, List.mem_map, List.mem_filter, List.mem_flatMap,
      Bool.and_eq_true] at hm
    rcases hm with ⟨t, ⟨ht, hct⟩, rfl⟩ | ⟨a, ⟨ha, hca⟩, b, ⟨hb, ⟨hbs, hcb⟩, _⟩, rfl⟩
    · rw [capturedSquares_igui, List.mem_singleton] at hc; subst hc; exact ⟨ht, hct⟩
    · rw [capturedSquares_igui] at hc
      simp only [List.mem_cons, List.mem_nil_iff, or_false] at hc
      rcases hc with rfl | rfl
      · exact ⟨neighbour_lion hs ha, hca⟩
      · simp only [bne_iff_ne, ne_eq] at hbs
        exact ⟨neighbour2_lion hs ha hb hbs, hcb⟩
  · rintro ⟨hl, hc⟩
    refine ⟨⟨s, [d], s⟩, ?_, by simp [capturedSquares_igui]⟩
    simp only [lionIguiMoves, List.mem_append, List.mem_map, List.mem_filter]
    exact Or.inl ⟨d, ⟨hl, hc⟩, rfl⟩

/-! ### Two positions that differ only on one occupied square

`p1` and `p2` agree off `d`; both hold a piece on `d` (`e1`, `e2`), and the
attacker `q` may capture and displace the one as the other. Then every
generator of `q` gives the same moves in both, except lion igui, whose
order rule (10.3) looks at spirit groups; it captures on `d` in both alike. -/

theorem any_eraseDups (l : List Move) (f : Move → Bool) : l.eraseDups.any f = l.any f := by
  apply Bool.eq_iff_iff.mpr
  simp only [List.any_eq_true, List.mem_eraseDups]

section Agree

variable {p1 p2 : Position} {d : Nat} {q e1 e2 : Piece}
  (hoff : ∀ t, t ≠ d → p1.at t = p2.at t) (h1 : p1.at d = some e1) (h2 : p2.at d = some e2)

include hoff h1 h2

theorem isSome_agree (t : Nat) : (p1.at t).isSome = (p2.at t).isSome := by
  by_cases ht : t = d
  · subst ht; simp [h1, h2]
  · rw [hoff t ht]

theorem isEmpty_agree : p1.isEmpty = p2.isEmpty := by
  funext t
  by_cases ht : t = d
  · subst ht; simp [Position.isEmpty, h1, h2]
  · simp [Position.isEmpty, hoff t ht]

theorem capturedSquares_agree : capturedSquares p1 = capturedSquares p2 := by
  funext m
  simp only [capturedSquares, isSome_agree hoff h1 h2]


theorem canLand_agree (hD : mayDisplace q e1 = mayDisplace q e2) : canLand p1 q = canLand p2 q := by
  funext t
  by_cases ht : t = d
  · subst ht; simp [canLand, h1, h2, hD]
  · simp [canLand, hoff t ht]

theorem capturable_agree (hC : mayCapture q e1 = mayCapture q e2) : capturable p1 q = capturable p2 q := by
  funext t
  by_cases ht : t = d
  · subst ht; simp [capturable, h1, h2, hC]
  · simp [capturable, hoff t ht]

theorem slideTargets_agree (hD : mayDisplace q e1 = mayDisplace q e2) : slideTargets p1 q = slideTargets p2 q := by
  funext l
  induction l with
  | nil => rfl
  | cons t rest ih =>
    by_cases ht : t = d
    · subst ht; simp only [slideTargets, h1, h2, hD]
    · simp only [slideTargets, hoff t ht, ih]

theorem componentMoves_agree (hD : mayDisplace q e1 = mayDisplace q e2)
    (hC : mayCapture q e1 = mayCapture q e2) (s : Nat) (mv : Movement) (hmv : mv ≠ .lionIgui) :
    componentMoves p1 q s mv = componentMoves p2 q s mv := by
  have hL := canLand_agree hoff h1 h2 hD
  have hK := capturable_agree hoff h1 h2 hC
  have hS := slideTargets_agree hoff h1 h2 hD
  have hE := isEmpty_agree hoff h1 h2
  cases mv with
  | step dr => simp only [componentMoves, stepMoves, hL]
  | slide dr => simp only [componentMoves, slideMoves, hS]
  | odori n dr => simp only [componentMoves, odoriMoves, hL, hK]
  | lionMove => simp only [componentMoves, lionMoveMoves, hE]
  | lionIgui => exact absurd rfl hmv
  | dogMove => simp only [componentMoves, dogMoveMoves, hE]
  | dogIgui => simp only [componentMoves, dogIguiMoves, hK]
  | hook dg => simp only [componentMoves, hookMoves, hS, isSome_agree hoff h1 h2]
  | emperor => simp only [componentMoves, emperorCandidates, hL]

/-- The piece on s (not d) captures on d in both positions alike. -/
theorem pieceMoves_captures_agree (hD : mayDisplace q e1 = mayDisplace q e2)
    (hC : mayCapture q e1 = mayCapture q e2) {s : Nat} (hs : s < 304) (hsd : s ≠ d) (hq : p1.at s = some q) :
    (pieceMoves p1 s).any (fun m => (capturedSquares p1 m).contains d) =
      (pieceMoves p2 s).any (fun m => (capturedSquares p2 m).contains d) := by
  have hq2 : p2.at s = some q := by rw [← hoff s hsd]; exact hq
  rw [capturedSquares_agree hoff h1 h2]
  unfold pieceMoves
  rw [hq, hq2]
  simp only [any_eraseDups, List.any_flatMap]
  apply List.any_congr rfl
  intro mv
  by_cases hmv : mv = .lionIgui
  · subst hmv
    simp only [componentMoves]
    have l1 := lionIgui_captures (p := p1) (q := q) (d := d) hs
    have l2 := lionIgui_captures (p := p2) (q := q) (d := d) hs
    rw [capturedSquares_agree hoff h1 h2] at l1
    rw [l1, l2, capturable_agree hoff h1 h2 hC]
  · rw [componentMoves_agree hoff h1 h2 hD hC s mv hmv]

end Agree

/-! ### 7.3 restated with "attacked" and "protected" (9.4) -/

theorem any_congr_mem {α : Type} {l : List α} {f g : α → Bool} (h : ∀ a ∈ l, f a = g a) :
    l.any f = l.any g := by
  induction l with
  | nil => rfl
  | cons x xs ih =>
    simp only [List.any_cons, h x (by simp), ih (fun a ha => h a (by simp [ha]))]

/-- An ordinary piece (9.4) of colour c: a gold general. -/
def ordinary (c : Color) : Piece := { color := c, base := .GO }

/-- Section 9.4, "attacked" (d empty) and "protected" (d occupied), for the
side to move of p, counting only pieces other than an emperor (7.3) for
which f holds: could such a piece capture an ordinary enemy piece put on d? -/
def threatens (p : Position) (d : Nat) (f : Piece → Bool) : Bool :=
  let p' := p.set d (some (ordinary p.stm.opp))
  (ownSquares p' false).any fun s =>
    (p'.at s).any f && (pieceMoves p' s).any fun m => (capturedSquares p' m).contains d

/-- With every piece counted, `threatens` is the test of 9.4 without the
opponent's emperors. -/
theorem threatens_all (p : Position) (d : Nat) :
    threatens p d (fun _ => true) = canCaptureNE (p.set d (some (ordinary p.stm.opp))) d := by
  unfold threatens canCaptureNE nonEmperorMoves
  rw [List.any_flatMap]
  apply any_congr_mem
  intro s hs
  obtain ⟨r, hr, _, _⟩ := mem_ownSquares hs
  simp [hr]

/-- The position in which 7.3 is judged: the emperor's start square empty,
the opponent to move. -/
def vacated (p : Position) (s : Nat) : Position := { p.set s none with stm := p.stm.opp }

/-- The capture test of 9.4 (without emperors) in two positions that differ
only on d: in P1 the piece e1, in P2 an ordinary piece e2 of the same
colour. The pieces that count in P2 are those that could capture e1. -/
theorem canCaptureNE_agree {P1 P2 : Position} {d : Nat} {e1 e2 : Piece}
    (hstm : P1.stm = P2.stm) (hoff : ∀ t, t ≠ d → P1.at t = P2.at t)
    (h1 : P1.at d = some e1) (h2 : P2.at d = some e2)
    (hc1 : e1.color ≠ P1.stm) (hc : e2.color = e1.color)
    (hg1 : e1.isGB = false) (hg2 : e2.isGB = false) (hs2 : e2.spirit = false) :
    canCaptureNE P1 d = (ownSquares P2 false).any fun s =>
      (P2.at s).any (fun r => !(e1.spirit && r.spirit)) &&
        (pieceMoves P2 s).any fun m => (capturedSquares P2 m).contains d := by
  have hown : ownSquares P1 false = ownSquares P2 false := by
    unfold ownSquares
    apply List.filter_congr
    intro t _
    by_cases ht : t = d
    · subst ht
      have a1 : (e1.color == P1.stm) = false := by simpa using hc1
      have a2 : (e2.color == P2.stm) = false := by rw [hc, ← hstm]; exact a1
      simp [h1, h2, a1, a2]
    · rw [hoff t ht, hstm]
  unfold canCaptureNE nonEmperorMoves
  rw [List.any_flatMap, hown]
  apply any_congr_mem
  intro s hs
  obtain ⟨r, hr, hrc, _⟩ := mem_ownSquares hs
  have hs304 : s < 304 := by
    simp only [ownSquares, allSquares, List.mem_filter, List.mem_range] at hs; exact hs.1
  have hsd : s ≠ d := by
    rintro rfl; rw [h2] at hr; cases hr; rw [hc, ← hstm] at hrc; exact hc1 hrc
  have hr1 : P1.at s = some r := by rw [hoff s hsd]; exact hr
  rw [hr]
  simp only [Option.any_some]
  cases hsp : (e1.spirit && r.spirit)
  · -- r may capture e1 as it may capture e2
    have hC : mayCapture r e1 = mayCapture r e2 := by
      simp only [mayCapture, hc, hs2, Bool.and_false]
      cases h : r.spirit <;> cases h' : e1.spirit <;> simp_all
    have hD : mayDisplace r e1 = mayDisplace r e2 := by simp only [mayDisplace, hC, hg1, hg2]
    simp only [Bool.not_false, Bool.true_and]
    exact pieceMoves_captures_agree hoff h1 h2 hD hC hs304 hsd hr1
  · -- two spirit pieces: r cannot capture e1
    simp only [Bool.not_true, Bool.false_and]
    rw [List.any_eq_false]
    intro m hm hcap
    simp only [List.contains_iff_mem] at hcap
    obtain ⟨r', hr', ok⟩ := pieceMoves_ok hm
    rw [hr1] at hr'; cases hr'
    have hno : mayCapture r e1 = false := by
      simp only [Bool.and_eq_true] at hsp
      simp [mayCapture, hsp.1, hsp.2]
    simp only [capturedSquares, List.mem_append] at hcap
    rcases hcap with hcap | hcap
    · have := ok.caps_ok d hcap
      simp [capturable, h1, hno] at this
    · split at hcap
      · rename_i hcond
        simp only [List.mem_singleton] at hcap
        subst hcap
        simp only [bne_iff_ne, ne_eq, Bool.and_eq_true] at hcond
        have := ok.land (by rw [← ok.src]; exact hcond.1)
        simp [canLand, h1, mayDisplace, hno] at this
      · cases hcap

theorem emperor_moves {q : Piece} (he : q.emperor = true) : q.moves = [.emperor] := by
  rcases q with ⟨c, b, pr⟩
  simp only [Piece.emperor, Bool.and_eq_true, beq_iff_eq] at he
  obtain ⟨rfl, rfl⟩ := he
  rfl

theorem at_lt {p : Position} (hsize : p.board.size = 304) {s : Nat} {q : Piece} (hq : p.at s = some q) :
    s < 304 := by
  apply Classical.byContradiction; intro hn
  rw [Position.at_out p _ (by omega)] at hq; cases hq

/-- 7.3 as the model states it: an emperor's move is legal iff its
destination is one it may land on and the move passes the safety test. -/
theorem emperor_legal_iff {o : Options} {p : Position} (hsize : p.board.size = 304) {s d : Nat}
    {q : Piece} (hq : p.at s = some q) (he : q.emperor = true) (hc : q.color = p.stm) (hd : d < 304)
    (hds : d ≠ s) :
    (⟨s, [], d⟩ : Move) ∈ legalMoves o p ↔ canLand p q d = true ∧ emperorSafe o p ⟨s, [], d⟩ = true := by
  constructor
  · intro h
    obtain ⟨q', hq', _, _, ok⟩ := mem_legalMoves h
    have hq'' : p.at s = some q' := hq'
    rw [hq] at hq''; cases hq''
    exact ⟨ok.land hds, emperorSafe_of_legal hq he h⟩
  · rintro ⟨hl, hsafe⟩
    unfold legalMoves emperorMoves
    rw [List.mem_append, List.mem_filter, List.mem_flatMap]
    refine Or.inr ⟨⟨s, ?_, ?_⟩, hsafe⟩
    · simp [ownSquares, allSquares, at_lt hsize hq, hq, hc, he]
    · unfold pieceMoves
      rw [hq]
      simp only [List.mem_eraseDups, List.mem_flatMap, emperor_moves he, List.mem_singleton,
        exists_eq_left, componentMoves, emperorCandidates, List.mem_map, List.mem_filter]
      exact ⟨d, ⟨by simp [allSquares, hd], by simp [hds, hl]⟩, rfl⟩

/-- 7.3 restated (RULES.md v0.4.1): an emperor's move to d is legal iff it
may land on d and no enemy piece other than an emperor could capture an
ordinary piece put on d, judged with the emperor's start square empty;
enemy pieces that could not capture the emperor as it stands on d after the
move (converted or not) do not count. -/
theorem emperor_rule {o : Options} {p : Position} (hsize : p.board.size = 304) {s d : Nat}
    {q : Piece} (hq : p.at s = some q) (he : q.emperor = true) (hc : q.color = p.stm) (hd : d < 304)
    (hds : d ≠ s) :
    (⟨s, [], d⟩ : Move) ∈ legalMoves o p ↔ canLand p q d = true ∧
      threatens (vacated p s) d
        (fun r => !((newPiece o q ⟨s, [], d⟩ (capturedPieces p ⟨s, [], d⟩)).spirit && r.spirit)) = false := by
  rw [emperor_legal_iff hsize hq he hc hd hds]
  apply and_congr_right; intro _
  have hq1 : p.at (⟨s, [], d⟩ : Move).src = some q := hq
  let q' := newPiece o q ⟨s, [], d⟩ (capturedPieces p ⟨s, [], d⟩)
  let P2 := (vacated p s).set d (some (ordinary (vacated p s).stm.opp))
  have hsz : (vacated p s).board.size = 304 := by simp [vacated, Position.set, hsize]
  have hoff : ∀ t, t ≠ d → (applyMove o p ⟨s, [], d⟩).at t = P2.at t := by
    intro t ht
    rw [applyMove_at hq1]
    simp only [P2, vacated, Position.set, Position.at, get_setIfInBounds, Array.size_setIfInBounds]
    have : t ∉ capturedSquares p ⟨s, [], d⟩ := by
      simp only [capturedSquares, List.nil_append]; split <;> simp [ht]
    by_cases hts : t = s
    · subst hts; simp [ht, Ne.symm ht]
    · simp [ht, Ne.symm ht, hts, Ne.symm hts, this]
  have h1 : (applyMove o p ⟨s, [], d⟩).at d = some q' := by
    rw [applyMove_at hq1]; simp [hsize, hd, q']
  have h2 : P2.at d = some (ordinary p.stm) := by
    simp [P2, vacated, Position.set, Position.at, hsize, hd]
  have hg1 : q'.isGB = false := by
    rcases newPiece_cases o q ⟨s, [], d⟩ (capturedPieces p ⟨s, [], d⟩) with h | ⟨h, _⟩ | ⟨b, hb, h⟩ <;>
      simp only [q', h] <;> rcases q with ⟨qc, qb, qp⟩ <;>
      simp only [Piece.emperor, Bool.and_eq_true, beq_iff_eq] at he <;> obtain ⟨rfl, rfl⟩ := he
    · rfl
    · rfl
    · rcases hb with rfl | rfl <;> rfl
  have hcol : q'.color = q.color := newPiece_color _ _ _ _
  have key := canCaptureNE_agree (P1 := applyMove o p ⟨s, [], d⟩) (P2 := P2) (e1 := q')
    (e2 := ordinary p.stm) (by simp [applyMove_stm hq1, P2, vacated, Position.set, hc]) hoff h1 h2
    (by rw [applyMove_stm hq1, hcol]; exact (Color.opp_ne _).symm) (by simp [ordinary, hcol, hc])
    hg1 rfl rfl
  unfold emperorSafe threatens
  rw [key, Bool.not_eq_eq_eq_not, Bool.not_true]

/-- 7.3, first statement: an emperor may move to an empty square d iff no
enemy piece other than an emperor attacks d, judged with its start square
empty. -/
theorem emperor_to_empty {o : Options} {p : Position} (hsize : p.board.size = 304) {s d : Nat}
    {q : Piece} (hq : p.at s = some q) (he : q.emperor = true) (hc : q.color = p.stm) (hd : d < 304)
    (hds : d ≠ s) (hemp : p.at d = none) :
    (⟨s, [], d⟩ : Move) ∈ legalMoves o p ↔ threatens (vacated p s) d (fun _ => true) = false := by
  rw [emperor_rule hsize hq he hc hd hds]
  have hcap : capturedPieces p ⟨s, [], d⟩ = [] := by simp [capturedPieces, capturedSquares, hemp]
  have hp : q.prom = true := by
    simp only [Piece.emperor, Bool.and_eq_true] at he; exact he.2
  have hn : newPiece o q ⟨s, [], d⟩ [] = q := by
    simp [newPiece, convertTo, promotes, hp]
  have hsp : q.spirit = false := by
    simp only [Piece.emperor, Bool.and_eq_true, beq_iff_eq] at he
    simp [Piece.spirit, he.1]
  rw [hcap, hn, hsp]
  simp [canLand, hemp]

/-- 7.3, second statement: an emperor may capture the enemy piece e on d
(not an unpromoted go-between) iff no enemy piece other than an emperor
protects it, judged with the start square empty; with `win_rule = escape`
and e a spirit piece the emperor is converted, and enemy spirit pieces do
not count. -/
theorem emperor_capture {o : Options} {p : Position} (hsize : p.board.size = 304) {s d : Nat}
    {q e : Piece} (hq : p.at s = some q) (he : q.emperor = true) (hc : q.color = p.stm) (hd : d < 304)
    (hds : d ≠ s) (hed : p.at d = some e) (hec : e.color ≠ q.color) (hgb : e.isGB = false) :
    (⟨s, [], d⟩ : Move) ∈ legalMoves o p ↔
      threatens (vacated p s) d (fun r => !(o.win == .escape && e.spirit && r.spirit)) = false := by
  rw [emperor_rule hsize hq he hc hd hds]
  have hdsb : (d != s) = true := by simpa using hds
  have hcap : capturedPieces p ⟨s, [], d⟩ = [e] := by
    simp [capturedPieces, capturedSquares, hed, hds]
  rw [hcap]
  rcases q with ⟨qc, qb, qp⟩
  simp only [Piece.emperor, Bool.and_eq_true, beq_iff_eq] at he
  obtain ⟨rfl, rfl⟩ := he
  have hl : canLand p ⟨qc, .KI, true⟩ d = true := by
    have : (e.color != qc) = true := by simpa using hec
    simp [canLand, hed, mayDisplace, mayCapture, this, hgb, Piece.spirit]
  have hsp : (newPiece o ⟨qc, .KI, true⟩ ⟨s, [], d⟩ [e]).spirit = (o.win == .escape && e.spirit) := by
    have hconv : convertTo o ⟨qc, .KI, true⟩ [e] =
        if (o.win == .escape && e.spirit) = true then some e.base else none := by
      cases hw : o.win <;> cases hs : e.spirit <;> simp [convertTo, hw, hs, Piece.exemptKind]
    unfold newPiece
    rw [hconv]
    by_cases h : (o.win == .escape && e.spirit) = true
    · rw [ite_eq_left h]
      show e.spirit = _
      rw [h]; simp only [Bool.and_eq_true] at h; exact h.2
    · rw [ite_eq_right h]
      have h' : (o.win == .escape && e.spirit) = false := by simpa using h
      simp only [promotes, Bool.not_true, Bool.false_and]
      rw [h']; rfl
  rw [hsp]
  simp [hl]

/-! ### 7.2: the number of pieces of each group

`groupCount p b` (Proofs/V04.lean) counts the pieces of base b on the board,
promoted or not: with b = DS the dark-spirit group, with b = DV the deva
group (RULES.md v0.4.1, 7.2). -/

theorem groupCount_eq (p : Position) (b : Base) :
    groupCount p b = allSquares.countP fun t => (p.at t).any (·.base == b) := by
  unfold groupCount
  apply List.countP_congr
  intro t _
  cases p.at t <;> simp

theorem count_le_of {P Q : Nat → Bool} (dst t0 : Nat) (ht0 : t0 < 304) (hq0 : Q t0 = true)
    (h : ∀ t, P t = true → t = dst ∨ (t ≠ t0 ∧ Q t = true)) :
    allSquares.countP P ≤ allSquares.countP Q := by
  have h1 : allSquares.countP P ≤ allSquares.countP (fun t => t == dst || (t != t0 && Q t)) := by
    apply List.countP_mono_left
    intro t _ ht
    rcases h t ht with rfl | ⟨a, b⟩
    · simp
    · simp [a, b]
  have h2 := countP_or_le allSquares (fun t => t != t0 && Q t) dst List.nodup_range
  have h3 := countP_split allSquares Q t0 (by simp [allSquares, ht0]) hq0 List.nodup_range
  omega

/-- The squares off the destination after a move: emptied, or as before. -/
theorem applyMove_off {o : Options} {p : Position} {m : Move} {q : Piece} (hq : p.at m.src = some q)
    {t : Nat} {r : Piece} (h : (applyMove o p m).at t = some r) (hd : t ≠ m.dst) :
    t ≠ m.src ∧ t ∉ capturedSquares p m ∧ p.at t = some r := by
  rw [applyMove_at hq] at h
  simp only [hd, ite_false] at h
  by_cases h2 : t = m.src
  · simp [h2] at h
  · simp only [h2, ite_false] at h
    split at h
    · cases h
    · rename_i hC; exact ⟨h2, hC, h⟩

theorem any_base {x : Option Piece} {b : Base} (h : x.any (·.base == b) = true) :
    ∃ r, x = some r ∧ r.base = b := by
  cases x with
  | none => cases h
  | some r => simp at h; exact ⟨r, rfl, h⟩

/-- 7.2, consequence of rule 2: no move raises the number of pieces of any
base on the board, so of either group. -/
theorem group_le {o : Options} {p : Position} (hsize : p.board.size = 304) {m : Move} {q : Piece}
    (hq : p.at m.src = some q) (b : Base) : groupCount (applyMove o p m) b ≤ groupCount p b := by
  rw [groupCount_eq, groupCount_eq]
  by_cases hb : (newPiece o q m (capturedPieces p m)).base = b
  · have : ∃ t0, t0 < 304 ∧ (p.at t0).any (·.base == b) = true ∧
        ∀ t, ((applyMove o p m).at t).any (·.base == b) = true →
          t = m.dst ∨ (t ≠ t0 ∧ (p.at t).any (·.base == b) = true) := by
      cases hcv : convertTo o q (capturedPieces p m) with
      | some b' =>
        -- converted: the spirit piece captured last is on t0
        have hqb : (newPiece o q m (capturedPieces p m)).base = b' := by
          unfold newPiece; rw [hcv]
        unfold convertTo at hcv
        split at hcv
        · cases hcv
        · simp only [Option.map_eq_some_iff] at hcv
          obtain ⟨e, hfe, rfl⟩ := hcv
          have hmem := List.mem_reverse.mp (List.mem_of_find?_eq_some hfe)
          simp only [capturedPieces, List.mem_filterMap] at hmem
          obtain ⟨t0, ht0C, ht0e⟩ := hmem
          refine ⟨t0, at_lt hsize ht0e, by simp [ht0e, ← hb, hqb], ?_⟩
          intro t ht
          by_cases h1 : t = m.dst
          · exact Or.inl h1
          · obtain ⟨r, hr, _⟩ := any_base ht
            obtain ⟨_, hC, hpr⟩ := applyMove_off hq hr h1
            rw [hr] at ht
            exact Or.inr ⟨fun e => hC (e ▸ ht0C), by rw [hpr]; exact ht⟩
      | none =>
        -- not converted: the moving piece keeps its base
        have hqb : (newPiece o q m (capturedPieces p m)).base = q.base := by
          simp only [newPiece, hcv]; split <;> rfl
        refine ⟨m.src, at_lt hsize hq, by simp [hq, ← hb, hqb], ?_⟩
        intro t ht
        by_cases h1 : t = m.dst
        · exact Or.inl h1
        · obtain ⟨r, hr, _⟩ := any_base ht
          obtain ⟨hs, _, hpr⟩ := applyMove_off hq hr h1
          rw [hr] at ht
          exact Or.inr ⟨hs, by rw [hpr]; exact ht⟩
    obtain ⟨t0, h0, hq0, h⟩ := this
    exact count_le_of m.dst t0 h0 hq0 h
  · apply List.countP_mono_left
    intro t _ ht
    obtain ⟨r, hr, hrb⟩ := any_base ht
    by_cases h1 : t = m.dst
    · subst h1
      rw [applyMove_at hq] at hr
      simp only [ite_true] at hr
      split at hr
      · cases hr; exact absurd hrb hb
      · cases hr
    · obtain ⟨_, _, hpr⟩ := applyMove_off hq hr h1
      rw [hpr]; simp [hrb]

theorem countP_two {l : List Nat} {P : Nat → Bool} {a b : Nat} (ha : a ∈ l) (hb : b ∈ l)
    (hab : a ≠ b) (hPa : P a = true) (hPb : P b = true) : 2 ≤ l.countP P := by
  induction l with
  | nil => cases ha
  | cons x xs ih =>
    simp only [List.countP_cons]
    rcases List.mem_cons.mp ha with rfl | ha'
    · have hb' : b ∈ xs := by
        rcases List.mem_cons.mp hb with rfl | h
        · exact absurd rfl hab
        · exact h
      have := List.countP_pos_iff.mpr ⟨b, hb', hPb⟩
      simp only [hPa, ite_true]; omega
    · rcases List.mem_cons.mp hb with rfl | hb'
      · have := List.countP_pos_iff.mpr ⟨a, ha', hPa⟩
        simp only [hPb, ite_true]; omega
      · have := ih ha' hb'; split <;> omega

/-- 7.2, consequence of rule 2: a legal move that captures exactly one
spirit piece, made by a piece that is not exempt, leaves the number of
pieces of each group unchanged. -/
theorem group_eq {o : Options} {p : Position} (hsize : p.board.size = 304) {m : Move}
    (h : m ∈ legalMoves o p) {q : Piece} (hq : p.at m.src = some q)
    (hx : ¬ (o.win = .royal ∧ q.exemptKind = true))
    (h1 : (capturedPieces p m).countP Piece.spirit = 1) {b : Base} (hb : b = .DS ∨ b = .DV) :
    groupCount (applyMove o p m) b = groupCount p b := by
  apply Nat.le_antisymm (group_le hsize hq b)
  -- the captured spirit piece e, on t0
  obtain ⟨e, heC, hes⟩ := List.countP_pos_iff.mp
    (show 0 < (capturedPieces p m).countP Piece.spirit by omega)
  have heC' := heC
  simp only [capturedPieces, List.mem_filterMap] at heC'
  obtain ⟨t0, ht0C, ht0e⟩ := heC'
  -- no other captured square holds a spirit piece
  have huniq : ∀ t ∈ capturedSquares p m, ∀ r, p.at t = some r → r.spirit = true → t = t0 := by
    intro t ht r hr hrs
    apply Classical.byContradiction; intro hne
    have h2 := countP_two (P := fun t => (p.at t).any Piece.spirit) ht ht0C hne
      (by simp [hr, hrs]) (by simp [ht0e, hes])
    rw [capturedPieces, List.countP_filterMap] at h1
    have hcongr : (capturedSquares p m).countP (fun t => (p.at t).any Piece.spirit) =
        (capturedSquares p m).countP (fun a => ((p.at a).map Piece.spirit).getD false) := by
      apply List.countP_congr; intro x _; cases p.at x <;> simp
    omega
  -- the capturing piece is not a spirit piece (7.2 rule 1)
  have hqs : q.spirit = false := by
    cases hqs : q.spirit
    · rfl
    · have := spirit_no_spirit h hq hqs e heC; rw [hes] at this; cases this
  -- it becomes a piece of e's group
  have hconv : convertTo o q (capturedPieces p m) = some e.base := by
    unfold convertTo
    have : (o.win == .royal && q.exemptKind) = false := by
      cases hw : o.win <;> cases hk : q.exemptKind <;> simp_all
    rw [this]
    simp only [Bool.false_eq_true, ite_false]
    cases hf : (capturedPieces p m).reverse.find? Piece.spirit with
    | none =>
      rw [List.find?_eq_none] at hf
      exact absurd hes (hf e (List.mem_reverse.mpr heC))
    | some e' =>
      have he's := List.find?_some hf
      have he'm := List.mem_reverse.mp (List.mem_of_find?_eq_some hf)
      simp only [capturedPieces, List.mem_filterMap] at he'm
      obtain ⟨t', ht'C, ht'e⟩ := he'm
      have := huniq t' ht'C e' ht'e he's
      subst this
      rw [ht0e] at ht'e; cases ht'e
      rfl
  have hnew : (newPiece o q m (capturedPieces p m)).base = e.base := by
    unfold newPiece; rw [hconv]
  have hdst : m.dst < 304 := (legal_onBoard hsize h).2.1
  have hqb : (q.base == b) = false := by
    simp only [Piece.spirit, Bool.or_eq_false_iff, beq_eq_false_iff_ne, ne_eq] at hqs
    rcases hb with rfl | rfl
    · simp [hqs.1]
    · simp [hqs.2]
  -- a piece of a group, other than on t0, stays where it is
  have hkeep : ∀ t, (p.at t).any (·.base == b) = true → t ≠ t0 →
      (applyMove o p m).at t = p.at t ∧ t ≠ m.dst := by
    intro t ht hne
    obtain ⟨r, hr, hrb⟩ := any_base ht
    have hts : t ≠ m.src := by
      rintro rfl; rw [hq] at hr; cases hr; simp [hrb] at hqb
    have hrs : r.spirit = true := by rcases hb with rfl | rfl <;> simp [Piece.spirit, hrb]
    have htC : t ∉ capturedSquares p m := fun htC => hne (huniq t htC r hr hrs)
    have htd : t ≠ m.dst := by
      rintro rfl
      apply htC
      simp [capturedSquares, hr, hts]
    refine ⟨?_, htd⟩
    rw [applyMove_at hq]; simp [htd, hts, htC]
  rw [groupCount_eq, groupCount_eq]
  by_cases hbe : e.base = b
  · -- e's group: t0 is replaced by the destination
    have hA : ((applyMove o p m).at m.dst).any (·.base == b) = true := by
      rw [applyMove_at hq]; simp [hsize, hdst, hnew, hbe]
    have s1 := countP_split allSquares (fun t => (p.at t).any (·.base == b)) t0
      (by simp [allSquares, at_lt hsize ht0e]) (by simp [ht0e, hbe]) List.nodup_range
    have s2 := countP_split allSquares (fun t => ((applyMove o p m).at t).any (·.base == b)) m.dst
      (by simp [allSquares, hdst]) hA List.nodup_range
    have s3 : allSquares.countP (fun t => t != t0 && (p.at t).any (·.base == b)) ≤
        allSquares.countP (fun t => t != m.dst && ((applyMove o p m).at t).any (·.base == b)) := by
      apply List.countP_mono_left
      intro t _ ht
      simp only [Bool.and_eq_true, bne_iff_ne, ne_eq] at ht ⊢
      obtain ⟨k1, k2⟩ := hkeep t ht.2 ht.1
      exact ⟨k2, by rw [k1]; exact ht.2⟩
    omega
  · -- the other group: none of its pieces is captured or moved
    apply List.countP_mono_left
    intro t _ ht
    have hne : t ≠ t0 := by rintro rfl; simp [ht0e, hbe] at ht
    obtain ⟨k1, _⟩ := hkeep t ht hne
    rw [k1]; exact ht

end Maka
