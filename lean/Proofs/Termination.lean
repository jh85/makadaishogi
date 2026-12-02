/-
Target (j): every game terminates. A game played by legal moves from any
set-up position with a 304-square board has at most 3·|U| + 1 positions,
where U is a fixed finite list of positions: 9.3 (the fourth occurrence of
a position ends the game) and the finiteness of the position space.
-/
import Proofs.Lemmas
import Proofs.Generators

namespace Maka

/-- Games played from a set-up position by legal moves while not over. -/
inductive Reachable (o : Options) : Game → Prop where
  | start (p : Position) : Reachable o { start := p }
  | play (g : Game) (m : Move) : Reachable o g → g.status o = none → m ∈ legalMoves o g.current →
      Reachable o (g.play o m)

theorem Game.history_play (o : Options) (g : Game) (m : Move) :
    (g.play o m).history = g.history ++ [(playMove o g.current m).pos] := by
  unfold Game.play
  dsimp only
  split
  · simp [Game.history]
  · split <;> simp [Game.history]

theorem Game.start_play (o : Options) (g : Game) (m : Move) : (g.play o m).start = g.start := by
  unfold Game.play
  dsimp only
  split
  · rfl
  · split <;> rfl

theorem Game.current_mem (g : Game) : g.current ∈ g.history := by
  unfold Game.current Game.history
  cases h : g.after.getLast? with
  | none => simp
  | some x => simp [List.mem_of_getLast? h]

theorem Game.result_of_status {o : Options} {g : Game} (h : g.status o = none) : g.result = none := by
  unfold Game.status at h
  split at h
  · cases h
  · assumption

theorem playMove_pos (o : Options) (p : Position) (m : Move) : (playMove o p m).pos = applyMove o p m := rfl

/-- Every position of a reachable game has a 304-square board if its start has. -/
theorem Reachable.sizes {o : Options} {g : Game} (h : Reachable o g) (hw : g.start.board.size = 304) :
    ∀ P ∈ g.history, P.board.size = 304 := by
  induction h with
  | start p => intro P hP; simp [Game.history] at hP; subst hP; exact hw
  | play g m _ _ _ ih =>
    rw [Game.start_play] at hw
    intro P hP
    rw [Game.history_play] at hP
    simp only [List.mem_append, List.mem_singleton] at hP
    rcases hP with hP | rfl
    · exact ih hw P hP
    · rw [playMove_pos, applyMove_size]; exact ih hw _ g.current_mem

/-! ### 9.3: no position occurs four times in a game that goes on -/

theorem Game.play_result_none {o : Options} {g : Game} {m : Move} (h : (g.play o m).result = none) :
    g.result = none ∧ (g.history ++ [(playMove o g.current m).pos]).count (playMove o g.current m).pos < 4 := by
  unfold Game.play at h
  dsimp only at h
  split at h
  · cases h
  · rename_i hr
    split at h
    · cases h
    · rename_i hocc
      refine ⟨h, ?_⟩
      have : ({ g with after := g.after ++ [(playMove o g.current m).pos] } : Game).history
        = g.history ++ [(playMove o g.current m).pos] := by simp [Game.history]
      rw [this] at hocc
      omega

theorem Reachable.count_le {o : Options} {g : Game} (h : Reachable o g) (hr : g.result = none) :
    ∀ P, g.history.count P ≤ 3 := by
  induction h with
  | start p => intro P; simp [Game.history, List.count_singleton]; split <;> omega
  | play g m _ _ _ ih =>
    obtain ⟨hg, hc⟩ := Game.play_result_none hr
    intro P
    rw [Game.history_play]
    by_cases e : P = (playMove o g.current m).pos
    · subst e; omega
    · rw [List.count_append]
      have := ih hg P
      simp [Ne.symm e]
      omega

/-! ### Pigeonhole -/

theorem length_le_mul {α : Type} [DecidableEq α] (U : List α) (k : Nat) :
    ∀ (l : List α), (∀ x ∈ l, x ∈ U) → (∀ x, l.count x ≤ k) → l.length ≤ k * U.length := by
  induction U with
  | nil => intro l hU _; cases l with
    | nil => simp
    | cons x _ => exact absurd (hU x (by simp)) (by simp)
  | cons u U ih =>
    intro l hU hc
    rw [List.length_eq_countP_add_countP (· == u)]
    have h1 : l.countP (· == u) ≤ k := hc u
    have h2 : l.countP (fun a => ¬(a == u) = true) ≤ k * U.length := by
      rw [List.countP_eq_length_filter]
      apply ih
      · intro x hx
        rw [List.mem_filter] at hx
        have := hU x hx.1
        simp only [List.mem_cons] at this
        rcases this with e | e
        · subst e; simp at hx
        · exact e
      · intro x
        exact Nat.le_trans (List.Sublist.count_le _ (List.filter_sublist)) (hc x)
    simp only [List.length_cons, Nat.mul_succ]
    omega

/-! ### A finite list containing every position with a 304-square board -/

def allPieces : List Piece :=
  [Color.sente, .gote].flatMap fun c => Base.all.flatMap fun b => [false, true].map fun pr => ⟨c, b, pr⟩

theorem base_mem_all (b : Base) : b ∈ Base.all := by cases b <;> decide

theorem mem_allPieces (q : Piece) : q ∈ allPieces := by
  rcases q with ⟨c, b, pr⟩
  simp only [allPieces, List.mem_flatMap, List.mem_map]
  exact ⟨c, by cases c <;> simp, b, base_mem_all b, pr, by cases pr <;> simp, rfl⟩

def pieceOpts : List (Option Piece) := none :: allPieces.map some

def vecs : Nat → List (List (Option Piece))
  | 0 => [[]]
  | n + 1 => (vecs n).flatMap fun v => pieceOpts.map (· :: v)

/-- All positions with a 304-square board. Never evaluated; only its length matters. -/
def allPositions : List Position :=
  (vecs 304).flatMap fun v => [Color.sente, Color.gote].map fun c => ({ board := ⟨v⟩, stm := c } : Position)

theorem mem_vecs : ∀ (n : Nat) (v : List (Option Piece)), v.length = n → v ∈ vecs n := by
  intro n
  induction n with
  | zero => intro v hv; cases v with
    | nil => simp [vecs]
    | cons _ _ => simp at hv
  | succ n ih =>
    intro v hv
    cases v with
    | nil => simp at hv
    | cons x v =>
      simp only [vecs, List.mem_flatMap, List.mem_map]
      refine ⟨v, ih v (by simpa using hv), x, ?_, rfl⟩
      cases x with
      | none => simp [pieceOpts]
      | some q => simp [pieceOpts, mem_allPieces]

theorem mem_allPositions {P : Position} (hs : P.board.size = 304) : P ∈ allPositions := by
  simp only [allPositions, List.mem_flatMap, List.mem_map]
  exact ⟨P.board.toList, mem_vecs _ _ (by simpa using hs), P.stm, by cases P.stm <;> simp, rfl⟩

/-- Target (j). Every game played by legal moves from a set-up position with
a 304-square board (every position the SFEN parser accepts) has at most
`3 * allPositions.length + 1` positions, so at most `3 * allPositions.length`
moves: no infinite game. -/
theorem game_terminates {o : Options} {g : Game} (h : Reachable o g) (hw : g.start.board.size = 304) :
    g.history.length ≤ 3 * allPositions.length + 1 := by
  have hU : ∀ (g : Game), Reachable o g → g.start.board.size = 304 → g.result = none →
      g.history.length ≤ 3 * allPositions.length := fun g h hw hr =>
    length_le_mul allPositions 3 g.history (fun P hP => mem_allPositions (h.sizes hw P hP)) (h.count_le hr)
  cases h with
  | start p => simp [Game.history]
  | play g0 m h0 hs hm =>
    rw [Game.history_play, List.length_append]
    rw [Game.start_play] at hw
    have := hU g0 h0 hw (Game.result_of_status hs)
    simp only [List.length_singleton]
    omega

/-- Every position the SFEN parser accepts has a 304-square board, so
`game_terminates` applies to every set-up position. -/
theorem boardOfRanks_size (rs : List (List (Option Piece))) : (boardOfRanks rs).size = 304 := by
  simp [boardOfRanks]

theorem parseBoard_size {o : Options} {cs : List Char} {b : Array (Option Piece)}
    (h : parseBoard o cs = .ok b) : b.size = 304 := by
  unfold parseBoard at h
  simp only [bind, Except.bind, pure, Except.pure, throw, throwThe, MonadExceptOf.throw] at h
  split at h
  · cases h
  · split at h
    · cases h
    · rename_i rs _
      split at h
      · cases h
      · cases h; exact boardOfRanks_size rs

theorem parseSfen_size {o : Options} {cs : List Char} {p : Position}
    (h : parseSfenChars o cs = .ok p) : p.board.size = 304 := by
  unfold parseSfenChars at h
  simp only [bind, Except.bind, pure, Except.pure, throw, throwThe, MonadExceptOf.throw] at h
  repeat' split at h
  all_goals (try (cases h; done))
  all_goals (cases h; exact parseBoard_size (by assumption))

theorem game_terminates_sfen {o : Options} {cs : List Char} {p : Position} (hp : parseSfenChars o cs = .ok p)
    {g : Game} (h : Reachable o g) (hs : g.start = p) : g.history.length ≤ 3 * allPositions.length + 1 :=
  game_terminates h (hs ▸ parseSfen_size hp)

end Maka
