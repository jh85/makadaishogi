/-
Target (i), last part: section 11, "the pawns on 4f, 16f, 4k and 16k are
not protected". A pawn on s of colour c counts as protected when, with an
enemy gold general put on s and c to move, c can capture on s (9.4's
"can capture"). RULES.md does not define "protected" (FINDINGS.md F14).

Memory: one "can capture" test costs about 1.4 GB in the kernel. Checking
all 38 pawns in one `decide +kernel` needed 26 GB, so each pawn is a
theorem of its own and `unprotected_pawns` puts them together.
-/
import Maka
import Maka.Checks

namespace Maka

def unprotectedPawns : List (List Char) :=
  (allSquares.filter fun s => match startPos.at s with
    | some q => q.base == .PA && !protects {} startPos q.color s
    | none => false).map sqChars

def isPawnAt (s : Nat) : Bool :=
  match startPos.at s with
  | some q => q.base == .PA
  | none => false

def unprotAt (s : Nat) : Bool :=
  match startPos.at s with
  | some q => !protects {} startPos q.color s
  | none => false

/-- The pawns stand on ranks f and k (all 19 files). -/
def pawnSquares : List Nat := [95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 190, 191, 192, 193, 194, 195, 196, 197, 198, 199, 200, 201, 202, 203, 204, 205, 206, 207, 208]

theorem pawns_at : allSquares.filter isPawnAt = pawnSquares := by decide +kernel

set_option maxHeartbeats 0

theorem u95 : unprotAt 95 = false := by decide +kernel
theorem u96 : unprotAt 96 = false := by decide +kernel
theorem u97 : unprotAt 97 = false := by decide +kernel
theorem u98 : unprotAt 98 = true := by decide +kernel
theorem u99 : unprotAt 99 = false := by decide +kernel
theorem u100 : unprotAt 100 = false := by decide +kernel
theorem u101 : unprotAt 101 = false := by decide +kernel
theorem u102 : unprotAt 102 = false := by decide +kernel
theorem u103 : unprotAt 103 = false := by decide +kernel
theorem u104 : unprotAt 104 = false := by decide +kernel
theorem u105 : unprotAt 105 = false := by decide +kernel
theorem u106 : unprotAt 106 = false := by decide +kernel
theorem u107 : unprotAt 107 = false := by decide +kernel
theorem u108 : unprotAt 108 = false := by decide +kernel
theorem u109 : unprotAt 109 = false := by decide +kernel
theorem u110 : unprotAt 110 = true := by decide +kernel
theorem u111 : unprotAt 111 = false := by decide +kernel
theorem u112 : unprotAt 112 = false := by decide +kernel
theorem u113 : unprotAt 113 = false := by decide +kernel
theorem u190 : unprotAt 190 = false := by decide +kernel
theorem u191 : unprotAt 191 = false := by decide +kernel
theorem u192 : unprotAt 192 = false := by decide +kernel
theorem u193 : unprotAt 193 = true := by decide +kernel
theorem u194 : unprotAt 194 = false := by decide +kernel
theorem u195 : unprotAt 195 = false := by decide +kernel
theorem u196 : unprotAt 196 = false := by decide +kernel
theorem u197 : unprotAt 197 = false := by decide +kernel
theorem u198 : unprotAt 198 = false := by decide +kernel
theorem u199 : unprotAt 199 = false := by decide +kernel
theorem u200 : unprotAt 200 = false := by decide +kernel
theorem u201 : unprotAt 201 = false := by decide +kernel
theorem u202 : unprotAt 202 = false := by decide +kernel
theorem u203 : unprotAt 203 = false := by decide +kernel
theorem u204 : unprotAt 204 = false := by decide +kernel
theorem u205 : unprotAt 205 = true := by decide +kernel
theorem u206 : unprotAt 206 = false := by decide +kernel
theorem u207 : unprotAt 207 = false := by decide +kernel
theorem u208 : unprotAt 208 = false := by decide +kernel

theorem unprotected_pawns :
    unprotectedPawns = [chars! "4f", chars! "16f", chars! "4k", chars! "16k"] := by
  have e : (fun s => match startPos.at s with
      | some q => q.base == .PA && !protects {} startPos q.color s
      | none => false) = fun s => isPawnAt s && unprotAt s := by
    funext s
    unfold isPawnAt unprotAt
    cases startPos.at s <;> rfl
  have e2 : unprotectedPawns = ((allSquares.filter isPawnAt).filter unprotAt).map sqChars := by
    have hf : ∀ l : List Nat, (l.filter isPawnAt).filter unprotAt =
        l.filter (fun s => isPawnAt s && unprotAt s) := by
      intro l
      rw [List.filter_filter]
      exact congrArg (fun f => List.filter f l) (funext fun s => Bool.and_comm _ _)
    unfold unprotectedPawns
    rw [e, ← hf]
  rw [e2, pawns_at]
  simp only [pawnSquares, List.filter_cons, List.filter_nil,
    u95, u96, u97, u98, u99, u100, u101, u102, u103, u104, u105, u106, u107, u108, u109, u110, u111, u112, u113, u190, u191, u192, u193, u194, u195, u196, u197, u198, u199, u200, u201, u202, u203, u204, u205, u206, u207, u208,
    Bool.false_eq_true, ↓reduceIte]
  decide

end Maka
