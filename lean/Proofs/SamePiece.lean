/-
Target (c), second half for one piece (RULES.md v0.4, 10.3): "Two different
moves of the same piece always lead to different positions."

Proof plan (the sketch of the v0.4 follow-up):
  * the final square is read off the position after the move: for an igui
    the start square still holds the mover, otherwise it is empty, and the
    final square holds a piece of the mover's colour, which it did not hold
    before (`canLand`) and which no capture leaves there;
  * the set of squares captured without displacement is read off as the
    squares that held an enemy piece and are now empty;
  * the order of those squares is fixed by the geometry: every generator
    lists them by strictly increasing distance from the start square, except
    a lion igui of two pieces both adjacent to the lion. There 10.3 emits one
    order only (`pairEmitted`), unless one piece is of each spirit group, and
    then the two orders convert the lion differently.
-/
import Proofs.Generators

namespace Maka

/-! ### Geometry -/

theorem dist_offset {s : Nat} {dx dy : Int} {t : Nat} (h : offset s dx dy = some t) :
    dist s t = max dx.natAbs dy.natAbs := by
  dsimp only [offset] at h
  split at h
  · cases h
    rename_i hb
    obtain ⟨h1, h2, h3, h4⟩ := hb
    simp only [sqX, sqY] at h1 h2 h3 h4
    simp only [dist, mkSq, sqX, sqY]
    omega
  · cases h

theorem dist_self_eq {s t : Nat} (h : dist s t = 0) : s = t := by
  simp only [dist, sqX, sqY] at h
  omega

theorem dist_stepK {c : Color} {s : Nat} {d : Dir} {k t : Nat} (hd : d ∈ Dir.all8)
    (h : stepK c s d k = some t) : dist s t = k := by
  unfold stepK at h
  rw [dist_offset h]
  simp only [Dir.all8, List.mem_cons, List.mem_nil_iff, or_false] at hd
  rcases hd with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> cases c <;>
    simp [absOf, Dir.F, Dir.B, Dir.L, Dir.R, Dir.FL, Dir.FR, Dir.BL, Dir.BR] <;> omega

theorem dist_self (s : Nat) : dist s s = 0 := by simp [dist]

theorem dist_pos_ne {s t : Nat} (h : 0 < dist s t) : t ≠ s := by
  rintro rfl; rw [dist_self] at h; omega

theorem ne_dist_pos {s t : Nat} (h : t ≠ s) : 0 < dist s t :=
  Nat.pos_of_ne_zero fun e => h (dist_self_eq e).symm

theorem neighbourVecs_one : ∀ v ∈ neighbourVecs, max v.1.natAbs v.2.natAbs = 1 := by decide

theorem dist_neighbours {s t : Nat} (h : t ∈ neighbours s) : dist s t = 1 := by
  simp only [neighbours, List.mem_filterMap] at h
  obtain ⟨v, hv, h⟩ := h
  rw [dist_offset h]
  exact neighbourVecs_one v hv

theorem neighbours_ne {s t : Nat} (h : t ∈ neighbours s) : t ≠ s :=
  dist_pos_ne (by rw [dist_neighbours h]; omega)

/-- The squares s+d, …, s+nd, by strictly increasing distance from s. -/
theorem ray_pairwise {c : Color} {s : Nat} {d : Dir} {n : Nat} (hd : d ∈ Dir.all8) :
    ((List.range n).filterMap fun k => stepK c s d (k + 1)).Pairwise
      (fun a b => dist s a < dist s b) := by
  rw [List.pairwise_filterMap]
  refine List.Pairwise.imp ?_ List.pairwise_lt_range
  intro i j hij a ha b hb
  rw [dist_stepK hd (Option.mem_def.mp ha), dist_stepK hd (Option.mem_def.mp hb)]
  omega

theorem ray_pos {c : Color} {s : Nat} {d : Dir} {n : Nat} (hd : d ∈ Dir.all8) :
    ∀ t ∈ (List.range n).filterMap (fun k => stepK c s d (k + 1)), 0 < dist s t := by
  intro t ht
  simp only [List.mem_filterMap] at ht
  obtain ⟨k, _, hk⟩ := ht
  rw [dist_stepK hd hk]; omega

/-! ### Lists -/

theorem sublistsOf_sublist {l x : List Nat} (h : x ∈ sublistsOf l) : x.Sublist l := by
  induction l generalizing x with
  | nil => simp [sublistsOf] at h; subst h; exact List.Sublist.slnil
  | cons a rest ih =>
    simp only [sublistsOf, List.mem_append, List.mem_map] at h
    rcases h with ⟨x', hx', rfl⟩ | h
    · exact (ih hx').cons_cons a
    · exact (ih h).cons a

/-- Two lists sorted strictly by the same key, with the same members, are equal. -/
theorem eq_of_sorted (f : Nat → Nat) : ∀ {l1 l2 : List Nat}, l1.Pairwise (fun a b => f a < f b) →
    l2.Pairwise (fun a b => f a < f b) → (∀ x, x ∈ l1 ↔ x ∈ l2) → l1 = l2
  | [], [], _, _, _ => rfl
  | [], b :: _, _, _, h => absurd ((h b).2 (by simp)) (by simp)
  | a :: _, [], _, _, h => absurd ((h a).1 (by simp)) (by simp)
  | a :: r1, b :: r2, h1, h2, h => by
    rw [List.pairwise_cons] at h1 h2
    have hab : a = b := by
      apply Classical.byContradiction; intro hne
      have ha2 : a ∈ r2 := by
        have := (h a).1 (by simp)
        rcases List.mem_cons.mp this with e | e
        · exact absurd e hne
        · exact e
      have hb1 : b ∈ r1 := by
        have := (h b).2 (by simp)
        rcases List.mem_cons.mp this with e | e
        · exact absurd e.symm hne
        · exact e
      have := h2.1 a ha2
      have := h1.1 b hb1
      omega
    subst hab
    congr 1
    apply eq_of_sorted f h1.2 h2.2
    intro x
    constructor
    · intro hx
      rcases List.mem_cons.mp ((h x).1 (List.mem_cons_of_mem _ hx)) with e | e
      · subst e; have := h1.1 _ hx; omega
      · exact e
    · intro hx
      rcases List.mem_cons.mp ((h x).2 (List.mem_cons_of_mem _ hx)) with e | e
      · subst e; have := h2.1 _ hx; omega
      · exact e

theorem pairwise_two {R : Nat → Nat → Prop} : ∀ {l : List Nat}, l.Pairwise R →
    ∀ {a b : Nat}, a ∈ l → b ∈ l → a ≠ b → R a b ∨ R b a
  | [], _, _, _, ha, _, _ => absurd ha (by simp)
  | x :: r, h, a, b, ha, hb, hne => by
    rw [List.pairwise_cons] at h
    rcases List.mem_cons.mp ha with ea | ha'
    · rcases List.mem_cons.mp hb with eb | hb'
      · exact absurd (ea.trans eb.symm) hne
      · subst ea; exact Or.inl (h.1 b hb')
    · rcases List.mem_cons.mp hb with eb | hb'
      · subst eb; exact Or.inr (h.1 a ha')
      · exact pairwise_two h.2 ha' hb' hne

/-! ### Movement tables -/

theorem base_in_all (b : Base) : b ∈ Base.all := by cases b <;> decide

def odoriDirsOK (ms : List Movement) : Bool :=
  ms.all fun mv => match mv with
    | .odori _ d => Dir.all8.contains d
    | _ => true

theorem odori_dirs_table :
    Base.all.all fun b => odoriDirsOK (promotedMoves b) && odoriDirsOK (unpromotedMoves b) := by
  decide +kernel

/-- Every odori direction of every piece is one of the eight directions. -/
theorem odori_dir {q : Piece} {n : Nat} {d : Dir} (h : Movement.odori n d ∈ q.moves) : d ∈ Dir.all8 := by
  have hb := List.all_eq_true.mp odori_dirs_table q.base (base_in_all q.base)
  simp only [Bool.and_eq_true] at hb
  have key : odoriDirsOK q.moves = true := by
    unfold Piece.moves; split
    · exact hb.1
    · exact hb.2
  have := List.all_eq_true.mp key _ h
  simpa using this

theorem lionIgui_table :
    Base.all.all fun b => !(b == .KI || b == .DE) ||
      (!(promotedMoves b).contains .lionIgui && !(unpromotedMoves b).contains .lionIgui) := by
  decide +kernel

/-- A piece with a lion igui is not exempt from conversion (7.2). -/
theorem lionIgui_not_exempt {q : Piece} (h : Movement.lionIgui ∈ q.moves) : q.exemptKind = false := by
  have hb := List.all_eq_true.mp lionIgui_table q.base (base_in_all q.base)
  cases hx : q.exemptKind
  · rfl
  · exfalso
    simp only [Piece.exemptKind] at hx
    rw [hx] at hb
    simp only [Bool.not_true, Bool.false_or, Bool.and_eq_true, Bool.not_eq_true'] at hb
    unfold Piece.moves at h
    split at h
    · have := List.contains_iff_mem.mpr h; rw [hb.1] at this; cases this
    · have := List.contains_iff_mem.mpr h; rw [hb.2] at this; cases this

/-! ### The shape of a generated move -/

/-- The captured squares (without displacement) of a generated move are at
distance ≥ 1 from the start square, nearer than the final square, and listed
by strictly increasing distance, except for the lion igui of two adjacent
pieces both next to the lion, which 10.3 emits in the canonical order. -/
structure ShapeOK (p : Position) (q : Piece) (s : Nat) (m : Move) : Prop where
  pos : ∀ t ∈ m.caps, 0 < dist s t
  before : m.dst ≠ s → ∀ t ∈ m.caps, dist s t < dist s m.dst
  order : m.caps.Pairwise (fun a b => dist s a < dist s b) ∨
    ∃ a b, m.caps = [a, b] ∧ m.dst = s ∧ a ≠ b ∧ dist s a = 1 ∧ dist s b = 1 ∧
      pairEmitted p a b = true ∧ q.exemptKind = false

theorem shape_nil {p : Position} {q : Piece} {s : Nat} {m : Move} (h : m.caps = []) :
    ShapeOK p q s m :=
  ⟨by simp [h], by simp [h], Or.inl (by simp [h])⟩

theorem odoriMoves_shape {p : Position} {q : Piece} {s n : Nat} {d : Dir} {m : Move}
    (hd : d ∈ Dir.all8) (h : m ∈ odoriMoves p q s n d) : ShapeOK p q s m := by
  unfold odoriMoves at h
  split at h
  · simp at h
  · rename_i sqs hs
    dsimp only at h
    split at h
    · simp only [List.mem_map] at h
      obtain ⟨cs, hcs, rfl⟩ := h
      have hsq : sqs = (List.range n).filterMap (fun k => stepK q.color s d (k + 1)) ∧ sqs.length = n := by
        dsimp only [lineN] at hs
        split at hs
        · rename_i hl; cases hs; exact ⟨rfl, hl⟩
        · cases hs
      obtain ⟨hsq, hlen⟩ := hsq
      have hpw : sqs.Pairwise (fun a b => dist s a < dist s b) := hsq ▸ ray_pairwise hd
      have hpos : ∀ t ∈ sqs, 0 < dist s t := hsq ▸ ray_pos hd
      have hsub1 : cs.Sublist ((sqs.take (n - 1)).filter (capturable p q)) := sublistsOf_sublist hcs
      have hsub : cs.Sublist sqs := hsub1.trans (List.filter_sublist.trans (List.take_sublist _ _))
      refine ⟨fun t ht => hpos t (hsub.subset ht), ?_, Or.inl (hpw.sublist hsub)⟩
      intro _ t ht
      have ht' : t ∈ sqs.take (n - 1) := (List.mem_filter.mp (hsub1.subset ht)).1
      have hne : sqs ≠ [] := by rintro rfl; simp at ht'
      have htd : t ∈ sqs.dropLast := by rw [List.dropLast_eq_take, hlen]; exact ht'
      have hland : sqs.getLastD s = sqs.getLast hne := by
        rw [List.getLastD_eq_getLast?, List.getLast?_eq_some_getLast hne]; rfl
      rw [hland]
      rw [← List.dropLast_concat_getLast hne, List.pairwise_append] at hpw
      exact hpw.2.2 t htd _ (by simp)
    · simp at h

theorem dogIguiMoves_shape {p : Position} {q : Piece} {s : Nat} {m : Move}
    (h : m ∈ dogIguiMoves p q s) : ShapeOK p q s m := by
  simp only [dogIguiMoves, List.mem_flatMap, List.mem_map, List.mem_filter] at h
  obtain ⟨d, hd, cs, ⟨hcs, _⟩, rfl⟩ := h
  have hsub : cs.Sublist ((List.range 3).filterMap fun k => stepK q.color s d (k + 1)) :=
    (sublistsOf_sublist hcs).trans List.filter_sublist
  exact ⟨fun t ht => ray_pos hd t (hsub.subset ht), fun h => absurd rfl h,
    Or.inl ((ray_pairwise hd).sublist hsub)⟩

theorem lionIguiMoves_shape {p : Position} {q : Piece} {s : Nat} {m : Move}
    (hx : q.exemptKind = false) (h : m ∈ lionIguiMoves p q s) : ShapeOK p q s m := by
  simp only [lionIguiMoves, List.mem_append, List.mem_map, List.mem_filter, List.mem_flatMap] at h
  rcases h with ⟨t, ⟨ht, _⟩, rfl⟩ | ⟨a, ⟨ha, _⟩, b, ⟨hb, hbc⟩, rfl⟩
  · refine ⟨?_, fun h => absurd rfl h, Or.inl (by simp)⟩
    intro x hx'
    simp only [List.mem_singleton] at hx'
    subst hx'
    exact ne_dist_pos (lionSquares_ne ht)
  · simp only [Bool.and_eq_true, bne_iff_ne, ne_eq, Bool.or_eq_true] at hbc
    obtain ⟨⟨hbs, _⟩, hord⟩ := hbc
    have hda : dist s a = 1 := dist_neighbours ha
    have hab : b ≠ a := neighbours_ne hb
    have hdb : 0 < dist s b := ne_dist_pos hbs
    refine ⟨?_, fun h => absurd rfl h, ?_⟩
    · intro x hx'
      simp only [List.mem_cons, List.mem_nil_iff, or_false] at hx'
      rcases hx' with rfl | rfl
      · omega
      · exact hdb
    · by_cases e : dist s b = 1
      · right
        refine ⟨a, b, rfl, rfl, fun h => hab h.symm, hda, e, ?_, hx⟩
        rcases hord with h | h
        · exact absurd e h
        · exact h
      · left
        simp only [List.pairwise_cons, List.mem_cons, or_false, forall_eq,
          List.not_mem_nil, false_implies, implies_true, List.Pairwise.nil, and_true]
        omega

theorem componentMoves_shape {p : Position} {q : Piece} {s : Nat} {mv : Movement} {m : Move}
    (hmv : mv ∈ q.moves) (h : m ∈ componentMoves p q s mv) : ShapeOK p q s m := by
  cases mv with
  | step d =>
    apply shape_nil
    simp only [componentMoves, stepMoves] at h
    split at h
    · simp at h
    · split at h
      · simp only [List.mem_singleton] at h; subst h; rfl
      · simp at h
  | slide d =>
    apply shape_nil
    simp only [componentMoves, slideMoves, List.mem_map] at h
    obtain ⟨t, _, rfl⟩ := h; rfl
  | odori n d => exact odoriMoves_shape (odori_dir hmv) h
  | lionMove =>
    apply shape_nil
    simp only [componentMoves, lionMoveMoves, List.mem_map] at h
    obtain ⟨t, _, rfl⟩ := h; rfl
  | lionIgui => exact lionIguiMoves_shape (lionIgui_not_exempt hmv) h
  | dogMove =>
    apply shape_nil
    simp only [componentMoves, dogMoveMoves, List.mem_flatMap, List.mem_map] at h
    obtain ⟨d, _, t, _, rfl⟩ := h; rfl
  | dogIgui => exact dogIguiMoves_shape h
  | hook dg =>
    apply shape_nil
    simp only [componentMoves, hookMoves, List.mem_flatMap] at h
    obtain ⟨d, _, c, _, hm⟩ := h
    split at hm
    · simp only [List.mem_singleton] at hm; subst hm; rfl
    · simp only [List.mem_cons, List.mem_flatMap, List.mem_map] at hm
      rcases hm with rfl | ⟨d2, _, t, _, rfl⟩ <;> rfl
  | emperor =>
    apply shape_nil
    simp only [componentMoves, emperorCandidates, List.mem_map] at h
    obtain ⟨t, _, rfl⟩ := h; rfl

theorem pieceMoves_shape {p : Position} {s : Nat} {m : Move} (h : m ∈ pieceMoves p s) :
    ∃ q, p.at s = some q ∧ MoveOK p q s m ∧ ShapeOK p q s m := by
  obtain ⟨q, hq, mv, hmv, hm⟩ := mem_pieceMoves h
  exact ⟨q, hq, componentMoves_ok hm, componentMoves_shape hmv hm⟩

/-! ### The theorem -/

section
variable {o : Options} {p : Position} {q : Piece} {s : Nat} {m1 m2 : Move}

theorem mem_captured_of_caps {m : Move} {t : Nat} (h : t ∈ m.caps) : t ∈ capturedSquares p m := by
  unfold capturedSquares; exact List.mem_append_left _ h

theorem caps_of_captured {m : Move} {t : Nat} (h : t ∈ capturedSquares p m) (hd : t ≠ m.dst) :
    t ∈ m.caps := by
  unfold capturedSquares at h
  rcases List.mem_append.mp h with h | h
  · exact h
  · split at h
    · simp only [List.mem_singleton] at h; exact absurd h hd
    · simp at h

/-- Step A: the final square is the same. -/
theorem same_dst (hsize : p.board.size = 304) (hq : p.at s = some q)
    (ok1 : MoveOK p q s m1) (ok2 : MoveOK p q s m2) (hs : s < 304)
    (pt : ∀ t, (applyMove o p m1).at t = (applyMove o p m2).at t) : m1.dst = m2.dst := by
  have hq1 : p.at m1.src = some q := ok1.src ▸ hq
  have hq2 : p.at m2.src = some q := ok2.src ▸ hq
  have hd1 : m1.dst < 304 := by
    rcases ok1.dst_lt with h | h
    · rw [h]; exact hs
    · exact h
  apply Classical.byContradiction
  intro hne
  have e := pt m1.dst
  rw [applyMove_at hq1, applyMove_at hq2] at e
  simp only [hsize, hd1, ↓reduceIte, hne, ok2.src] at e
  by_cases h1 : m1.dst = s
  · simp only [h1, ↓reduceIte] at e; cases e
  · simp only [h1, ↓reduceIte] at e
    split at e
    · cases e
    · have hl := ok1.land (ok1.src ▸ h1 : m1.dst ≠ s)
      unfold canLand at hl
      rw [← e] at hl
      simp only [mayDisplace, mayCapture, newPiece_color, bne_self_eq_false, Bool.false_and] at hl
      cases hl

/-- Step B: the squares captured without displacement are the same set. -/
theorem caps_sub (hq : p.at s = some q) (ok1 : MoveOK p q s m1) (ok2 : MoveOK p q s m2)
    (sh1 : ShapeOK p q s m1) (hdst : m1.dst = m2.dst)
    (pt : ∀ t, (applyMove o p m1).at t = (applyMove o p m2).at t) : ∀ t ∈ m1.caps, t ∈ m2.caps := by
  have hq1 : p.at m1.src = some q := ok1.src ▸ hq
  have hq2 : p.at m2.src = some q := ok2.src ▸ hq
  intro t ht
  have hts : t ≠ s := dist_pos_ne (sh1.pos t ht)
  have htd : t ≠ m1.dst := by
    by_cases hd : m1.dst = s
    · rw [hd]; exact hts
    · have := sh1.before hd t ht
      intro e; rw [e] at this; omega
  have e := pt t
  rw [applyMove_at hq1, applyMove_at hq2] at e
  simp only [htd, ← hdst, ok1.src, ok2.src, hts, mem_captured_of_caps ht, ↓reduceIte] at e
  split at e
  · rename_i hc; exact caps_of_captured hc (hdst ▸ htd)
  · have hcap := ok1.caps_ok t ht
    unfold capturable at hcap
    rw [← e] at hcap
    cases hcap

/-- The board after a two-piece igui, at the start square. -/
theorem pair_newPiece (hx : q.exemptKind = false) {a b : Nat} {pa pb : Piece}
    (ha : p.at a = some pa) (hb : p.at b = some pb) (hspb : pb.spirit = true) :
    newPiece o q ⟨s, [a, b], s⟩ (capturedPieces p ⟨s, [a, b], s⟩) =
      { q with base := pb.base, prom := true } := by
  have hc : capturedPieces p ⟨s, [a, b], s⟩ = [pa, pb] := by
    simp [capturedPieces, capturedSquares, ha, hb]
  rw [hc]
  simp [newPiece, convertTo, hx, hspb]

/-- The two orders of a two-piece lion igui, both emitted, lead to different
positions (10.3: both are emitted only when one piece is of each spirit
group, and then the lion converts differently). -/
theorem two_orders (hsize : p.board.size = 304) (hq : p.at s = some q) (hx : q.exemptKind = false)
    (hs : s < 304) {a b : Nat} (hca : capturable p q a = true) (hcb : capturable p q b = true)
    (pe1 : pairEmitted p a b = true) (pe2 : pairEmitted p b a = true)
    (pt : (applyMove o p ⟨s, [a, b], s⟩).at s = (applyMove o p ⟨s, [b, a], s⟩).at s) : False := by
  cases hpa : p.at a with
  | none => simp [capturable, hpa] at hca
  | some pa =>
  cases hpb : p.at b with
  | none => simp [capturable, hpb] at hcb
  | some pb =>
  unfold pairEmitted at pe1 pe2
  rw [hpa, hpb] at pe1 pe2
  simp only [Option.bind_some, spiritBase] at pe1 pe2
  by_cases sa : pa.spirit = true <;> by_cases sb : pb.spirit = true <;>
    simp only [sa, sb, ↓reduceIte, Bool.false_eq_true] at pe1 pe2
  · have hq0 : p.at (Move.src ⟨s, [a, b], s⟩) = some q := hq
    have hq0' : p.at (Move.src ⟨s, [b, a], s⟩) = some q := hq
    rw [applyMove_at hq0, applyMove_at hq0'] at pt
    simp only [hsize, hs, ↓reduceIte] at pt
    rw [pair_newPiece hx hpa hpb sb, pair_newPiece hx hpb hpa sa] at pt
    simp only [Option.some.injEq, Piece.mk.injEq, true_and, and_true] at pt
    simp only [Bool.or_eq_true, bne_iff_ne, ne_eq, decide_eq_true_eq] at pe1 pe2
    rcases pe1 with h | h
    · exact h pt.symm
    · rcases pe2 with h' | h'
      · exact h' pt
      · omega
  all_goals simp only [decide_eq_true_eq] at pe1 pe2; omega

end

/-- **RULES.md v0.4, 10.3: two different moves of the same piece always lead
to different positions.** Stated for every generated move of the piece on s
(so in particular for its legal moves, `same_piece_legal`). -/
theorem same_piece_positions {o : Options} {p : Position} (hsize : p.board.size = 304) {s : Nat}
    {m1 m2 : Move} (h1 : m1 ∈ pieceMoves p s) (h2 : m2 ∈ pieceMoves p s)
    (e : applyMove o p m1 = applyMove o p m2) : m1 = m2 := by
  obtain ⟨q, hq, ok1, sh1⟩ := pieceMoves_shape h1
  obtain ⟨q', hq', ok2, sh2⟩ := pieceMoves_shape h2
  rw [hq] at hq'; cases hq'
  have hs : s < 304 := by
    apply Classical.byContradiction; intro hn
    rw [Position.at_out p s (by omega)] at hq; cases hq
  have pt : ∀ t, (applyMove o p m1).at t = (applyMove o p m2).at t := fun t => by rw [e]
  have hdst := same_dst hsize hq ok1 ok2 hs pt
  have pt' : ∀ t, (applyMove o p m2).at t = (applyMove o p m1).at t := fun t => (pt t).symm
  have hsub1 := caps_sub hq ok1 ok2 sh1 hdst pt
  have hsub2 := caps_sub hq ok2 ok1 sh2 hdst.symm pt'
  have hmem : ∀ x, x ∈ m1.caps ↔ x ∈ m2.caps := fun x => ⟨hsub1 x, hsub2 x⟩
  have hcaps : m1.caps = m2.caps := by
    rcases sh1.order with o1 | ⟨a, b, c1, d1, hab, da, db, pe1, hx⟩ <;>
      rcases sh2.order with o2 | ⟨a', b', c2, d2, hab', da', db', pe2, _⟩
    · exact eq_of_sorted (dist s) o1 o2 hmem
    · exfalso
      have ha : a' ∈ m1.caps := (hmem a').2 (by simp [c2])
      have hb : b' ∈ m1.caps := (hmem b').2 (by simp [c2])
      rcases pairwise_two o1 ha hb hab' with h | h <;> omega
    · exfalso
      have ha : a ∈ m2.caps := (hmem a).1 (by simp [c1])
      have hb : b ∈ m2.caps := (hmem b).1 (by simp [c1])
      rcases pairwise_two o2 ha hb hab with h | h <;> omega
    · rw [c1, c2]
      have ha' : a' ∈ [a, b] := c1 ▸ (hmem a').2 (by simp [c2])
      have hb' : b' ∈ [a, b] := c1 ▸ (hmem b').2 (by simp [c2])
      simp only [List.mem_cons, List.mem_nil_iff, or_false] at ha' hb'
      rcases ha' with ea | ea <;> rcases hb' with eb | eb
      · exact absurd (ea.trans eb.symm) hab'
      · rw [ea, eb]
      · -- the two orders [a, b] and [b, a] were both emitted
        exfalso
        rw [ea, eb] at pe2
        have m1e : m1 = ⟨s, [a, b], s⟩ := by
          rcases m1 with ⟨x, y, z⟩
          have := ok1.src
          simp only at this c1 d1
          simp only [Move.mk.injEq]; exact ⟨this, c1, d1⟩
        have m2e : m2 = ⟨s, [b, a], s⟩ := by
          rcases m2 with ⟨x, y, z⟩
          have := ok2.src
          simp only at this c2 d2
          rw [ea, eb] at c2
          simp only [Move.mk.injEq]; exact ⟨this, c2, d2⟩
        have hpt := pt s
        rw [m1e, m2e] at hpt
        exact two_orders hsize hq hx hs (ok1.caps_ok a (by simp [c1])) (ok1.caps_ok b (by simp [c1]))
          pe1 pe2 hpt
      · exact absurd (ea.trans eb.symm) hab'
  rcases m1 with ⟨x1, y1, z1⟩
  rcases m2 with ⟨x2, y2, z2⟩
  have e1 := ok1.src
  have e2 := ok2.src
  simp only at e1 e2 hdst hcaps
  simp only [Move.mk.injEq]
  exact ⟨e1.trans e2.symm, hcaps, hdst⟩

/-- The same for legal moves: two legal moves from the same square that lead
to the same position are the same move. -/
theorem same_piece_legal {o : Options} {p : Position} (hsize : p.board.size = 304) {m1 m2 : Move}
    (h1 : m1 ∈ legalMoves o p) (h2 : m2 ∈ legalMoves o p) (hsrc : m1.src = m2.src)
    (e : applyMove o p m1 = applyMove o p m2) : m1 = m2 := by
  obtain ⟨_, _, _, hm1, _⟩ := mem_legalMoves h1
  obtain ⟨_, _, _, hm2, _⟩ := mem_legalMoves h2
  rw [hsrc] at hm1
  exact same_piece_positions hsize hm1 hm2 e

end Maka
