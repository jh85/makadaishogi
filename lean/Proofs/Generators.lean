/-
Every generated move satisfies `MoveOK` (Lemmas.lean): one case per
movement component (sections 4, 6, 7.1, 7.3).
-/
import Proofs.Lemmas

namespace Maka

theorem canLand_of_empty {p : Position} {q : Piece} {t : Nat} (h : p.isEmpty t = true) :
    canLand p q t = true := by
  simp only [Position.isEmpty, Option.isNone_iff_eq_none] at h
  simp [canLand, h]

theorem stepMoves_ok {p : Position} {q : Piece} {s : Nat} {d : Dir} {m : Move}
    (h : m ∈ stepMoves p q s d) : MoveOK p q s m := by
  unfold stepMoves at h
  split at h
  · simp at h
  · rename_i t ht
    split at h
    · rename_i hl
      simp only [List.mem_singleton] at h
      subst h
      exact ⟨rfl, Or.inr (stepK_lt ht), by simp, by simp, fun _ => hl⟩
    · simp at h

theorem slideMoves_ok {p : Position} {q : Piece} {s : Nat} {d : Dir} {m : Move}
    (h : m ∈ slideMoves p q s d) : MoveOK p q s m := by
  simp only [slideMoves, List.mem_map] at h
  obtain ⟨t, ht, rfl⟩ := h
  obtain ⟨h1, h2⟩ := slideTargets_mem ht
  exact ⟨rfl, Or.inr (rayFrom_lt h1), by simp, by simp, fun _ => h2⟩

theorem getLastD_mem_or {l : List Nat} {s : Nat} : l.getLastD s = s ∨ l.getLastD s ∈ l := by
  cases l with
  | nil => left; rfl
  | cons a l =>
    right
    rw [List.getLastD_eq_getLast?, List.getLast?_eq_some_getLast (by simp)]
    simp [List.getLast_mem]

theorem odoriMoves_ok {p : Position} {q : Piece} {s n : Nat} {d : Dir} {m : Move}
    (h : m ∈ odoriMoves p q s n d) : MoveOK p q s m := by
  unfold odoriMoves at h
  split at h
  · simp at h
  · rename_i sqs hs
    have hlt := lineN_lt hs
    dsimp only at h
    split at h
    · rename_i hl
      simp only [List.mem_map] at h
      obtain ⟨cs, hcs, rfl⟩ := h
      have hsub := sublistsOf_sub hcs
      refine ⟨rfl, ?_, ?_, ?_, fun _ => hl⟩
      · rcases getLastD_mem_or (l := sqs) (s := s) with e | e
        · exact Or.inl e
        · exact Or.inr (hlt _ e)
      · intro t ht
        have := hsub t ht
        rw [List.mem_filter] at this
        exact hlt t (List.mem_of_mem_take this.1)
      · intro t ht
        have := hsub t ht
        rw [List.mem_filter] at this
        exact this.2
    · simp at h

theorem lionMoveMoves_ok {p : Position} {q : Piece} {s : Nat} {m : Move}
    (h : m ∈ lionMoveMoves p s) : MoveOK p q s m := by
  simp only [lionMoveMoves, List.mem_map, List.mem_filter] at h
  obtain ⟨t, ⟨ht, he⟩, rfl⟩ := h
  exact ⟨rfl, Or.inr (lionSquares_lt ht), by simp, by simp, fun _ => canLand_of_empty he⟩

theorem dogMoveMoves_ok {p : Position} {q : Piece} {s : Nat} {m : Move}
    (h : m ∈ dogMoveMoves p q s) : MoveOK p q s m := by
  simp only [dogMoveMoves, List.mem_flatMap, List.mem_map, List.mem_filter, List.mem_filterMap] at h
  obtain ⟨d, _, t, ⟨⟨k, _, hk⟩, he⟩, rfl⟩ := h
  exact ⟨rfl, Or.inr (stepK_lt hk), by simp, by simp, fun _ => canLand_of_empty he⟩

theorem lionIguiMoves_ok {p : Position} {q : Piece} {s : Nat} {m : Move}
    (h : m ∈ lionIguiMoves p q s) : MoveOK p q s m := by
  simp only [lionIguiMoves, List.mem_append, List.mem_map, List.mem_filter, List.mem_flatMap] at h
  rcases h with ⟨t, ⟨ht, hc⟩, rfl⟩ | ⟨a, ⟨ha, hac⟩, b, ⟨hb, hbc⟩, rfl⟩
  · refine ⟨rfl, Or.inl rfl, ?_, ?_, fun h => absurd rfl h⟩
    · intro x hx; simp at hx; subst hx; exact lionSquares_lt ht
    · intro x hx; simp at hx; subst hx; exact hc
  · simp only [Bool.and_eq_true] at hbc
    refine ⟨rfl, Or.inl rfl, ?_, ?_, fun h => absurd rfl h⟩
    · intro x hx; simp at hx
      rcases hx with rfl | rfl
      · exact neighbours_lt ha
      · exact neighbours_lt hb
    · intro x hx; simp at hx
      rcases hx with rfl | rfl
      · exact hac
      · exact hbc.1.2

theorem dogIguiMoves_ok {p : Position} {q : Piece} {s : Nat} {m : Move}
    (h : m ∈ dogIguiMoves p q s) : MoveOK p q s m := by
  simp only [dogIguiMoves, List.mem_flatMap, List.mem_map, List.mem_filter] at h
  obtain ⟨d, _, cs, ⟨hcs, _⟩, rfl⟩ := h
  have hsub := sublistsOf_sub hcs
  refine ⟨rfl, Or.inl rfl, ?_, ?_, fun h => absurd rfl h⟩
  · intro t ht
    have := hsub t ht
    simp only [List.mem_filter, List.mem_filterMap] at this
    obtain ⟨⟨k, _, hk⟩, _⟩ := this
    exact stepK_lt hk
  · intro t ht
    have := hsub t ht
    simp only [List.mem_filter] at this
    exact this.2

theorem hookMoves_ok {p : Position} {q : Piece} {s : Nat} {dg : Bool} {m : Move}
    (h : m ∈ hookMoves p q s dg) : MoveOK p q s m := by
  simp only [hookMoves, List.mem_flatMap] at h
  obtain ⟨d, _, c, hc, hm⟩ := h
  obtain ⟨hc1, hc2⟩ := slideTargets_mem hc
  split at hm
  · simp only [List.mem_singleton] at hm
    subst hm
    exact ⟨rfl, Or.inr (rayFrom_lt hc1), by simp, by simp, fun _ => hc2⟩
  · simp only [List.mem_cons, List.mem_flatMap, List.mem_map] at hm
    rcases hm with rfl | ⟨d2, _, t, ht, rfl⟩
    · exact ⟨rfl, Or.inr (rayFrom_lt hc1), by simp, by simp, fun _ => hc2⟩
    · obtain ⟨ht1, ht2⟩ := slideTargets_mem ht
      exact ⟨rfl, Or.inr (rayFrom_lt ht1), by simp, by simp, fun _ => ht2⟩

theorem emperorCandidates_ok {p : Position} {q : Piece} {s : Nat} {m : Move}
    (h : m ∈ emperorCandidates p q s) : MoveOK p q s m := by
  simp only [emperorCandidates, List.mem_map, List.mem_filter, allSquares, List.mem_range,
    Bool.and_eq_true] at h
  obtain ⟨t, ⟨ht, _, hl⟩, rfl⟩ := h
  exact ⟨rfl, Or.inr ht, by simp, by simp, fun _ => hl⟩

theorem componentMoves_ok {p : Position} {q : Piece} {s : Nat} {mv : Movement} {m : Move}
    (h : m ∈ componentMoves p q s mv) : MoveOK p q s m := by
  cases mv with
  | step d => exact stepMoves_ok h
  | slide d => exact slideMoves_ok h
  | odori n d => exact odoriMoves_ok h
  | lionMove => exact lionMoveMoves_ok h
  | lionIgui => exact lionIguiMoves_ok h
  | dogMove => exact dogMoveMoves_ok h
  | dogIgui => exact dogIguiMoves_ok h
  | hook dg => exact hookMoves_ok h
  | emperor => exact emperorCandidates_ok h

theorem mem_pieceMoves {p : Position} {s : Nat} {m : Move} (h : m ∈ pieceMoves p s) :
    ∃ q, p.at s = some q ∧ ∃ mv ∈ q.moves, m ∈ componentMoves p q s mv := by
  unfold pieceMoves at h
  split at h
  · simp at h
  · rename_i q hq
    rw [List.mem_eraseDups, List.mem_flatMap] at h
    exact ⟨q, hq, h⟩

theorem pieceMoves_ok {p : Position} {s : Nat} {m : Move} (h : m ∈ pieceMoves p s) :
    ∃ q, p.at s = some q ∧ MoveOK p q s m := by
  obtain ⟨q, hq, mv, _, hm⟩ := mem_pieceMoves h
  exact ⟨q, hq, componentMoves_ok hm⟩

theorem mem_ownSquares {p : Position} {emp : Bool} {s : Nat} (h : s ∈ ownSquares p emp) :
    ∃ q, p.at s = some q ∧ q.color = p.stm ∧ q.emperor = emp := by
  simp only [ownSquares, List.mem_filter] at h
  obtain ⟨_, h⟩ := h
  split at h
  · rename_i q hq
    simp only [Bool.and_eq_true, beq_iff_eq] at h
    exact ⟨q, hq, h.1, h.2⟩
  · cases h

/-- A legal move belongs to a piece of the side to move. -/
theorem mem_legalMoves {o : Options} {p : Position} {m : Move} (h : m ∈ legalMoves o p) :
    ∃ q, p.at m.src = some q ∧ q.color = p.stm ∧ m ∈ pieceMoves p m.src ∧ MoveOK p q m.src m := by
  have key : ∀ emp, m ∈ (ownSquares p emp).flatMap (pieceMoves p) →
      ∃ q, p.at m.src = some q ∧ q.color = p.stm ∧ m ∈ pieceMoves p m.src ∧ MoveOK p q m.src m := by
    intro emp hm
    rw [List.mem_flatMap] at hm
    obtain ⟨s, hs, hm⟩ := hm
    obtain ⟨q, hq, hc, _⟩ := mem_ownSquares hs
    obtain ⟨q', hq', ok⟩ := pieceMoves_ok hm
    rw [hq] at hq'; cases hq'
    have := ok.src; subst this
    exact ⟨q, hq, hc, hm, ok⟩
  unfold legalMoves at h
  rw [List.mem_append] at h
  rcases h with h | h
  · exact key false h
  · unfold emperorMoves at h
    rw [List.mem_filter] at h
    exact key true h.1

/-- The squares of a legal move are on the board. -/
theorem legal_onBoard {o : Options} {p : Position} (hsize : p.board.size = 304) {m : Move}
    (h : m ∈ legalMoves o p) : m.src < 304 ∧ m.dst < 304 ∧ ∀ t ∈ m.caps, t < 304 := by
  obtain ⟨q, hq, _, _, ok⟩ := mem_legalMoves h
  have hs : m.src < 304 := by
    apply Classical.byContradiction; intro hn
    rw [Position.at_out p _ (by omega)] at hq; cases hq
  refine ⟨hs, ?_, ok.caps_lt⟩
  rcases ok.dst_lt with e | e
  · rw [e]; exact hs
  · exact e

/-! ### Lion-type pieces -/

theorem lionType_moves (q : Piece) (h : q.lionType = true) :
    ∀ mv ∈ q.moves, mv = .lionMove ∨ mv = .lionIgui ∨ mv = .dogMove ∨ mv = .dogIgui := by
  rcases q with ⟨c, b, pr⟩
  cases pr <;> cases b <;> simp [Piece.lionType] at h <;> simp [Piece.moves, promotedMoves, unpromotedMoves]

/-- A lion-type piece never captures by displacement: its moves end on an
empty square or on its own square (igui). -/
theorem lionType_no_displacement {p : Position} {s : Nat} {q : Piece} {m : Move}
    (hq : p.at s = some q) (hl : q.lionType = true) (h : m ∈ pieceMoves p s) :
    m.dst = s ∨ p.at m.dst = none := by
  obtain ⟨q', hq', mv, hmv, hm⟩ := mem_pieceMoves h
  rw [hq] at hq'; cases hq'
  rcases lionType_moves q hl mv hmv with rfl | rfl | rfl | rfl
  · simp only [componentMoves, lionMoveMoves, List.mem_map, List.mem_filter] at hm
    obtain ⟨t, ⟨_, he⟩, rfl⟩ := hm
    right; simpa [Position.isEmpty] using he
  · left; exact (lionIguiMoves_ok hm).src ▸ (by
      simp only [componentMoves, lionIguiMoves, List.mem_append, List.mem_map, List.mem_filter,
        List.mem_flatMap] at hm
      rcases hm with ⟨t, _, rfl⟩ | ⟨a, _, b, _, rfl⟩ <;> rfl)
  · simp only [componentMoves, dogMoveMoves, List.mem_flatMap, List.mem_map, List.mem_filter] at hm
    obtain ⟨d, _, t, ⟨_, he⟩, rfl⟩ := hm
    right; simpa [Position.isEmpty] using he
  · simp only [componentMoves, dogIguiMoves, List.mem_flatMap, List.mem_map, List.mem_filter] at hm
    obtain ⟨d, _, cs, _, rfl⟩ := hm
    left; rfl

end Maka
