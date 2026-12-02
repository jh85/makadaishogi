/-
Target (f): invariants of positions reachable from the initial position.

`ReachablePos o p`: p is the initial position, or follows from a reachable
position by a legal move (whether or not the game had ended; this only
makes the statements stronger).
-/
import Proofs.Generators
import Maka.Checks

namespace Maka

inductive ReachablePos (o : Options) : Position → Prop where
  | start : ReachablePos o startPos
  | step {p : Position} {m : Move} : ReachablePos o p → m ∈ legalMoves o p → ReachablePos o (applyMove o p m)

theorem startPos_size : startPos.board.size = 304 := by decide +kernel

theorem ReachablePos.size {o : Options} {p : Position} (h : ReachablePos o p) : p.board.size = 304 := by
  induction h with
  | start => exact startPos_size
  | step _ _ ih => rw [applyMove_size]; exact ih

/-- A property of the pieces on the board that every move preserves holds in
every reachable position. -/
theorem ReachablePos.induct_pieces {o : Options} (P : Position → Prop) (h0 : P startPos)
    (hstep : ∀ p m, P p → m ∈ legalMoves o p → P (applyMove o p m)) {p : Position} (h : ReachablePos o p) : P p := by
  induction h with
  | start => exact h0
  | step _ hm ih => exact hstep _ _ ih hm

/-! ### Under `camp`, no unpromoted enter-type piece stands in its enemy camp (8.1) -/

def NoEnterInCamp (p : Position) : Prop :=
  ∀ t r, p.at t = some r → r.prom = false → r.base.campTiming = .enter → inCamp r.color t = false

theorem newPiece_enter {o : Options} (ho : o.prom = .camp) {q : Piece} {m : Move} {cs : List Piece}
    (h1 : (newPiece o q m cs).prom = false) (h2 : (newPiece o q m cs).base.campTiming = .enter) :
    inCamp q.color m.dst = false := by
  unfold newPiece at h1 h2
  split at h1
  · simp at h1
  · split at h1
    · simp at h1
    · rename_i _ hp
      rename_i hc
      simp only [hc] at h2
      simp only [hp, Bool.false_eq_true, ↓reduceIte] at h2
      unfold promotes at hp
      rw [ho] at hp
      simp only [h1, h2, canPromote, ho, Bool.not_false, Bool.true_and] at hp
      simpa using hp

theorem camp_step {o : Options} (ho : o.prom = .camp) (p : Position) (m : Move) (h : NoEnterInCamp p) :
    NoEnterInCamp (applyMove o p m) := by
  cases hq : p.at m.src with
  | none => rw [applyMove_none hq]; exact h
  | some q =>
    intro t r hr h1 h2
    rcases applyMove_pieces hq hr with ⟨_, _, hr'⟩ | ⟨rfl, rfl⟩
    · exact h t r hr' h1 h2
    · rw [newPiece_color]; exact newPiece_enter ho h1 h2

theorem noEnterInCamp_start : NoEnterInCamp startPos := by
  have hb : enterInCamp startPos = [] := by decide +kernel
  intro t r hr h1 h2
  have ht : t < 304 := by
    apply Classical.byContradiction; intro hn
    rw [Position.at_out _ t (by rw [startPos_size]; omega)] at hr; cases hr
  apply Classical.byContradiction; intro hn
  have : t ∈ enterInCamp startPos := by
    simp only [enterInCamp, List.mem_filter, allSquares, List.mem_range, hr]
    simp_all
  rw [hb] at this; cases this

/-- 8.1, last paragraph: under `camp`, in a game an unpromoted enter-type
piece never stands inside the enemy camp. -/
theorem camp_invariant {o : Options} (ho : o.prom = .camp) {p : Position} (h : ReachablePos o p) :
    NoEnterInCamp p :=
  h.induct_pieces NoEnterInCamp noEnterInCamp_start (fun p m hp _ => camp_step ho p m hp)

/-! ### Promotion is final and lands in table 3.3 -/

theorem canPromote_spirits (o : Options) : canPromote o .DS = true ∧ canPromote o .DV = true := by
  rcases o with ⟨w, pr⟩; cases pr <;> exact ⟨rfl, rfl⟩

/-- Steps 2 and 3 never undo a promotion, and a piece that changes becomes a
promoted piece of a kind that has a promoted form (a row of table 3.3) with
a non-empty movement. -/
theorem promotion_final (o : Options) (q : Piece) (m : Move) (cs : List Piece) :
    (q.prom = true → (newPiece o q m cs).prom = true) ∧
    (newPiece o q m cs ≠ q → (newPiece o q m cs).prom = true ∧ (newPiece o q m cs).valid o = true ∧
      (newPiece o q m cs).color = q.color) := by
  rcases newPiece_cases o q m cs with h | ⟨h, hp, hc⟩ | ⟨b, hb, h⟩ <;> rw [h]
  · exact ⟨id, fun e => absurd rfl e⟩
  · exact ⟨fun _ => rfl, fun _ => ⟨rfl, by simp [Piece.valid, hc], rfl⟩⟩
  · refine ⟨fun _ => rfl, fun _ => ⟨rfl, ?_, rfl⟩⟩
    rcases hb with rfl | rfl <;> simp [Piece.valid, canPromote_spirits]

theorem promoted_moves_nonempty :
    ∀ o ∈ allOptions, Base.all.all fun b => !canPromote o b || !(promotedMoves b).isEmpty := by
  decide +kernel

def AllValid (o : Options) (p : Position) : Prop := ∀ t r, p.at t = some r → r.valid o = true

theorem valid_step (o : Options) (p : Position) (m : Move) (h : AllValid o p) : AllValid o (applyMove o p m) := by
  cases hq : p.at m.src with
  | none => rw [applyMove_none hq]; exact h
  | some q =>
    intro t r hr
    rcases applyMove_pieces hq hr with ⟨_, _, hr'⟩ | ⟨_, rfl⟩
    · exact h t r hr'
    · by_cases e : newPiece o q m (capturedPieces p m) = q
      · rw [e]; exact h _ _ hq
      · exact ((promotion_final o q m _).2 e).2.1

theorem valid_start (o : Options) : AllValid o startPos := by
  have : ∀ o ∈ allOptions, startPos.pieces.all (fun (_, r) => r.valid o) := by decide +kernel
  intro t r hr
  have hall := this o (by rcases o with ⟨w, pr⟩; cases w <;> cases pr <;> decide)
  have ht : t < 304 := by
    apply Classical.byContradiction; intro hn
    rw [Position.at_out _ t (by rw [startPos_size]; omega)] at hr; cases hr
  have hmem : (t, r) ∈ startPos.pieces := by
    simp only [Position.pieces, List.mem_filterMap, allSquares, List.mem_range]
    exact ⟨t, ht, by simp [hr]⟩
  have := List.all_eq_true.mp hall _ hmem
  simpa using this

/-- Every piece in a reachable position is valid under the options: no
promoted form outside table 3.3 ever appears. -/
theorem valid_invariant {o : Options} {p : Position} (h : ReachablePos o p) : AllValid o p :=
  h.induct_pieces (AllValid o) (valid_start o) (fun p m hp _ => valid_step o p m hp)

/-! ### Captures (4, 6, 7.2, 7.4) -/

/-- 7.4: an unpromoted go-between is never captured by displacement. -/
theorem gb_not_displaced {o : Options} {p : Position} {m : Move} (h : m ∈ legalMoves o p)
    (hd : m.dst ≠ m.src) {e : Piece} (he : p.at m.dst = some e) : e.isGB = false := by
  obtain ⟨q, _, _, _, ok⟩ := mem_legalMoves h
  have := ok.land hd
  simp only [canLand, he, mayDisplace, Bool.and_eq_true, Bool.not_eq_true'] at this
  exact this.2

/-- 6: a lion-type piece never captures by displacement. -/
theorem lion_not_displacing {o : Options} {p : Position} {m : Move} (h : m ∈ legalMoves o p)
    {q : Piece} (hq : p.at m.src = some q) (hl : q.lionType = true) :
    m.dst = m.src ∨ p.at m.dst = none := by
  obtain ⟨_, _, _, hm, _⟩ := mem_legalMoves h
  exact lionType_no_displacement hq hl hm

/-- 7.2 rule 1: no spirit piece captures a spirit piece. -/
theorem spirit_no_spirit {o : Options} {p : Position} {m : Move} (h : m ∈ legalMoves o p)
    {q : Piece} (hq : p.at m.src = some q) (hs : q.spirit = true) :
    ∀ e ∈ capturedPieces p m, e.spirit = false := by
  obtain ⟨q', hq', _, _, ok⟩ := mem_legalMoves h
  rw [hq] at hq'; cases hq'
  intro e he
  simp only [capturedPieces, capturedSquares, List.mem_filterMap, List.mem_append] at he
  obtain ⟨t, ht, het⟩ := he
  rcases ht with ht | ht
  · have := ok.caps_ok t ht
    simp only [capturable, het, mayCapture, hs, Bool.true_and, Bool.and_eq_true, Bool.not_eq_true'] at this
    exact this.2
  · split at ht
    · rename_i hc
      simp only [List.mem_singleton] at ht; subst ht
      simp only [bne_iff_ne, ne_eq, Bool.and_eq_true] at hc
      have := ok.land hc.1
      simp only [canLand, het, mayDisplace, mayCapture, hs, Bool.true_and, Bool.and_eq_true,
        Bool.not_eq_true'] at this
      exact this.1.2
    · cases ht

/-! ### The number of pieces never goes up -/

theorem countP_or_le (l : List Nat) (P : Nat → Bool) (a : Nat) (hl : l.Nodup) :
    l.countP (fun t => t == a || P t) ≤ l.countP P + 1 := by
  induction l with
  | nil => simp
  | cons x rest ih =>
    rw [List.nodup_cons] at hl
    have ih := ih hl.2
    simp only [List.countP_cons]
    by_cases hx : x = a
    · subst hx
      have : rest.countP (fun t => t == x || P t) = rest.countP P := by
        apply List.countP_congr
        intro t ht
        have : t ≠ x := fun e => hl.1 (e ▸ ht)
        simp [this]
      rw [this]; split <;> split <;> omega
    · by_cases hp : P x <;> simp [hx, hp] <;> omega

theorem countP_split (l : List Nat) (P : Nat → Bool) (b : Nat) (hb : b ∈ l) (hpb : P b = true) (hl : l.Nodup) :
    l.countP P = l.countP (fun t => t != b && P t) + 1 := by
  induction l with
  | nil => cases hb
  | cons x rest ih =>
    rw [List.nodup_cons] at hl
    simp only [List.countP_cons]
    by_cases hx : x = b
    · subst hx
      have : rest.countP (fun t => t != x && P t) = rest.countP P := by
        apply List.countP_congr
        intro t ht
        have : t ≠ x := fun e => hl.1 (e ▸ ht)
        simp [this]
      rw [this]; simp [hpb]
    · have hb' : b ∈ rest := by
        rcases List.mem_cons.mp hb with e | e
        · exact absurd e.symm hx
        · exact e
      rw [ih hb' hl.2]
      by_cases hp : P x <;> simp [hx, hp] <;> omega

/-- The number of pieces on the board never goes up. -/
theorem count_le {o : Options} {p : Position} (hsize : p.board.size = 304) {m : Move} {q : Piece}
    (hq : p.at m.src = some q) : (applyMove o p m).count ≤ p.count := by
  have hs : m.src < 304 := by
    apply Classical.byContradiction; intro hn
    rw [Position.at_out p _ (by omega)] at hq; cases hq
  unfold Position.count
  have h1 : allSquares.countP (fun t => ((applyMove o p m).at t).isSome) ≤
      allSquares.countP (fun t => t == m.dst || (t != m.src && (p.at t).isSome)) := by
    apply List.countP_mono_left
    intro t _ ht
    simp only [Option.isSome_iff_exists] at ht
    obtain ⟨r, hr⟩ := ht
    rcases applyMove_pieces hq hr with ⟨_, h2, h3⟩ | ⟨h1, _⟩
    · simp [h2, h3]
    · simp [h1]
  have h2 := countP_or_le allSquares (fun t => t != m.src && (p.at t).isSome) m.dst List.nodup_range
  have h3 := countP_split allSquares (fun t => (p.at t).isSome) m.src
    (by simp [allSquares, hs]) (by simp [hq]) List.nodup_range
  omega

/-! ### Section 7.2, last sentence: refuted -/

def spiritCount (p : Position) : Nat :=
  allSquares.countP fun s => (p.at s).any fun r => r.spirit && r.prom

def twoSpiritsPos : Position :=
  match parseSfenChars {} (chars! "19/19/19/19/19/19/19/9+ds9/9+ds9/9LD9/19/19/19/19/19/19 b - 1") with
  | .ok p => p
  | .error _ => default

/-- A lion dog (not exempt, under `escape`) captures two Buddhist spirits by
one igui and becomes one: the number of Buddhist spirits on the board goes
from 2 to 1, although the capturing piece is not exempt. -/
theorem spirit_claim_false :
    ⟨mkSq 9 9, [mkSq 9 8, mkSq 9 7], mkSq 9 9⟩ ∈ legalMoves {} twoSpiritsPos ∧
    spiritCount twoSpiritsPos = 2 ∧
    spiritCount (applyMove {} twoSpiritsPos ⟨mkSq 9 9, [mkSq 9 8, mkSq 9 7], mkSq 9 9⟩) = 1 := by
  decide +kernel

end Maka
