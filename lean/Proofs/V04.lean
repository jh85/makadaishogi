/-
Counterexamples to two explanatory sentences of RULES.md v0.4
(FINDINGS.md F30 and F31), checked by evaluation.
-/
import Proofs.Generators
import Maka.Checks

namespace Maka

/-! ### An emperor's move that fails 7.3 is not legal

Evaluating `legalMoves` here would run the 7.3 test (a move, then a scan
for captures) for each of the emperor's ~300 moves: more than 20 GB in the
kernel. Instead, the one move is shown to be an emperor's and to fail the
test, and this lemma turns that into non-membership (2.3 GB). -/

/-- A legal move of an emperor passes the 7.3 test. -/
theorem emperorSafe_of_legal {o : Options} {p : Position} {m : Move} {q : Piece}
    (hq : p.at m.src = some q) (he : q.emperor = true) (h : m ∈ legalMoves o p) :
    emperorSafe o p m = true := by
  unfold legalMoves at h
  rw [List.mem_append] at h
  rcases h with h | h
  · unfold nonEmperorMoves at h
    rw [List.mem_flatMap] at h
    obtain ⟨s, hs, hm⟩ := h
    obtain ⟨q', hq', _, he'⟩ := mem_ownSquares hs
    obtain ⟨q'', hq'', ok⟩ := pieceMoves_ok hm
    have := ok.src; subst this
    rw [hq] at hq'; cases hq'
    rw [he] at he'; cases he'
  · unfold emperorMoves at h
    rw [List.mem_filter] at h
    exact h.2

/-- An emperor's move that fails the 7.3 test is not legal. -/
theorem not_legal_of_unsafe {o : Options} {p : Position} {m : Move}
    (he : (p.at m.src).map Piece.emperor = some true) (hu : emperorSafe o p m = false) :
    (legalMoves o p).contains m = false := by
  cases hc : (legalMoves o p).contains m
  · rfl
  · cases hq : p.at m.src with
    | none => rw [hq] at he; cases he
    | some q =>
      rw [hq] at he
      have := emperorSafe_of_legal hq (by simpa using he) (List.contains_iff_mem.mp hc)
      rw [hu] at this; cases this

/-! ### F30: 7.3, the emperor's departure opens a line -/

/-- Sente emperor on 10i, Gote rook on 10k, Gote dark spirit on 10h, Gote deva on 10g. -/
def empSpiritPos : Position :=
  match parseSfenChars {} (chars! "19/19/19/19/19/19/9dv9/9ds9/9+KI9/19/9ro9/19/19/19/19/19 b - 1") with
  | .ok p => p
  | .error _ => default

/-- The dark spirit on 10h is protected (9.4) … -/
theorem f30_protected : protects {} empSpiritPos .gote (mkSq 9 7) = true := by decide +kernel

/-- … by the deva only: without it, 10h is not protected (the rook's file is
closed by the emperor). -/
theorem f30_by_spirit_only :
    protects {} (empSpiritPos.set (mkSq 9 6) none) .gote (mkSq 9 7) = false := by decide +kernel

/-- Yet the emperor may not capture it, although it would become a Buddhist
spirit (7.3 says "Such a capture is therefore legal"): after the move the
rook captures on 10h through the square the emperor left. The piece on 10i
is the emperor; the capture is one of its moves … -/
theorem f30_emperor : (empSpiritPos.at (mkSq 9 8)).map Piece.emperor = some true := by decide +kernel

theorem f30_is_move : (pieceMoves empSpiritPos (mkSq 9 8)).contains ⟨mkSq 9 8, [], mkSq 9 7⟩ = true := by
  decide +kernel

/-- … that fails the 7.3 test … -/
theorem f30_unsafe : emperorSafe {} empSpiritPos ⟨mkSq 9 8, [], mkSq 9 7⟩ = false := by decide +kernel

/-- … and is therefore not legal. -/
theorem f30_capture_illegal : (legalMoves {} empSpiritPos).contains ⟨mkSq 9 8, [], mkSq 9 7⟩ = false :=
  not_legal_of_unsafe (o := {}) (p := empSpiritPos) (m := ⟨mkSq 9 8, [], mkSq 9 7⟩) f30_emperor f30_unsafe

/-! ### F31: 7.2, "a spirit piece of the same group appears" -/

/-- Example 4 of RULES.md 11.3: lion on 10h, Gote dark spirit on 10g and deva on 9g. -/
def ex4Pos : Position :=
  match parseSfenChars {} (chars! "19/19/19/19/19/19/9dsdv8/9LI9/19/19/19/19/19/19/19/19 b - 1") with
  | .ok p => p
  | .error _ => default

def groupCount (p : Position) (b : Base) : Nat :=
  allSquares.countP fun s => match p.at s with
    | some q => q.base == b
    | none => false

/-- The lion captures the dark spirit, then the deva (`10h10g9g10h+`): the
dark spirit is captured, but no piece of its group appears. -/
theorem f31_no_dark_spirit :
    ⟨mkSq 9 7, [mkSq 9 6, mkSq 8 6], mkSq 9 7⟩ ∈ legalMoves {} ex4Pos ∧
    groupCount ex4Pos .DS = 1 ∧
    groupCount (applyMove {} ex4Pos ⟨mkSq 9 7, [mkSq 9 6, mkSq 8 6], mkSq 9 7⟩) .DS = 0 := by
  decide +kernel

end Maka
