/-
RULES.md 11.1: "The opposing capricorns stand on squares of opposite colour,
and so do the opposing bishops and the opposing flying dragons. They can
never capture each other while they stay unpromoted and unconverted."

  * every move of an unpromoted capricorn, bishop or flying dragon ends on
    the colour of its start square, and captures only there
    (`trio_moves_colour`);
  * so in every reachable position each unpromoted one stands on the colour
    of its start square in the initial position (`trio_colours`);
  * so none of them ever captures an unpromoted enemy piece of its own kind
    (`trio_no_capture`).

The claim holds kind by kind only: Sente's capricorn stands on colour 1,
Sente's bishops and flying dragons on colour 0, so a bishop may capture the
enemy capricorn.
-/
import Proofs.Invariants

namespace Maka

/-! ### Diagonal steps keep the colour of the square -/

theorem offset_colour {s : Nat} {dx dy : Int} {t : Nat} (h : offset s dx dy = some t)
    (he : (dx + dy) % 2 = 0) : sqColour t = sqColour s := by
  dsimp only [offset] at h
  split at h
  · cases h
    rename_i hb
    obtain ⟨h1, h2, h3, h4⟩ := hb
    simp only [sqX, sqY] at h1 h2 h3 h4
    simp only [sqColour, mkSq, sqX, sqY]
    omega
  · cases h

theorem stepK_colour {c : Color} {s : Nat} {d : Dir} {k t : Nat} (hd : d ∈ Dir.diag)
    (h : stepK c s d k = some t) : sqColour t = sqColour s := by
  unfold stepK at h
  apply offset_colour h
  simp only [Dir.diag, List.mem_cons, List.not_mem_nil, or_false] at hd
  rcases hd with rfl | rfl | rfl | rfl <;> cases c <;>
    simp only [absOf, Dir.FL, Dir.FR, Dir.BL, Dir.BR] <;> omega

theorem rayFrom_colour {c : Color} {s : Nat} {d : Dir} {t : Nat} (hd : d ∈ Dir.diag)
    (h : t ∈ rayFrom c s d) : sqColour t = sqColour s := by
  simp only [rayFrom, List.mem_filterMap] at h
  obtain ⟨_, _, h⟩ := h
  exact stepK_colour hd h

theorem lineN_colour {c : Color} {s : Nat} {d : Dir} {n : Nat} {l : List Nat} (hd : d ∈ Dir.diag)
    (h : lineN c s d n = some l) : ∀ t ∈ l, sqColour t = sqColour s := by
  dsimp only [lineN] at h
  split at h
  · cases h; intro t ht
    simp only [List.mem_filterMap] at ht
    obtain ⟨_, _, ht⟩ := ht
    exact stepK_colour hd ht
  · cases h

theorem getLastD_cases : ∀ (l : List Nat) (a : Nat), l.getLastD a = a ∨ l.getLastD a ∈ l
  | [], a => Or.inl rfl
  | x :: l, _ => by
    rw [List.getLastD_cons]
    rcases getLastD_cases l x with h | h
    · rw [h]; exact Or.inr (List.mem_cons_self ..)
    · exact Or.inr (List.mem_cons_of_mem _ h)

/-! ### The moves of the three kinds -/

/-- A move that ends on the colour of its start square and captures only there. -/
def SameColour (s : Nat) (m : Move) : Prop :=
  sqColour m.dst = sqColour s ∧ ∀ d ∈ m.caps, sqColour d = sqColour s

theorem slide_colour {p : Position} {q : Piece} {s : Nat} {d : Dir} {m : Move} (hd : d ∈ Dir.diag)
    (hm : m ∈ slideMoves p q s d) : SameColour s m := by
  simp only [slideMoves, List.mem_map] at hm
  obtain ⟨t, ht, rfl⟩ := hm
  exact ⟨rayFrom_colour hd (slideTargets_mem ht).1, by simp⟩

theorem odori_colour {p : Position} {q : Piece} {s n : Nat} {d : Dir} {m : Move} (hd : d ∈ Dir.diag)
    (hm : m ∈ odoriMoves p q s n d) : SameColour s m := by
  unfold odoriMoves at hm
  split at hm
  · cases hm
  · rename_i sqs hl
    have hc := lineN_colour hd hl
    simp only at hm
    split at hm
    · simp only [List.mem_map] at hm
      obtain ⟨cs, hcs, rfl⟩ := hm
      refine ⟨?_, fun y hy => ?_⟩
      · rcases getLastD_cases sqs s with h | h
        · simp only [h]
        · exact hc _ h
      · have := sublistsOf_sub hcs y hy
        simp only [List.mem_filter] at this
        exact hc y (List.mem_of_mem_take this.1)
    · cases hm

theorem hook_colour {p : Position} {q : Piece} {s : Nat} {m : Move}
    (hm : m ∈ hookMoves p q s true) : SameColour s m := by
  simp only [hookMoves, ↓reduceIte, List.mem_flatMap] at hm
  obtain ⟨d, hd, c, hc, hm⟩ := hm
  have hcs : sqColour c = sqColour s := rayFrom_colour hd (slideTargets_mem hc).1
  split at hm
  · simp only [List.mem_singleton] at hm; subst hm
    exact ⟨hcs, by simp⟩
  · simp only [List.mem_cons, List.mem_flatMap, List.mem_map, List.mem_filter] at hm
    rcases hm with rfl | ⟨d2, ⟨hd2, _⟩, t, ht, rfl⟩
    · exact ⟨hcs, by simp⟩
    · exact ⟨(rayFrom_colour hd2 (slideTargets_mem ht).1).trans hcs, by simp⟩

/-- The capricorn, the bishop and the flying dragon. -/
def trio (b : Base) : Bool := b == .CA || b == .BI || b == .FD

/-- Every move of an unpromoted capricorn, bishop or flying dragon ends on
the colour of its start square and captures only there. -/
theorem trio_moves_colour {p : Position} {s : Nat} {q : Piece} {m : Move} (hq : p.at s = some q)
    (hp : q.prom = false) (hb : trio q.base = true) (hm : m ∈ pieceMoves p s) : SameColour s m := by
  obtain ⟨q', hq', mv, hmv, hm⟩ := mem_pieceMoves hm
  rw [hq] at hq'; cases hq'
  simp only [Piece.moves, hp, Bool.false_eq_true, ↓reduceIte] at hmv
  simp only [trio, Bool.or_eq_true, beq_iff_eq] at hb
  rcases hb with (hb | hb) | hb <;> rw [hb] at hmv <;>
    simp only [unpromotedMoves, slides, odoris, List.mem_map, List.mem_singleton] at hmv
  · subst hmv; exact hook_colour hm
  · obtain ⟨d, hd, rfl⟩ := hmv; exact slide_colour hd hm
  · obtain ⟨d, hd, rfl⟩ := hmv; exact odori_colour hd hm

theorem capturedSquares_colour {p : Position} {s : Nat} {m : Move} (h : SameColour s m) :
    ∀ d ∈ capturedSquares p m, sqColour d = sqColour s := by
  intro d hd
  simp only [capturedSquares, List.mem_append] at hd
  rcases hd with hd | hd
  · exact h.2 d hd
  · split at hd
    · simp only [List.mem_singleton] at hd; subst hd; exact h.1
    · cases hd

/-! ### The invariant -/

/-- The colour of the squares of an unpromoted capricorn, bishop or flying
dragon in the initial position: 1 for Sente's capricorn and Gote's bishops
and flying dragons, 0 for the others. -/
def homeColour (r : Piece) : Nat := if (r.color == .sente) == (r.base == .CA) then 1 else 0

def TrioColours (p : Position) : Prop :=
  ∀ t r, p.at t = some r → r.prom = false → trio r.base = true → sqColour t = homeColour r

theorem trioColours_start : TrioColours startPos := by
  have hall : startPos.pieces.all (fun (t, r) => !(!r.prom && trio r.base) || sqColour t == homeColour r) := by
    decide +kernel
  intro t r hr hp hb
  have ht : t < 304 := by
    apply Classical.byContradiction; intro hn
    rw [Position.at_out _ t (by rw [startPos_size]; omega)] at hr; cases hr
  have hmem : (t, r) ∈ startPos.pieces := by
    simp only [Position.pieces, List.mem_filterMap, allSquares, List.mem_range]
    exact ⟨t, ht, by simp [hr]⟩
  have := List.all_eq_true.mp hall _ hmem
  simpa [hp, hb] using this

theorem trioColours_step {o : Options} {p : Position} {m : Move} (h : TrioColours p)
    (hm : m ∈ legalMoves o p) : TrioColours (applyMove o p m) := by
  obtain ⟨q, hq, _, hpm, _⟩ := mem_legalMoves hm
  intro t r hr hp hb
  rcases applyMove_pieces hq hr with ⟨_, _, hr'⟩ | ⟨rfl, rfl⟩
  · exact h t r hr' hp hb
  · rcases newPiece_cases o q m (capturedPieces p m) with e | ⟨e, _⟩ | ⟨b, _, e⟩ <;> rw [e] at hp hb ⊢
    · rw [(trio_moves_colour hq hp hb hpm).1]; exact h _ _ hq hp hb
    · cases hp
    · cases hp

/-- In every reachable position, every unpromoted capricorn, bishop and
flying dragon stands on the colour of its start square. -/
theorem trio_colours {o : Options} {p : Position} (h : ReachablePos o p) : TrioColours p :=
  h.induct_pieces TrioColours trioColours_start (fun _ _ hp hm => trioColours_step hp hm)

/-- RULES.md 11.1: in a game from the initial position, an unpromoted
capricorn, bishop or flying dragon never captures an unpromoted enemy piece
of its own kind (a converted piece is a spirit piece, so its kind differs). -/
theorem trio_no_capture {o : Options} {p : Position} (h : ReachablePos o p) {m : Move}
    (hm : m ∈ legalMoves o p) {q : Piece} (hq : p.at m.src = some q) (hp : q.prom = false)
    (hb : trio q.base = true) : ∀ d ∈ capturedSquares p m, ∀ e, p.at d = some e →
      e.prom = false → e.base ≠ q.base := by
  obtain ⟨q', hq', _, hpm, ok⟩ := mem_legalMoves hm
  rw [hq] at hq'; cases hq'
  intro d hd e he hep heb
  have hinv := trio_colours h
  have hcol : sqColour d = sqColour m.src := capturedSquares_colour (trio_moves_colour hq hp hb hpm) d hd
  have h1 := hinv _ _ hq hp hb
  have h2 := hinv _ _ he hep (by rw [heb]; exact hb)
  -- the captured piece is an enemy piece
  have hcolr : e.color ≠ q.color := by
    have hmc : mayCapture q e = true := by
      simp only [capturedSquares, List.mem_append] at hd
      rcases hd with hd | hd
      · have := ok.caps_ok d hd
        simpa only [capturable, he] using this
      · split at hd
        · rename_i hc
          simp only [List.mem_singleton] at hd; subst hd
          simp only [bne_iff_ne, ne_eq, Bool.and_eq_true] at hc
          have := ok.land hc.1
          simp only [canLand, he, mayDisplace, Bool.and_eq_true] at this
          exact this.1
        · cases hd
    simp only [mayCapture, Bool.and_eq_true, bne_iff_ne] at hmc
    exact hmc.1
  rw [hcol, h1] at h2
  revert h2 hcolr
  simp only [homeColour, heb]
  cases e.color <;> cases q.color <;> cases (q.base == Base.CA) <;> decide
