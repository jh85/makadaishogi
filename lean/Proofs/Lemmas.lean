/-
Lemmas shared by the proofs: the board after a move, and what every
generated move satisfies (start square, squares on the board, captures
only of pieces that may be captured, displacement only where allowed).
-/
import Maka

namespace Maka

/-! ### Boards -/

theorem get_setIfInBounds (b : Array (Option Piece)) (i t : Nat) (x : Option Piece) :
    ((b.setIfInBounds i x)[t]?).join = if i = t then (if i < b.size then x else none) else (b[t]?).join := by
  rw [Array.getElem?_setIfInBounds]
  by_cases h : i = t
  · subst h; by_cases h2 : i < b.size <;> simp [h2]
  · simp [h]

theorem removeAll_size (b : Array (Option Piece)) (l : List Nat) : (removeAll b l).size = b.size := by
  induction l generalizing b with
  | nil => rfl
  | cons s rest ih => simp [removeAll, ih]

theorem removeAll_get (b : Array (Option Piece)) (l : List Nat) (t : Nat) :
    ((removeAll b l)[t]?).join = if t ∈ l then none else (b[t]?).join := by
  induction l generalizing b with
  | nil => simp [removeAll]
  | cons s rest ih =>
    simp only [removeAll, ih, get_setIfInBounds, List.mem_cons]
    by_cases h1 : t ∈ rest
    · simp [h1]
    · by_cases h2 : s = t
      · subst h2; simp
      · have h3 : t ≠ s := fun e => h2 e.symm
        simp [h1, h2, h3]

theorem Position.at_out (p : Position) (t : Nat) (h : p.board.size ≤ t) : p.at t = none := by
  simp [Position.at, Array.getElem?_eq_none h]

theorem applyMove_none {o : Options} {p : Position} {m : Move} (h : p.at m.src = none) :
    applyMove o p m = p := by
  simp [applyMove, h]

theorem applyMove_size (o : Options) (p : Position) (m : Move) :
    (applyMove o p m).board.size = p.board.size := by
  unfold applyMove
  split
  · rfl
  · simp [boardAfter, removeAll_size]

theorem applyMove_stm {o : Options} {p : Position} {m : Move} {q : Piece} (hq : p.at m.src = some q) :
    (applyMove o p m).stm = q.color.opp := by
  simp [applyMove, hq]

/-- The board after a move, square by square. -/
theorem applyMove_at {o : Options} {p : Position} {m : Move} {q : Piece} (hq : p.at m.src = some q)
    (t : Nat) :
    (applyMove o p m).at t =
      if t = m.dst then (if m.dst < p.board.size then some (newPiece o q m (capturedPieces p m)) else none)
      else if t = m.src then none
      else if t ∈ capturedSquares p m then none else p.at t := by
  have e : applyMove o p m =
      { board := boardAfter p m (newPiece o q m (capturedPieces p m)), stm := q.color.opp } := by
    simp only [applyMove, hq]
  rw [e]
  simp only [Position.at, boardAfter, get_setIfInBounds, removeAll_get, Array.size_setIfInBounds,
    removeAll_size]
  by_cases h1 : t = m.dst
  · subst h1; simp
  · by_cases h2 : t = m.src
    · subst h2; simp [h1, Ne.symm h1]
    · simp [h1, h2, Ne.symm h1, Ne.symm h2]

/-- Every piece after a move was on the same square before, or is the moved
piece (after conversion or promotion) on the final square. -/
theorem applyMove_pieces {o : Options} {p : Position} {m : Move} {q : Piece} (hq : p.at m.src = some q)
    {t : Nat} {r : Piece} (h : (applyMove o p m).at t = some r) :
    (t ≠ m.dst ∧ t ≠ m.src ∧ p.at t = some r) ∨ (t = m.dst ∧ r = newPiece o q m (capturedPieces p m)) := by
  rw [applyMove_at hq] at h
  by_cases h1 : t = m.dst
  · subst h1; simp at h; right; exact ⟨rfl, h.2.symm⟩
  · simp only [h1, ite_false] at h
    by_cases h2 : t = m.src
    · simp [h2] at h
    · simp only [h2, ite_false] at h
      split at h
      · cases h
      · exact Or.inl ⟨h1, h2, h⟩

/-! ### The moving piece after steps 2 and 3 -/

/-- Step 2 or 3 changes a piece only into its own promoted form or into a
spirit piece, keeping the colour. -/
theorem newPiece_cases (o : Options) (q : Piece) (m : Move) (cs : List Piece) :
    newPiece o q m cs = q ∨
    (newPiece o q m cs = { q with prom := true } ∧ q.prom = false ∧ canPromote o q.base = true) ∨
    (∃ b, (b = .DS ∨ b = .DV) ∧ newPiece o q m cs = { q with base := b, prom := true }) := by
  unfold newPiece
  split
  · rename_i b hb
    right; right
    refine ⟨b, ?_, rfl⟩
    unfold convertTo at hb
    split at hb
    · cases hb
    · simp only [Option.map_eq_some_iff] at hb
      obtain ⟨e, he, rfl⟩ := hb
      have := List.find?_some he
      simp only [Piece.spirit, Bool.or_eq_true, beq_iff_eq] at this
      exact this
  · split
    · rename_i hp
      right; left
      unfold promotes at hp
      simp only [Bool.and_eq_true, Bool.not_eq_true'] at hp
      exact ⟨rfl, hp.1.1, hp.1.2⟩
    · left; rfl

theorem newPiece_color (o : Options) (q : Piece) (m : Move) (cs : List Piece) :
    (newPiece o q m cs).color = q.color := by
  rcases newPiece_cases o q m cs with h | ⟨h, _⟩ | ⟨b, _, h⟩ <;> rw [h]

/-! ### Squares -/

theorem offset_lt {s : Nat} {dx dy : Int} {t : Nat} (h : offset s dx dy = some t) : t < 304 := by
  dsimp only [offset] at h
  split at h
  · cases h; rename_i hb; simp only [mkSq]; omega
  · cases h

theorem stepK_lt {c : Color} {s : Nat} {d : Dir} {k t : Nat} (h : stepK c s d k = some t) : t < 304 :=
  offset_lt h

theorem rayFrom_lt {c : Color} {s : Nat} {d : Dir} {t : Nat} (h : t ∈ rayFrom c s d) : t < 304 := by
  simp only [rayFrom, List.mem_filterMap] at h
  obtain ⟨_, _, h⟩ := h
  exact stepK_lt h

theorem lineN_lt {c : Color} {s : Nat} {d : Dir} {n : Nat} {l : List Nat} (h : lineN c s d n = some l) :
    ∀ t ∈ l, t < 304 := by
  dsimp only [lineN] at h
  split at h
  · cases h; intro t ht
    simp only [List.mem_filterMap] at ht
    obtain ⟨_, _, ht⟩ := ht
    exact stepK_lt ht
  · cases h

theorem lionSquares_lt {s t : Nat} (h : t ∈ lionSquares s) : t < 304 := by
  simp only [lionSquares, List.mem_filterMap] at h
  obtain ⟨_, _, h⟩ := h
  exact offset_lt h

theorem neighbours_lt {s t : Nat} (h : t ∈ neighbours s) : t < 304 := by
  simp only [neighbours, List.mem_filterMap] at h
  obtain ⟨_, _, h⟩ := h
  exact offset_lt h

/-! ### Generated moves -/

/-- What every generated move of the piece q on s satisfies. -/
structure MoveOK (p : Position) (q : Piece) (s : Nat) (m : Move) : Prop where
  src : m.src = s
  dst_lt : m.dst = s ∨ m.dst < 304
  caps_lt : ∀ t ∈ m.caps, t < 304
  caps_ok : ∀ t ∈ m.caps, capturable p q t = true
  land : m.dst ≠ s → canLand p q m.dst = true

theorem slideTargets_mem {p : Position} {q : Piece} {l : List Nat} {t : Nat}
    (h : t ∈ slideTargets p q l) : t ∈ l ∧ canLand p q t = true := by
  induction l with
  | nil => simp [slideTargets] at h
  | cons x rest ih =>
    unfold slideTargets at h
    split at h
    · rename_i he
      simp only [List.mem_cons] at h
      rcases h with rfl | h
      · exact ⟨by simp, by simp [canLand, he]⟩
      · obtain ⟨a, b⟩ := ih h; exact ⟨by simp [a], b⟩
    · rename_i e he
      split at h
      · rename_i hd
        simp only [List.mem_singleton] at h
        subst h
        exact ⟨by simp, by simp [canLand, he, hd]⟩
      · simp at h

theorem sublistsOf_sub {l x : List Nat} (h : x ∈ sublistsOf l) : ∀ y ∈ x, y ∈ l := by
  induction l generalizing x with
  | nil => simp [sublistsOf] at h; subst h; simp
  | cons a rest ih =>
    simp only [sublistsOf, List.mem_append, List.mem_map] at h
    rcases h with ⟨x', hx', rfl⟩ | h
    · intro y hy
      simp only [List.mem_cons] at hy ⊢
      rcases hy with rfl | hy
      · exact Or.inl rfl
      · exact Or.inr (ih hx' y hy)
    · intro y hy; exact List.mem_cons_of_mem _ (ih h y hy)

theorem ne_of_lt_or_off {s t : Nat} (hs : s ∉ [t]) : t ≠ s := by
  intro h; subst h; simp at hs

/-- Offsets from a square are never the square itself when the vector is non-zero. -/
theorem offset_ne {s : Nat} {dx dy : Int} {t : Nat} (h : offset s dx dy = some t) (hne : dx ≠ 0 ∨ dy ≠ 0) :
    t ≠ s := by
  dsimp only [offset] at h
  split at h
  · cases h
    rename_i hb
    simp only [mkSq, sqX, sqY] at hb ⊢
    intro e
    have h1 := Int.toNat_of_nonneg hb.1
    have h2 := Int.toNat_of_nonneg hb.2.2.1
    rcases hne with hne | hne <;> omega
  · cases h

theorem absOf_ne (c : Color) (u v : Int) (h : u ≠ 0 ∨ v ≠ 0) :
    (absOf c u v).1 ≠ 0 ∨ (absOf c u v).2 ≠ 0 := by
  cases c <;> simp [absOf] <;> omega

theorem stepK_ne {c : Color} {s : Nat} {d : Dir} {k t : Nat} (h : stepK c s d k = some t)
    (hd : d.u ≠ 0 ∨ d.v ≠ 0) (hk : 0 < k) : t ≠ s := by
  unfold stepK at h
  refine offset_ne h (absOf_ne c _ _ ?_)
  rcases hd with hd | hd
  · left; intro e; rcases Int.mul_eq_zero.mp e with e | e
    · exact hd e
    · omega
  · right; intro e; rcases Int.mul_eq_zero.mp e with e | e
    · exact hd e
    · omega

theorem dir_nonzero {d : Dir} (h : d ∈ Dir.all8) : d.u ≠ 0 ∨ d.v ≠ 0 := by
  simp only [Dir.all8, List.mem_cons, List.mem_nil_iff, or_false] at h
  rcases h with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> decide

theorem rayFrom_ne {c : Color} {s : Nat} {d : Dir} {t : Nat} (h : t ∈ rayFrom c s d)
    (hd : d.u ≠ 0 ∨ d.v ≠ 0) : t ≠ s := by
  simp only [rayFrom, List.mem_filterMap] at h
  obtain ⟨k, _, h⟩ := h
  exact stepK_ne h hd (by omega)

theorem lionSquares_ne {s t : Nat} (h : t ∈ lionSquares s) : t ≠ s := by
  simp only [lionSquares, List.mem_filterMap] at h
  obtain ⟨v, hv, h⟩ := h
  refine offset_ne h ?_
  have : ∀ v ∈ lionVecs, v.1 ≠ 0 ∨ v.2 ≠ 0 := by decide
  exact this v hv

end Maka
