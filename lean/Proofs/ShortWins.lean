/-
Target (g): section 11, "no side can win in fewer than three of its own
moves", and the three-move line.

Proved here:
* under `escape`, no move of plies 1-4 ends the game by escape, for any
  legal moves (`no_early_escape`): neither side can win by escape in fewer
  than three of its own moves;
* the line 9k9j 19f19g 10l4f 19g19h is legal and does not end the game;
  after it, the free king on 4f has exactly the 13 exits from the camp that
  section 11 lists, the 10 named ones win and the other 3 do not, because
  Gote can capture the free king there (both promotion settings:
  `line_escape_camp`, `line_escape_capture`); under `royal` the line is
  legal and no legal move after it ends the game (`line_royal`).

Not proved, tested: that no position of plies 1-4 is without a legal move
(the other way to win, 9.3), by exhaustive search in
results/short_wins.txt, all four option settings.

Memory. A kernel evaluation (`decide +kernel`) keeps every intermediate
term until the declaration is checked. One evaluation of `legalMoves` on a
full board costs about 2.5 GB, one "can capture" test about 1.4 GB. The
first version of this file evaluated hundreds of them in four theorems and
needed more than 40 GB. The checks are therefore split into one small
theorem per fact, and membership in `legalMoves` is checked through the
moving piece only (`moveOK`, `legal_of_moveOK`).
-/
import Proofs.Invariants
import Proofs.Notation

namespace Maka

/-! ### Legal moves through the moving piece -/

/-- A cheap sufficient test for `m ∈ legalMoves o p`: the start square holds
a non-emperor of the side to move and the move is one of its moves. -/
def moveOK (p : Position) (m : Move) : Bool :=
  decide (m.src < 304) &&
  match p.at m.src with
  | some q => q.color == p.stm && !q.emperor && (pieceMoves p m.src).contains m
  | none => false

theorem legal_of_moveOK {o : Options} {p : Position} {m : Move} (h : moveOK p m = true) :
    m ∈ legalMoves o p := by
  unfold moveOK at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨hs, h⟩ := h
  split at h
  · rename_i q hq
    simp only [Bool.and_eq_true, beq_iff_eq, Bool.not_eq_true', List.contains_iff_mem] at h
    obtain ⟨⟨hc, he⟩, hm⟩ := h
    unfold legalMoves nonEmperorMoves
    rw [List.mem_append, List.mem_flatMap]
    left
    refine ⟨m.src, ?_, hm⟩
    simp only [ownSquares, List.mem_filter, allSquares, List.mem_range, hq]
    simp [hs, hc, he]
  · cases h

/-- A legal move from s is a move of the piece on s. -/
theorem legal_from {o : Options} {p : Position} {m : Move} {s : Nat} (h : m ∈ legalMoves o p)
    (hs : m.src = s) : m ∈ pieceMoves p s := by
  obtain ⟨_, _, _, hm, _⟩ := mem_legalMoves h
  exact hs ▸ hm

/-! ### Plies 1-4: no deciding piece reaches its enemy camp in time -/

def noDeciderInCamp (o : Options) (p : Position) (c : Color) : Bool :=
  allSquares.all fun s => match p.at s with
    | some r => !(r.color == c && r.deciding o && inCamp c s)
    | none => true

/-- No move of a deciding piece of side c ends inside c's enemy camp. -/
def decidersStayOut (o : Options) (p : Position) (c : Color) : Bool :=
  allSquares.all fun s => match p.at s with
    | some r => !(r.color == c && r.deciding o) || (pieceMoves p s).all fun m => !inCamp c m.dst
    | none => true

theorem noDecider_spec {o : Options} {p : Position} {c : Color} (hs : p.board.size = 304)
    (h : noDeciderInCamp o p c = true) {s : Nat} {r : Piece} (hr : p.at s = some r) (hc : r.color = c)
    (hd : r.deciding o = true) : inCamp c s = false := by
  have hlt : s < 304 := by
    apply Classical.byContradiction; intro hn
    rw [Position.at_out p s (by omega)] at hr; cases hr
  unfold noDeciderInCamp at h
  have := List.all_eq_true.mp h s (by simp [allSquares, hlt])
  rw [hr] at this
  simpa [hc, hd] using this

theorem stayOut_spec {o : Options} {p : Position} {c : Color} (hs : p.board.size = 304)
    (h : decidersStayOut o p c = true) {m : Move} {r : Piece} (hr : p.at m.src = some r)
    (hc : r.color = c) (hd : r.deciding o = true) (hm : m ∈ pieceMoves p m.src) :
    inCamp c m.dst = false := by
  have hlt : m.src < 304 := by
    apply Classical.byContradiction; intro hn
    rw [Position.at_out p m.src (by omega)] at hr; cases hr
  unfold decidersStayOut at h
  have := List.all_eq_true.mp h m.src (by simp [allSquares, hlt])
  rw [hr] at this
  simp only [hc, hd, beq_self_eq_true, Bool.and_self, Bool.not_true, Bool.false_or,
    List.all_eq_true] at this
  simpa using this m hm

/-- The moving piece is deciding after the move only if it was deciding
before (conversion and promotion set the promoted flag). -/
theorem newPiece_deciding {o : Options} {q : Piece} {m : Move} {cs : List Piece}
    (h : (newPiece o q m cs).deciding o = true) : newPiece o q m cs = q := by
  rcases newPiece_cases o q m cs with e | ⟨e, _⟩ | ⟨b, _, e⟩
  · exact e
  · rw [e] at h; simp [Piece.deciding] at h
  · rw [e] at h; simp [Piece.deciding] at h

/-- A move keeps "no deciding piece of c in c's enemy camp" if the mover
is of the other side, or if it does not take a deciding piece into the camp. -/
theorem noDecider_move {o : Options} {p : Position} {m : Move} {q : Piece} {c : Color}
    (hs : p.board.size = 304) (hq : p.at m.src = some q)
    (hmv : q.color = c → q.deciding o = true → inCamp c m.dst = false)
    (h : noDeciderInCamp o p c = true) : noDeciderInCamp o (applyMove o p m) c = true := by
  unfold noDeciderInCamp
  rw [List.all_eq_true]
  intro s _
  split
  · rename_i r hr
    rcases applyMove_pieces hq hr with ⟨_, _, hr'⟩ | ⟨hsd, rfl⟩
    · by_cases hc : r.color = c
      · by_cases hd : r.deciding o = true
        · simp [noDecider_spec hs h hr' hc hd]
        · simp [hd]
      · simp [hc]
    · by_cases hc : (newPiece o q m (capturedPieces p m)).color = c
      · by_cases hd : (newPiece o q m (capturedPieces p m)).deciding o = true
        · have e := newPiece_deciding hd
          rw [e] at hc hd
          subst hsd
          simp [hmv hc hd]
        · simp [hd]
      · simp [hc]
  · rfl

theorem noDecider_other {o : Options} {p : Position} {m : Move} {q : Piece} {c : Color}
    (hs : p.board.size = 304) (hq : p.at m.src = some q) (hqc : q.color ≠ c)
    (h : noDeciderInCamp o p c = true) : noDeciderInCamp o (applyMove o p m) c = true :=
  noDecider_move hs hq (fun e => absurd e hqc) h

theorem noDecider_stayOut {o : Options} {p : Position} {m : Move} {c : Color}
    (hs : p.board.size = 304) (hm : m ∈ legalMoves o p) (hst : decidersStayOut o p c = true)
    (h : noDeciderInCamp o p c = true) : noDeciderInCamp o (applyMove o p m) c = true := by
  obtain ⟨q, hq, _, hpm, _⟩ := mem_legalMoves hm
  exact noDecider_move hs hq (fun hc hd => stayOut_spec hs hst hq hc hd hpm) h

/-- Under `escape`, a move ends the game only if the moving piece is a
deciding piece inside its enemy camp. -/
theorem escape_none {o : Options} (ho : o.win = .escape) {p : Position} {m : Move} {q : Piece}
    (hs : p.board.size = 304) (hq : p.at m.src = some q) (h : noDeciderInCamp o p q.color = true) :
    (playMove o p m).result = none := by
  simp only [playMove, resultAfter, hq, ho]
  unfold escapes
  by_cases hd : q.deciding o = true
  · simp [noDecider_spec hs h hq rfl hd]
  · simp [hd]

def escCamp : Options := { win := .escape, prom := .camp }
def escCapture : Options := { win := .escape, prom := .capture }

/-- The 79 legal moves of the initial position, in the generator's order. -/
def startMoves : List Move := [
  ⟨176, [], 157⟩, ⟨176, [], 177⟩, ⟨176, [], 175⟩, ⟨184, [], 165⟩, ⟨184, [], 185⟩, ⟨184, [], 183⟩, ⟨190, [], 171⟩, ⟨191, [], 172⟩,
  ⟨192, [], 173⟩, ⟨193, [], 174⟩, ⟨194, [], 175⟩, ⟨196, [], 177⟩, ⟨197, [], 178⟩, ⟨198, [], 179⟩, ⟨199, [], 180⟩, ⟨200, [], 181⟩,
  ⟨201, [], 182⟩, ⟨202, [], 183⟩, ⟨204, [], 185⟩, ⟨205, [], 186⟩, ⟨206, [], 187⟩, ⟨207, [], 188⟩, ⟨208, [], 189⟩, ⟨215, [], 233⟩,
  ⟨215, [], 251⟩, ⟨215, [], 269⟩, ⟨221, [], 241⟩, ⟨221, [], 261⟩, ⟨221, [], 281⟩, ⟨228, [], 229⟩, ⟨236, [], 179⟩, ⟨236, [], 233⟩,
  ⟨237, [], 180⟩, ⟨237, [], 183⟩, ⟨237, [], 177⟩, ⟨238, [], 178⟩, ⟨239, [], 185⟩, ⟨239, [], 179⟩, ⟨246, [], 245⟩, ⟨248, [], 229⟩,
  ⟨250, [], 231⟩, ⟨250, [], 269⟩, ⟨250, [], 251⟩, ⟨250, [], 249⟩, ⟨252, [], 233⟩, ⟨252, [], 253⟩, ⟨252, [], 251⟩, ⟨254, [], 253⟩,
  ⟨257, [], 259⟩, ⟨258, [], 259⟩, ⟨260, [], 241⟩, ⟨260, [], 261⟩, ⟨260, [], 259⟩, ⟨262, [], 243⟩, ⟨262, [], 281⟩, ⟨262, [], 263⟩,
  ⟨262, [], 261⟩, ⟨264, [], 245⟩, ⟨266, [], 247⟩, ⟨272, [], 253⟩, ⟨273, [], 253⟩, ⟨277, [], 259⟩, ⟨278, [], 279⟩, ⟨280, [], 261⟩,
  ⟨280, [], 281⟩, ⟨280, [], 279⟩, ⟨284, [], 265⟩, ⟨286, [], 267⟩, ⟨287, [], 269⟩, ⟨287, [], 267⟩, ⟨289, [], 271⟩, ⟨289, [], 269⟩,
  ⟨290, [], 271⟩, ⟨298, [], 279⟩, ⟨299, [], 281⟩, ⟨299, [], 279⟩, ⟨301, [], 283⟩, ⟨301, [], 281⟩, ⟨302, [], 283⟩]

set_option maxHeartbeats 0

theorem startMoves_ec : legalMoves escCamp startPos = startMoves := by decide +kernel
theorem startMoves_ex : legalMoves escCapture startPos = startMoves := by decide +kernel

/-- At the start no deciding piece is in its enemy camp, and no Sente
deciding piece can enter it. -/
def startFacts (o : Options) : Bool :=
  noDeciderInCamp o startPos .sente && noDeciderInCamp o startPos .gote &&
  decidersStayOut o startPos .sente

theorem startFacts_ec : startFacts escCamp = true := by decide +kernel
theorem startFacts_ex : startFacts escCapture = true := by decide +kernel

/-- After the first move m, no Gote deciding piece can enter its enemy camp. -/
def ply1Fact (o : Options) (m : Move) : Bool := decidersStayOut o (applyMove o startPos m) .gote

-- One theorem per first move (about 1 GB of kernel memory each).
theorem p1_ec_0 : ply1Fact escCamp ⟨176, [], 157⟩ = true := by decide +kernel
theorem p1_ec_1 : ply1Fact escCamp ⟨176, [], 177⟩ = true := by decide +kernel
theorem p1_ec_2 : ply1Fact escCamp ⟨176, [], 175⟩ = true := by decide +kernel
theorem p1_ec_3 : ply1Fact escCamp ⟨184, [], 165⟩ = true := by decide +kernel
theorem p1_ec_4 : ply1Fact escCamp ⟨184, [], 185⟩ = true := by decide +kernel
theorem p1_ec_5 : ply1Fact escCamp ⟨184, [], 183⟩ = true := by decide +kernel
theorem p1_ec_6 : ply1Fact escCamp ⟨190, [], 171⟩ = true := by decide +kernel
theorem p1_ec_7 : ply1Fact escCamp ⟨191, [], 172⟩ = true := by decide +kernel
theorem p1_ec_8 : ply1Fact escCamp ⟨192, [], 173⟩ = true := by decide +kernel
theorem p1_ec_9 : ply1Fact escCamp ⟨193, [], 174⟩ = true := by decide +kernel
theorem p1_ec_10 : ply1Fact escCamp ⟨194, [], 175⟩ = true := by decide +kernel
theorem p1_ec_11 : ply1Fact escCamp ⟨196, [], 177⟩ = true := by decide +kernel
theorem p1_ec_12 : ply1Fact escCamp ⟨197, [], 178⟩ = true := by decide +kernel
theorem p1_ec_13 : ply1Fact escCamp ⟨198, [], 179⟩ = true := by decide +kernel
theorem p1_ec_14 : ply1Fact escCamp ⟨199, [], 180⟩ = true := by decide +kernel
theorem p1_ec_15 : ply1Fact escCamp ⟨200, [], 181⟩ = true := by decide +kernel
theorem p1_ec_16 : ply1Fact escCamp ⟨201, [], 182⟩ = true := by decide +kernel
theorem p1_ec_17 : ply1Fact escCamp ⟨202, [], 183⟩ = true := by decide +kernel
theorem p1_ec_18 : ply1Fact escCamp ⟨204, [], 185⟩ = true := by decide +kernel
theorem p1_ec_19 : ply1Fact escCamp ⟨205, [], 186⟩ = true := by decide +kernel
theorem p1_ec_20 : ply1Fact escCamp ⟨206, [], 187⟩ = true := by decide +kernel
theorem p1_ec_21 : ply1Fact escCamp ⟨207, [], 188⟩ = true := by decide +kernel
theorem p1_ec_22 : ply1Fact escCamp ⟨208, [], 189⟩ = true := by decide +kernel
theorem p1_ec_23 : ply1Fact escCamp ⟨215, [], 233⟩ = true := by decide +kernel
theorem p1_ec_24 : ply1Fact escCamp ⟨215, [], 251⟩ = true := by decide +kernel
theorem p1_ec_25 : ply1Fact escCamp ⟨215, [], 269⟩ = true := by decide +kernel
theorem p1_ec_26 : ply1Fact escCamp ⟨221, [], 241⟩ = true := by decide +kernel
theorem p1_ec_27 : ply1Fact escCamp ⟨221, [], 261⟩ = true := by decide +kernel
theorem p1_ec_28 : ply1Fact escCamp ⟨221, [], 281⟩ = true := by decide +kernel
theorem p1_ec_29 : ply1Fact escCamp ⟨228, [], 229⟩ = true := by decide +kernel
theorem p1_ec_30 : ply1Fact escCamp ⟨236, [], 179⟩ = true := by decide +kernel
theorem p1_ec_31 : ply1Fact escCamp ⟨236, [], 233⟩ = true := by decide +kernel
theorem p1_ec_32 : ply1Fact escCamp ⟨237, [], 180⟩ = true := by decide +kernel
theorem p1_ec_33 : ply1Fact escCamp ⟨237, [], 183⟩ = true := by decide +kernel
theorem p1_ec_34 : ply1Fact escCamp ⟨237, [], 177⟩ = true := by decide +kernel
theorem p1_ec_35 : ply1Fact escCamp ⟨238, [], 178⟩ = true := by decide +kernel
theorem p1_ec_36 : ply1Fact escCamp ⟨239, [], 185⟩ = true := by decide +kernel
theorem p1_ec_37 : ply1Fact escCamp ⟨239, [], 179⟩ = true := by decide +kernel
theorem p1_ec_38 : ply1Fact escCamp ⟨246, [], 245⟩ = true := by decide +kernel
theorem p1_ec_39 : ply1Fact escCamp ⟨248, [], 229⟩ = true := by decide +kernel
theorem p1_ec_40 : ply1Fact escCamp ⟨250, [], 231⟩ = true := by decide +kernel
theorem p1_ec_41 : ply1Fact escCamp ⟨250, [], 269⟩ = true := by decide +kernel
theorem p1_ec_42 : ply1Fact escCamp ⟨250, [], 251⟩ = true := by decide +kernel
theorem p1_ec_43 : ply1Fact escCamp ⟨250, [], 249⟩ = true := by decide +kernel
theorem p1_ec_44 : ply1Fact escCamp ⟨252, [], 233⟩ = true := by decide +kernel
theorem p1_ec_45 : ply1Fact escCamp ⟨252, [], 253⟩ = true := by decide +kernel
theorem p1_ec_46 : ply1Fact escCamp ⟨252, [], 251⟩ = true := by decide +kernel
theorem p1_ec_47 : ply1Fact escCamp ⟨254, [], 253⟩ = true := by decide +kernel
theorem p1_ec_48 : ply1Fact escCamp ⟨257, [], 259⟩ = true := by decide +kernel
theorem p1_ec_49 : ply1Fact escCamp ⟨258, [], 259⟩ = true := by decide +kernel
theorem p1_ec_50 : ply1Fact escCamp ⟨260, [], 241⟩ = true := by decide +kernel
theorem p1_ec_51 : ply1Fact escCamp ⟨260, [], 261⟩ = true := by decide +kernel
theorem p1_ec_52 : ply1Fact escCamp ⟨260, [], 259⟩ = true := by decide +kernel
theorem p1_ec_53 : ply1Fact escCamp ⟨262, [], 243⟩ = true := by decide +kernel
theorem p1_ec_54 : ply1Fact escCamp ⟨262, [], 281⟩ = true := by decide +kernel
theorem p1_ec_55 : ply1Fact escCamp ⟨262, [], 263⟩ = true := by decide +kernel
theorem p1_ec_56 : ply1Fact escCamp ⟨262, [], 261⟩ = true := by decide +kernel
theorem p1_ec_57 : ply1Fact escCamp ⟨264, [], 245⟩ = true := by decide +kernel
theorem p1_ec_58 : ply1Fact escCamp ⟨266, [], 247⟩ = true := by decide +kernel
theorem p1_ec_59 : ply1Fact escCamp ⟨272, [], 253⟩ = true := by decide +kernel
theorem p1_ec_60 : ply1Fact escCamp ⟨273, [], 253⟩ = true := by decide +kernel
theorem p1_ec_61 : ply1Fact escCamp ⟨277, [], 259⟩ = true := by decide +kernel
theorem p1_ec_62 : ply1Fact escCamp ⟨278, [], 279⟩ = true := by decide +kernel
theorem p1_ec_63 : ply1Fact escCamp ⟨280, [], 261⟩ = true := by decide +kernel
theorem p1_ec_64 : ply1Fact escCamp ⟨280, [], 281⟩ = true := by decide +kernel
theorem p1_ec_65 : ply1Fact escCamp ⟨280, [], 279⟩ = true := by decide +kernel
theorem p1_ec_66 : ply1Fact escCamp ⟨284, [], 265⟩ = true := by decide +kernel
theorem p1_ec_67 : ply1Fact escCamp ⟨286, [], 267⟩ = true := by decide +kernel
theorem p1_ec_68 : ply1Fact escCamp ⟨287, [], 269⟩ = true := by decide +kernel
theorem p1_ec_69 : ply1Fact escCamp ⟨287, [], 267⟩ = true := by decide +kernel
theorem p1_ec_70 : ply1Fact escCamp ⟨289, [], 271⟩ = true := by decide +kernel
theorem p1_ec_71 : ply1Fact escCamp ⟨289, [], 269⟩ = true := by decide +kernel
theorem p1_ec_72 : ply1Fact escCamp ⟨290, [], 271⟩ = true := by decide +kernel
theorem p1_ec_73 : ply1Fact escCamp ⟨298, [], 279⟩ = true := by decide +kernel
theorem p1_ec_74 : ply1Fact escCamp ⟨299, [], 281⟩ = true := by decide +kernel
theorem p1_ec_75 : ply1Fact escCamp ⟨299, [], 279⟩ = true := by decide +kernel
theorem p1_ec_76 : ply1Fact escCamp ⟨301, [], 283⟩ = true := by decide +kernel
theorem p1_ec_77 : ply1Fact escCamp ⟨301, [], 281⟩ = true := by decide +kernel
theorem p1_ec_78 : ply1Fact escCamp ⟨302, [], 283⟩ = true := by decide +kernel

theorem p1_ex_0 : ply1Fact escCapture ⟨176, [], 157⟩ = true := by decide +kernel
theorem p1_ex_1 : ply1Fact escCapture ⟨176, [], 177⟩ = true := by decide +kernel
theorem p1_ex_2 : ply1Fact escCapture ⟨176, [], 175⟩ = true := by decide +kernel
theorem p1_ex_3 : ply1Fact escCapture ⟨184, [], 165⟩ = true := by decide +kernel
theorem p1_ex_4 : ply1Fact escCapture ⟨184, [], 185⟩ = true := by decide +kernel
theorem p1_ex_5 : ply1Fact escCapture ⟨184, [], 183⟩ = true := by decide +kernel
theorem p1_ex_6 : ply1Fact escCapture ⟨190, [], 171⟩ = true := by decide +kernel
theorem p1_ex_7 : ply1Fact escCapture ⟨191, [], 172⟩ = true := by decide +kernel
theorem p1_ex_8 : ply1Fact escCapture ⟨192, [], 173⟩ = true := by decide +kernel
theorem p1_ex_9 : ply1Fact escCapture ⟨193, [], 174⟩ = true := by decide +kernel
theorem p1_ex_10 : ply1Fact escCapture ⟨194, [], 175⟩ = true := by decide +kernel
theorem p1_ex_11 : ply1Fact escCapture ⟨196, [], 177⟩ = true := by decide +kernel
theorem p1_ex_12 : ply1Fact escCapture ⟨197, [], 178⟩ = true := by decide +kernel
theorem p1_ex_13 : ply1Fact escCapture ⟨198, [], 179⟩ = true := by decide +kernel
theorem p1_ex_14 : ply1Fact escCapture ⟨199, [], 180⟩ = true := by decide +kernel
theorem p1_ex_15 : ply1Fact escCapture ⟨200, [], 181⟩ = true := by decide +kernel
theorem p1_ex_16 : ply1Fact escCapture ⟨201, [], 182⟩ = true := by decide +kernel
theorem p1_ex_17 : ply1Fact escCapture ⟨202, [], 183⟩ = true := by decide +kernel
theorem p1_ex_18 : ply1Fact escCapture ⟨204, [], 185⟩ = true := by decide +kernel
theorem p1_ex_19 : ply1Fact escCapture ⟨205, [], 186⟩ = true := by decide +kernel
theorem p1_ex_20 : ply1Fact escCapture ⟨206, [], 187⟩ = true := by decide +kernel
theorem p1_ex_21 : ply1Fact escCapture ⟨207, [], 188⟩ = true := by decide +kernel
theorem p1_ex_22 : ply1Fact escCapture ⟨208, [], 189⟩ = true := by decide +kernel
theorem p1_ex_23 : ply1Fact escCapture ⟨215, [], 233⟩ = true := by decide +kernel
theorem p1_ex_24 : ply1Fact escCapture ⟨215, [], 251⟩ = true := by decide +kernel
theorem p1_ex_25 : ply1Fact escCapture ⟨215, [], 269⟩ = true := by decide +kernel
theorem p1_ex_26 : ply1Fact escCapture ⟨221, [], 241⟩ = true := by decide +kernel
theorem p1_ex_27 : ply1Fact escCapture ⟨221, [], 261⟩ = true := by decide +kernel
theorem p1_ex_28 : ply1Fact escCapture ⟨221, [], 281⟩ = true := by decide +kernel
theorem p1_ex_29 : ply1Fact escCapture ⟨228, [], 229⟩ = true := by decide +kernel
theorem p1_ex_30 : ply1Fact escCapture ⟨236, [], 179⟩ = true := by decide +kernel
theorem p1_ex_31 : ply1Fact escCapture ⟨236, [], 233⟩ = true := by decide +kernel
theorem p1_ex_32 : ply1Fact escCapture ⟨237, [], 180⟩ = true := by decide +kernel
theorem p1_ex_33 : ply1Fact escCapture ⟨237, [], 183⟩ = true := by decide +kernel
theorem p1_ex_34 : ply1Fact escCapture ⟨237, [], 177⟩ = true := by decide +kernel
theorem p1_ex_35 : ply1Fact escCapture ⟨238, [], 178⟩ = true := by decide +kernel
theorem p1_ex_36 : ply1Fact escCapture ⟨239, [], 185⟩ = true := by decide +kernel
theorem p1_ex_37 : ply1Fact escCapture ⟨239, [], 179⟩ = true := by decide +kernel
theorem p1_ex_38 : ply1Fact escCapture ⟨246, [], 245⟩ = true := by decide +kernel
theorem p1_ex_39 : ply1Fact escCapture ⟨248, [], 229⟩ = true := by decide +kernel
theorem p1_ex_40 : ply1Fact escCapture ⟨250, [], 231⟩ = true := by decide +kernel
theorem p1_ex_41 : ply1Fact escCapture ⟨250, [], 269⟩ = true := by decide +kernel
theorem p1_ex_42 : ply1Fact escCapture ⟨250, [], 251⟩ = true := by decide +kernel
theorem p1_ex_43 : ply1Fact escCapture ⟨250, [], 249⟩ = true := by decide +kernel
theorem p1_ex_44 : ply1Fact escCapture ⟨252, [], 233⟩ = true := by decide +kernel
theorem p1_ex_45 : ply1Fact escCapture ⟨252, [], 253⟩ = true := by decide +kernel
theorem p1_ex_46 : ply1Fact escCapture ⟨252, [], 251⟩ = true := by decide +kernel
theorem p1_ex_47 : ply1Fact escCapture ⟨254, [], 253⟩ = true := by decide +kernel
theorem p1_ex_48 : ply1Fact escCapture ⟨257, [], 259⟩ = true := by decide +kernel
theorem p1_ex_49 : ply1Fact escCapture ⟨258, [], 259⟩ = true := by decide +kernel
theorem p1_ex_50 : ply1Fact escCapture ⟨260, [], 241⟩ = true := by decide +kernel
theorem p1_ex_51 : ply1Fact escCapture ⟨260, [], 261⟩ = true := by decide +kernel
theorem p1_ex_52 : ply1Fact escCapture ⟨260, [], 259⟩ = true := by decide +kernel
theorem p1_ex_53 : ply1Fact escCapture ⟨262, [], 243⟩ = true := by decide +kernel
theorem p1_ex_54 : ply1Fact escCapture ⟨262, [], 281⟩ = true := by decide +kernel
theorem p1_ex_55 : ply1Fact escCapture ⟨262, [], 263⟩ = true := by decide +kernel
theorem p1_ex_56 : ply1Fact escCapture ⟨262, [], 261⟩ = true := by decide +kernel
theorem p1_ex_57 : ply1Fact escCapture ⟨264, [], 245⟩ = true := by decide +kernel
theorem p1_ex_58 : ply1Fact escCapture ⟨266, [], 247⟩ = true := by decide +kernel
theorem p1_ex_59 : ply1Fact escCapture ⟨272, [], 253⟩ = true := by decide +kernel
theorem p1_ex_60 : ply1Fact escCapture ⟨273, [], 253⟩ = true := by decide +kernel
theorem p1_ex_61 : ply1Fact escCapture ⟨277, [], 259⟩ = true := by decide +kernel
theorem p1_ex_62 : ply1Fact escCapture ⟨278, [], 279⟩ = true := by decide +kernel
theorem p1_ex_63 : ply1Fact escCapture ⟨280, [], 261⟩ = true := by decide +kernel
theorem p1_ex_64 : ply1Fact escCapture ⟨280, [], 281⟩ = true := by decide +kernel
theorem p1_ex_65 : ply1Fact escCapture ⟨280, [], 279⟩ = true := by decide +kernel
theorem p1_ex_66 : ply1Fact escCapture ⟨284, [], 265⟩ = true := by decide +kernel
theorem p1_ex_67 : ply1Fact escCapture ⟨286, [], 267⟩ = true := by decide +kernel
theorem p1_ex_68 : ply1Fact escCapture ⟨287, [], 269⟩ = true := by decide +kernel
theorem p1_ex_69 : ply1Fact escCapture ⟨287, [], 267⟩ = true := by decide +kernel
theorem p1_ex_70 : ply1Fact escCapture ⟨289, [], 271⟩ = true := by decide +kernel
theorem p1_ex_71 : ply1Fact escCapture ⟨289, [], 269⟩ = true := by decide +kernel
theorem p1_ex_72 : ply1Fact escCapture ⟨290, [], 271⟩ = true := by decide +kernel
theorem p1_ex_73 : ply1Fact escCapture ⟨298, [], 279⟩ = true := by decide +kernel
theorem p1_ex_74 : ply1Fact escCapture ⟨299, [], 281⟩ = true := by decide +kernel
theorem p1_ex_75 : ply1Fact escCapture ⟨299, [], 279⟩ = true := by decide +kernel
theorem p1_ex_76 : ply1Fact escCapture ⟨301, [], 283⟩ = true := by decide +kernel
theorem p1_ex_77 : ply1Fact escCapture ⟨301, [], 281⟩ = true := by decide +kernel
theorem p1_ex_78 : ply1Fact escCapture ⟨302, [], 283⟩ = true := by decide +kernel

theorem ply1_ec : startMoves.all (ply1Fact escCamp) = true := by
  simp only [startMoves, List.all_cons, List.all_nil, Bool.and_true,
    p1_ec_0, p1_ec_1, p1_ec_2, p1_ec_3, p1_ec_4, p1_ec_5, p1_ec_6, p1_ec_7, p1_ec_8, p1_ec_9, p1_ec_10, p1_ec_11, p1_ec_12, p1_ec_13, p1_ec_14, p1_ec_15, p1_ec_16, p1_ec_17, p1_ec_18, p1_ec_19, p1_ec_20, p1_ec_21, p1_ec_22, p1_ec_23, p1_ec_24, p1_ec_25, p1_ec_26, p1_ec_27, p1_ec_28, p1_ec_29, p1_ec_30, p1_ec_31, p1_ec_32, p1_ec_33, p1_ec_34, p1_ec_35, p1_ec_36, p1_ec_37, p1_ec_38, p1_ec_39, p1_ec_40, p1_ec_41, p1_ec_42, p1_ec_43, p1_ec_44, p1_ec_45, p1_ec_46, p1_ec_47, p1_ec_48, p1_ec_49, p1_ec_50, p1_ec_51, p1_ec_52, p1_ec_53, p1_ec_54, p1_ec_55, p1_ec_56, p1_ec_57, p1_ec_58, p1_ec_59, p1_ec_60, p1_ec_61, p1_ec_62, p1_ec_63, p1_ec_64, p1_ec_65, p1_ec_66, p1_ec_67, p1_ec_68, p1_ec_69, p1_ec_70, p1_ec_71, p1_ec_72, p1_ec_73, p1_ec_74, p1_ec_75, p1_ec_76, p1_ec_77, p1_ec_78]

theorem ply1_ex : startMoves.all (ply1Fact escCapture) = true := by
  simp only [startMoves, List.all_cons, List.all_nil, Bool.and_true,
    p1_ex_0, p1_ex_1, p1_ex_2, p1_ex_3, p1_ex_4, p1_ex_5, p1_ex_6, p1_ex_7, p1_ex_8, p1_ex_9, p1_ex_10, p1_ex_11, p1_ex_12, p1_ex_13, p1_ex_14, p1_ex_15, p1_ex_16, p1_ex_17, p1_ex_18, p1_ex_19, p1_ex_20, p1_ex_21, p1_ex_22, p1_ex_23, p1_ex_24, p1_ex_25, p1_ex_26, p1_ex_27, p1_ex_28, p1_ex_29, p1_ex_30, p1_ex_31, p1_ex_32, p1_ex_33, p1_ex_34, p1_ex_35, p1_ex_36, p1_ex_37, p1_ex_38, p1_ex_39, p1_ex_40, p1_ex_41, p1_ex_42, p1_ex_43, p1_ex_44, p1_ex_45, p1_ex_46, p1_ex_47, p1_ex_48, p1_ex_49, p1_ex_50, p1_ex_51, p1_ex_52, p1_ex_53, p1_ex_54, p1_ex_55, p1_ex_56, p1_ex_57, p1_ex_58, p1_ex_59, p1_ex_60, p1_ex_61, p1_ex_62, p1_ex_63, p1_ex_64, p1_ex_65, p1_ex_66, p1_ex_67, p1_ex_68, p1_ex_69, p1_ex_70, p1_ex_71, p1_ex_72, p1_ex_73, p1_ex_74, p1_ex_75, p1_ex_76, p1_ex_77, p1_ex_78]

theorem ply_facts {o : Options} (ho : o.win = .escape) :
    startFacts o = true ∧ ∀ m ∈ legalMoves o startPos, ply1Fact o m = true := by
  rcases o with ⟨w, pr⟩
  simp only at ho; subst ho
  cases pr
  · refine ⟨startFacts_ec, fun m hm => ?_⟩
    rw [show ({ win := .escape, prom := .camp } : Options) = escCamp from rfl, startMoves_ec] at hm
    exact List.all_eq_true.mp ply1_ec m hm
  · refine ⟨startFacts_ex, fun m hm => ?_⟩
    rw [show ({ win := .escape, prom := .capture } : Options) = escCapture from rfl, startMoves_ex] at hm
    exact List.all_eq_true.mp ply1_ex m hm

/-- Under `escape`, no move of plies 1, 2, 3 or 4 ends the game: no side
wins by escape in fewer than three of its own moves. -/
theorem no_early_escape {o : Options} (ho : o.win = .escape) {m1 m2 m3 m4 : Move}
    (h1 : m1 ∈ legalMoves o startPos)
    (h2 : m2 ∈ legalMoves o (applyMove o startPos m1))
    (h3 : m3 ∈ legalMoves o (applyMove o (applyMove o startPos m1) m2))
    (h4 : m4 ∈ legalMoves o (applyMove o (applyMove o (applyMove o startPos m1) m2) m3)) :
    (playMove o startPos m1).result = none ∧
    (playMove o (applyMove o startPos m1) m2).result = none ∧
    (playMove o (applyMove o (applyMove o startPos m1) m2) m3).result = none ∧
    (playMove o (applyMove o (applyMove o (applyMove o startPos m1) m2) m3) m4).result = none := by
  obtain ⟨hf, hall⟩ := ply_facts ho
  simp only [startFacts, Bool.and_eq_true] at hf
  obtain ⟨⟨hs0, hg0⟩, hst0⟩ := hf
  have sz0 := startPos_size
  have sz1 : (applyMove o startPos m1).board.size = 304 := by rw [applyMove_size]; exact sz0
  have sz2 : (applyMove o (applyMove o startPos m1) m2).board.size = 304 := by
    rw [applyMove_size]; exact sz1
  have sz3 : (applyMove o (applyMove o (applyMove o startPos m1) m2) m3).board.size = 304 := by
    rw [applyMove_size]; exact sz2
  obtain ⟨q1, hq1, hc1, _, _⟩ := mem_legalMoves h1
  obtain ⟨q2, hq2, hc2, _, _⟩ := mem_legalMoves h2
  obtain ⟨q3, hq3, hc3, _, _⟩ := mem_legalMoves h3
  obtain ⟨q4, hq4, hc4, _, _⟩ := mem_legalMoves h4
  have st0 : startPos.stm = .sente := by decide +kernel
  have st1 : (applyMove o startPos m1).stm = .gote := by rw [applyMove_stm hq1, hc1, st0]; rfl
  have st2 : (applyMove o (applyMove o startPos m1) m2).stm = .sente := by
    rw [applyMove_stm hq2, hc2, st1]; rfl
  have st3 : (applyMove o (applyMove o (applyMove o startPos m1) m2) m3).stm = .gote := by
    rw [applyMove_stm hq3, hc3, st2]; rfl
  rw [st0] at hc1; rw [st1] at hc2; rw [st2] at hc3; rw [st3] at hc4
  -- Sente: no deciding piece in camp before plies 1 and 3
  have s1 := noDecider_stayOut sz0 h1 hst0 hs0
  have s2 := noDecider_other sz1 hq2 (by rw [hc2]; decide) s1
  -- Gote: none before ply 2, and none before ply 4
  have g1 := noDecider_other sz0 hq1 (by rw [hc1]; decide) hg0
  have g2 := noDecider_stayOut sz1 h2 (hall m1 h1) g1
  have g3 := noDecider_other sz2 hq3 (by rw [hc3]; decide) g2
  exact ⟨escape_none ho sz0 hq1 (hc1 ▸ hs0), escape_none ho sz1 hq2 (hc2 ▸ g1),
    escape_none ho sz2 hq3 (hc3 ▸ s2), escape_none ho sz3 hq4 (hc4 ▸ g3)⟩

/-! ### The line of section 11 -/

def mv (cs : List Char) : Move := (parseMoveChars cs).getD ⟨0, [], 0⟩

/-- Plays moves that must be legal and must not end the game. -/
def playLine (o : Options) : Position → List Move → Option Position
  | p, [] => some p
  | p, m :: ms =>
    if (legalMoves o p).contains m && (playMove o p m).result.isNone then playLine o (applyMove o p m) ms
    else none

/-- The same with the cheap legality test. -/
def playLineC (o : Options) : Position → List Move → Option Position
  | p, [] => some p
  | p, m :: ms =>
    if moveOK p m && (playMove o p m).result.isNone then playLineC o (applyMove o p m) ms
    else none

theorem playLineC_spec {o : Options} :
    ∀ {p p' : Position} {ms : List Move}, playLineC o p ms = some p' → playLine o p ms = some p'
  | p, p', [], h => by simpa [playLineC, playLine] using h
  | p, p', m :: ms, h => by
    unfold playLineC at h
    unfold playLine
    split at h
    · rename_i hc
      simp only [Bool.and_eq_true] at hc
      have hl : (legalMoves o p).contains m = true :=
        List.contains_iff_mem.mpr (legal_of_moveOK hc.1)
      have hc' : ((legalMoves o p).contains m && (playMove o p m).result.isNone) = true := by
        rw [hl, hc.2]; rfl
      simp only [hc', ↓reduceIte]
      exact playLineC_spec h
    · cases h

def lineMoves : List Move := [mv (chars! "9k9j"), mv (chars! "19f19g"), mv (chars! "10l4f"), mv (chars! "19g19h")]

/-- The position after the line (the start position if the line fails). -/
def lineEnd (o : Options) : Position := (playLineC o startPos lineMoves).getD startPos

def winningExits : List (List Char) :=
  [chars! "4f4g", chars! "4f4h", chars! "4f4i", chars! "4f4j", chars! "4f7i", chars! "4f8j",
   chars! "4f9k", chars! "4f10l", chars! "4f2h", chars! "4f1i"]

def otherExits : List (List Char) := [chars! "4f5g", chars! "4f6h", chars! "4f3g"]

def sq4f : Nat := (mv (chars! "4f4g")).src

/-- The moves of the piece on 4f that end outside Sente's enemy camp. -/
def exitsFrom (p : Position) : List (List Char) :=
  ((pieceMoves p sq4f).filter fun m => !inCamp .sente m.dst).map Move.bodyChars

/-- The line is legal, ends nothing, and the free king on 4f has exactly 13 exits. -/
def lineOK (o : Options) : Bool :=
  (playLineC o startPos lineMoves).isSome &&
  (exitsFrom (lineEnd o)).length == 13 &&
  (winningExits ++ otherExits).all (exitsFrom (lineEnd o)).contains &&
  (exitsFrom (lineEnd o)).all (winningExits ++ otherExits).contains

/-- A listed exit is legal and wins at once. -/
def exitWins (o : Options) (e : List Char) : Bool :=
  moveOK (lineEnd o) (mv e) && (playMove o (lineEnd o) (mv e)).result == some .senteWins

/-- A listed exit is legal, does not end the game, and Gote can capture the
free king on its destination. -/
def exitFails (o : Options) (e : List Char) : Bool :=
  moveOK (lineEnd o) (mv e) && (playMove o (lineEnd o) (mv e)).result == none &&
  canCapture o (applyMove o (lineEnd o) (mv e)) (mv e).dst

theorem lineOK_camp : lineOK escCamp = true := by decide +kernel
theorem lineOK_capture : lineOK escCapture = true := by decide +kernel

-- One theorem per exit and setting, to keep each kernel evaluation small.
theorem w1 : exitWins escCamp (chars! "4f4g") = true := by decide +kernel
theorem w2 : exitWins escCamp (chars! "4f4h") = true := by decide +kernel
theorem w3 : exitWins escCamp (chars! "4f4i") = true := by decide +kernel
theorem w4 : exitWins escCamp (chars! "4f4j") = true := by decide +kernel
theorem w5 : exitWins escCamp (chars! "4f7i") = true := by decide +kernel
theorem w6 : exitWins escCamp (chars! "4f8j") = true := by decide +kernel
theorem w7 : exitWins escCamp (chars! "4f9k") = true := by decide +kernel
theorem w8 : exitWins escCamp (chars! "4f10l") = true := by decide +kernel
theorem w9 : exitWins escCamp (chars! "4f2h") = true := by decide +kernel
theorem w10 : exitWins escCamp (chars! "4f1i") = true := by decide +kernel
theorem f1 : exitFails escCamp (chars! "4f5g") = true := by decide +kernel
theorem f2 : exitFails escCamp (chars! "4f6h") = true := by decide +kernel
theorem f3 : exitFails escCamp (chars! "4f3g") = true := by decide +kernel
theorem x1 : exitWins escCapture (chars! "4f4g") = true := by decide +kernel
theorem x2 : exitWins escCapture (chars! "4f4h") = true := by decide +kernel
theorem x3 : exitWins escCapture (chars! "4f4i") = true := by decide +kernel
theorem x4 : exitWins escCapture (chars! "4f4j") = true := by decide +kernel
theorem x5 : exitWins escCapture (chars! "4f7i") = true := by decide +kernel
theorem x6 : exitWins escCapture (chars! "4f8j") = true := by decide +kernel
theorem x7 : exitWins escCapture (chars! "4f9k") = true := by decide +kernel
theorem x8 : exitWins escCapture (chars! "4f10l") = true := by decide +kernel
theorem x9 : exitWins escCapture (chars! "4f2h") = true := by decide +kernel
theorem x10 : exitWins escCapture (chars! "4f1i") = true := by decide +kernel
theorem y1 : exitFails escCapture (chars! "4f5g") = true := by decide +kernel
theorem y2 : exitFails escCapture (chars! "4f6h") = true := by decide +kernel
theorem y3 : exitFails escCapture (chars! "4f3g") = true := by decide +kernel

/-- What the checks mean, for one setting. -/
theorem line_meaning {o : Options} (hl : lineOK o = true)
    (hw : winningExits.all (exitWins o) = true) (hf : otherExits.all (exitFails o) = true) :
    ∃ p, playLine o startPos lineMoves = some p ∧
      (∀ e ∈ winningExits, mv e ∈ legalMoves o p ∧ (playMove o p (mv e)).result = some .senteWins) ∧
      (∀ e ∈ otherExits, mv e ∈ legalMoves o p ∧ (playMove o p (mv e)).result = none ∧
        canCapture o (applyMove o p (mv e)) (mv e).dst = true) ∧
      (∀ m ∈ legalMoves o p, m.src = sq4f → inCamp .sente m.dst = false →
        m.bodyChars ∈ winningExits ++ otherExits) := by
  simp only [lineOK, Bool.and_eq_true, beq_iff_eq] at hl
  obtain ⟨⟨⟨hs, _⟩, _⟩, hsub⟩ := hl
  obtain ⟨p, hp⟩ := Option.isSome_iff_exists.mp hs
  have he : lineEnd o = p := by simp [lineEnd, hp]
  refine ⟨p, playLineC_spec hp, ?_, ?_, ?_⟩
  · intro e he'
    have := List.all_eq_true.mp hw e he'
    simp only [exitWins, Bool.and_eq_true, beq_iff_eq] at this
    rw [he] at this
    exact ⟨legal_of_moveOK this.1, this.2⟩
  · intro e he'
    have := List.all_eq_true.mp hf e he'
    simp only [exitFails, Bool.and_eq_true, beq_iff_eq] at this
    rw [he] at this
    exact ⟨legal_of_moveOK this.1.1, this.1.2, this.2⟩
  · intro m hm hsrc hout
    have hx : m.bodyChars ∈ exitsFrom p := by
      simp only [exitsFrom, List.mem_map, List.mem_filter]
      exact ⟨m, ⟨legal_from hm hsrc, by simp [hout]⟩, rfl⟩
    rw [he] at hsub
    exact List.contains_iff_mem.mp (List.all_eq_true.mp hsub _ hx)

/-- 11: the three-move win under `escape`, `camp`. -/
theorem line_escape_camp :
    ∃ p, playLine escCamp startPos lineMoves = some p ∧
      (∀ e ∈ winningExits, mv e ∈ legalMoves escCamp p ∧ (playMove escCamp p (mv e)).result = some .senteWins) ∧
      (∀ e ∈ otherExits, mv e ∈ legalMoves escCamp p ∧ (playMove escCamp p (mv e)).result = none ∧
        canCapture escCamp (applyMove escCamp p (mv e)) (mv e).dst = true) ∧
      (∀ m ∈ legalMoves escCamp p, m.src = sq4f → inCamp .sente m.dst = false →
        m.bodyChars ∈ winningExits ++ otherExits) :=
  line_meaning lineOK_camp
    (by simp only [winningExits, List.all_cons, List.all_nil, w1, w2, w3, w4, w5, w6, w7, w8, w9, w10, Bool.and_self])
    (by simp only [otherExits, List.all_cons, List.all_nil, f1, f2, f3, Bool.and_self])

/-- 11: the three-move win under `escape`, `capture`. -/
theorem line_escape_capture :
    ∃ p, playLine escCapture startPos lineMoves = some p ∧
      (∀ e ∈ winningExits, mv e ∈ legalMoves escCapture p ∧ (playMove escCapture p (mv e)).result = some .senteWins) ∧
      (∀ e ∈ otherExits, mv e ∈ legalMoves escCapture p ∧ (playMove escCapture p (mv e)).result = none ∧
        canCapture escCapture (applyMove escCapture p (mv e)) (mv e).dst = true) ∧
      (∀ m ∈ legalMoves escCapture p, m.src = sq4f → inCamp .sente m.dst = false →
        m.bodyChars ∈ winningExits ++ otherExits) :=
  line_meaning lineOK_capture
    (by simp only [winningExits, List.all_cons, List.all_nil, x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, Bool.and_self])
    (by simp only [otherExits, List.all_cons, List.all_nil, y1, y2, y3, Bool.and_self])

/-! ### The line under `royal`

The result of a move under `royal` counts the royal pieces on the whole
board (`outcomeAfter`), which is costly in the kernel for every legal move.
Instead the kernel checks that no legal move after the line touches either
king, and `royals_pos` turns that into "both sides keep a royal piece". -/

theorem royals_pos {p : Position} {c : Color} {s : Nat} {r : Piece} (hs : s < 304)
    (h : p.at s = some r) (hc : r.color = c) (hr : r.royal = true) : p.royals c ≠ 0 := by
  unfold Position.royals
  intro h0
  have := List.countP_eq_zero.mp h0 s (by simp [allSquares, hs])
  simp [h, hc, hr] at this

theorem outcome_none {p : Position} {c : Color} (h1 : p.royals c ≠ 0) (h2 : p.royals c.opp ≠ 0) :
    outcomeAfter p c = none := by
  simp [outcomeAfter, h1, h2]

def kingG : Nat := 9
def kingS : Nat := 294
def kingOf (c : Color) : Piece := { color := c, base := .KI }

/-- A move that neither starts, ends nor captures on `s` leaves `s` as it was. -/
theorem applyMove_untouched {o : Options} {p : Position} {m : Move} {s : Nat}
    (h1 : s ≠ m.dst) (h2 : s ≠ m.src) (h3 : s ∉ capturedSquares p m) :
    (applyMove o p m).at s = p.at s := by
  cases hq : p.at m.src with
  | none => simp [applyMove, hq]
  | some q => rw [applyMove_at hq]; simp [h1, h2, h3]

def untouched (p : Position) (m : Move) (s : Nat) : Bool :=
  s != m.dst && s != m.src && !(capturedSquares p m).contains s

def royalLineCheck (o : Options) : Bool :=
  (playLineC o startPos lineMoves).isSome &&
  (lineEnd o).at kingG == some (kingOf .gote) && (lineEnd o).at kingS == some (kingOf .sente) &&
  (lineEnd o).stm == .sente &&
  (legalMoves o (lineEnd o)).all fun m => untouched (lineEnd o) m kingG && untouched (lineEnd o) m kingS

theorem royal_camp : royalLineCheck { win := .royal, prom := .camp } = true := by decide +kernel
theorem royal_capture : royalLineCheck { win := .royal, prom := .capture } = true := by decide +kernel

/-- Under `royal` the line is legal and no legal move after it ends the game. -/
theorem line_royal {o : Options} (ho : o.win = .royal) :
    ∃ p, playLine o startPos lineMoves = some p ∧ ∀ m ∈ legalMoves o p, (playMove o p m).result = none := by
  have h : royalLineCheck o = true := by
    rcases o with ⟨w, pr⟩
    simp only at ho; subst ho
    cases pr
    · exact royal_camp
    · exact royal_capture
  simp only [royalLineCheck, Bool.and_eq_true, List.all_eq_true, beq_iff_eq] at h
  obtain ⟨⟨⟨⟨hs, hg⟩, hk⟩, hstm⟩, hall⟩ := h
  obtain ⟨p, hp⟩ := Option.isSome_iff_exists.mp hs
  have he : lineEnd o = p := by simp [lineEnd, hp]
  rw [he] at hg hk hstm hall
  refine ⟨p, playLineC_spec hp, fun m hm => ?_⟩
  obtain ⟨q, hq, hc, _, _⟩ := mem_legalMoves hm
  have hu := hall m hm
  simp only [untouched, Bool.and_eq_true, bne_iff_ne, ne_eq, Bool.not_eq_true'] at hu
  have nm : ∀ {l : List Nat} {a : Nat}, l.contains a = false → a ∉ l := fun h hm => by
    rw [List.contains_iff_mem.mpr hm] at h; cases h
  obtain ⟨⟨⟨g1, g2⟩, g3⟩, ⟨⟨s1, s2⟩, s3⟩⟩ := hu
  have eg := applyMove_untouched (o := o) g1 g2 (nm g3)
  have es := applyMove_untouched (o := o) s1 s2 (nm s3)
  rw [hg] at eg; rw [hk] at es
  have hcs : q.color = .sente := hc.trans hstm
  simp only [playMove, resultAfter, hq, ho]
  rw [hcs]
  exact outcome_none (royals_pos (by decide) es rfl rfl) (royals_pos (by decide) eg rfl rfl)

end Maka
