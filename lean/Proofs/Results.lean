/-
Targets (a), (b) and (e).

(a) Resolution is total and deterministic: `applyMove`/`playMove` are total
functions (no `partial`, no `sorry`), so every move has exactly one
resolution. The theorems here say what it is: the board after a move is
fixed by the set (not the order) of captured squares and the new piece;
the side to move alternates; the size of the board is kept.

(b) The status of a game is `none` (ongoing) or one of `senteWins`,
`goteWins`, `draw`, by its type. Where two end conditions coincide the
model's order decides (9.3 states none: FINDINGS.md); the theorems below
state that order, and that under `royal` the no-royal rule of 9.2 fires
only in a set-up position, never after a move.

(e) "Can capture" (9.4) is well defined: `canCapture` is defined without
recursion, the emperor's safety test uses only non-emperor captures (the
exception of 9.4), and `canCapture` agrees with "has a legal move that
captures the piece".
-/
import Proofs.Termination

namespace Maka

/-! ### (a) -/

/-- The board after a move depends on the captured squares only as a set. -/
theorem board_by_set {o : Options} {p : Position} {m m' : Move} {q : Piece}
    (hq : p.at m.src = some q) (hq' : p.at m'.src = some q)
    (hs : m.src = m'.src) (hd : m.dst = m'.dst)
    (hc : ∀ t, t ∈ capturedSquares p m ↔ t ∈ capturedSquares p m')
    (hn : newPiece o q m (capturedPieces p m) = newPiece o q m' (capturedPieces p m')) :
    ∀ t, (applyMove o p m).at t = (applyMove o p m').at t := by
  intro t
  rw [applyMove_at hq, applyMove_at hq', hs, hd, hn]
  by_cases h : t ∈ capturedSquares p m
  · have := (hc t).mp h; simp [h, this]
  · have : t ∉ capturedSquares p m' := fun e => h ((hc t).mpr e); simp [h, this]

/-- The side to move alternates, and the board keeps its size. -/
theorem resolution_shape {o : Options} {p : Position} {m : Move} (h : m ∈ legalMoves o p) :
    (applyMove o p m).stm = p.stm.opp ∧ (applyMove o p m).board.size = p.board.size := by
  obtain ⟨q, hq, hc, _⟩ := mem_legalMoves h
  exact ⟨by rw [applyMove_stm hq, hc], applyMove_size o p m⟩

/-- The moving piece stands on the final square after the move, with its
colour; its start square is empty unless it is an igui. -/
theorem resolution_mover {o : Options} {p : Position} {m : Move} (hs : p.board.size = 304)
    (h : m ∈ legalMoves o p) :
    ∃ q, p.at m.src = some q ∧ (applyMove o p m).at m.dst = some (newPiece o q m (capturedPieces p m)) ∧
      (newPiece o q m (capturedPieces p m)).color = q.color ∧
      (m.dst ≠ m.src → (applyMove o p m).at m.src = none) := by
  obtain ⟨q, hq, _, _, _⟩ := mem_legalMoves h
  obtain ⟨_, hd, _⟩ := legal_onBoard hs h
  refine ⟨q, hq, ?_, newPiece_color _ _ _ _, fun hne => ?_⟩
  · rw [applyMove_at hq]; simp [hs, hd]
  · rw [applyMove_at hq]; simp [Ne.symm hne]

/-! ### (b) -/

theorem Game.current_play (o : Options) (g : Game) (m : Move) :
    (g.play o m).current = (playMove o g.current m).pos := by
  unfold Game.play Game.current
  dsimp only
  split
  · simp
  · split <;> simp

/-- A move that ends the game by 9.1 or 9.2 ends it with that result, even
when it also makes a fourth occurrence (the order chosen for 9.3). -/
theorem play_win_first {o : Options} {g : Game} {m : Move} {r : Result}
    (h : (playMove o g.current m).result = some r) : (g.play o m).result = some (r, reasonOf o) := by
  unfold Game.play
  dsimp only
  rw [h]

theorem play_result_none' {o : Options} {g : Game} {m : Move} (h : (g.play o m).result = none) :
    (playMove o g.current m).result = none := by
  unfold Game.play at h
  dsimp only at h
  split at h
  · cases h
  · assumption

/-- A game that has ended stays ended: no legal move is offered. -/
theorem legal_after_end {o : Options} {g : Game} (h : (g.status o).isSome = true) : g.legal o = [] := by
  simp [Game.legal, h]

/-- Repetition is decided at the move, so it never coincides with "no legal
move": a game ended by repetition reports repetition. -/
theorem status_result {o : Options} {g : Game} {r : Result × String} (h : g.result = some r) :
    g.status o = some r := by
  simp [Game.status, h]

/-- Under `royal`, the no-royal rule (9.2, last bullet) never fires after a
move: every move that leaves a side without a royal piece ends the game by
its own result. So the rule matters only for a set-up position, where it is
checked before "no legal move" (FINDINGS.md). -/
theorem royal_static_only_setup {o : Options} (ho : o.win = .royal) {g : Game} (h : Reachable o g)
    (hr : g.result = none) (hne : g.after ≠ []) : staticResult o g.current = none := by
  cases h with
  | start p => exact absurd rfl hne
  | play g0 m _ _ hm =>
    have hpl := play_result_none' hr
    rw [Game.current_play]
    obtain ⟨q, hq, hc, _⟩ := mem_legalMoves hm
    simp only [playMove, resultAfter, hq, ho] at hpl
    simp only [staticResult, ho, playMove, applyMove_stm hq, Color.opp_opp]
    simp [hpl]

/-! ### (e) -/

theorem any_filter {α : Type} (l : List α) (p q : α → Bool) : (l.filter p).any q = l.any (fun a => p a && q a) := by
  induction l with
  | nil => rfl
  | cons a l ih =>
    simp only [List.filter_cons, List.any_cons]
    split <;> simp_all

/-- 9.4: `canCapture` is "has a legal move in which the piece on d is captured". -/
theorem canCapture_eq (o : Options) (p : Position) (d : Nat) :
    canCapture o p d = (legalMoves o p).any fun m => (capturedSquares p m).contains d := by
  unfold canCapture legalMoves emperorMoves canCaptureNE
  rw [List.any_append, any_filter, any_filter]
  congr 1
  apply congrArg
  funext m
  exact Bool.and_comm _ _

/-- 7.3 / 9.4: the emperor's safety test looks only at the opponent's moves
by pieces other than emperors, so the definition is not circular. -/
theorem emperorSafe_def (o : Options) (p : Position) (m : Move) :
    emperorSafe o p m = !(nonEmperorMoves (applyMove o p m)).any fun m' =>
      (capturedSquares (applyMove o p m) m').contains m.dst := rfl

end Maka
