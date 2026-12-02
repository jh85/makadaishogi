/-
RULES.md v0.4, 10.2: "A parser MUST accept every legal move in its canonical
form (section 10.3), with or without a trailing `+` … A parser MUST reject
every other string".

`parse_legal` (Proofs/Notation.lean) is the first half. This file proves the
second: a string the parser accepts is the written form of the move it
denotes, with or without one trailing `+` (`parseMoveChars_exact`), so the
accepted strings are exactly the written forms of the legal moves
(`parse_iff`). The canonical order of 10.3 is then a property of the
generator alone; it is tested in Tests/Regression.lean (examples 5 and 6 of
11.3).

The square names are decoded exactly: file 1-19 without leading zero, rank
`a`-`p` in lower case (`parseSqChars_exact`, by evaluation over the 10 + 100
digit strings and 16 rank letters that pass the parser's character tests).
-/
import Proofs.Notation

namespace Maka

def sqOK (ds : List Char) (r : Char) : Bool :=
  match parseSqChars ds r with
  | some s => sqChars s == ds ++ [r]
  | none => true

theorem sqOK1 : ∀ a < 10, ∀ k < 16, sqOK [Char.ofNat (48 + a)] (Char.ofNat (97 + k)) = true := by
  decide +kernel

theorem sqOK2 : ∀ a < 10, ∀ b < 10, ∀ k < 16,
    sqOK [Char.ofNat (48 + a), Char.ofNat (48 + b)] (Char.ofNat (97 + k)) = true := by
  decide +kernel

theorem char_digit {c : Char} (h : c.isDigit = true) : ∃ a < 10, c = Char.ofNat (48 + a) := by
  simp only [Char.isDigit, Bool.and_eq_true, decide_eq_true_eq, ge_iff_le, UInt32.le_iff_toNat_le] at h
  have e : c.toNat = c.val.toNat := rfl
  refine ⟨c.toNat - 48, by simp only [e]; exact (by have := h.2; have := h.1; simp at *; omega), ?_⟩
  rw [show 48 + (c.toNat - 48) = c.toNat by have := h.1; simp at *; omega, Char.ofNat_toNat]


theorem char_rank {r : Char} (h1 : 'a' ≤ r) (h2 : r ≤ 'p') : ∃ k < 16, r = Char.ofNat (97 + k) := by
  simp only [Char.le_def, UInt32.le_iff_toNat_le] at h1 h2
  have e : r.toNat = r.val.toNat := rfl
  refine ⟨r.toNat - 97, ?_, ?_⟩
  · rw [e]; simp at h1 h2; omega
  · rw [show 97 + (r.toNat - 97) = r.toNat by rw [e]; simp at h1 h2; omega, Char.ofNat_toNat]

theorem parseSqChars_exact {ds : List Char} {r : Char} {s : Nat} (h : parseSqChars ds r = some s) :
    sqChars s = ds ++ [r] := by
  have hok : sqOK ds r = true := by
    have h' := h
    unfold parseSqChars at h'
    split at h'
    · cases h'
    rename_i hc
    simp only [] at h'
    split at h'
    · rename_i hb
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hb
      obtain ⟨k, hk, rfl⟩ := char_rank hb.1.2 hb.2
      simp only [Bool.or_eq_true, List.isEmpty_iff, decide_eq_true_eq, Bool.not_eq_true',
        not_or, Bool.not_eq_false] at hc
      obtain ⟨⟨⟨hne, hlen⟩, hdig⟩, _⟩ := hc
      match ds, hne, hlen, hdig with
      | [d], _, _, hdig =>
        simp only [List.all_cons, List.all_nil, Bool.and_true] at hdig
        obtain ⟨a, ha, rfl⟩ := char_digit hdig
        exact sqOK1 a ha k hk
      | [d1, d2], _, _, hdig =>
        simp only [List.all_cons, List.all_nil, Bool.and_true, Bool.and_eq_true] at hdig
        obtain ⟨a, ha, rfl⟩ := char_digit hdig.1
        obtain ⟨b, hb2, rfl⟩ := char_digit hdig.2
        exact sqOK2 a ha b hb2 k hk
      | _ :: _ :: _ :: _, _, hlen, _ => simp at hlen
    · cases h'
  simp only [sqOK, h, beq_iff_eq] at hok
  exact hok


theorem splitSquares_exact : ∀ {cs acc : List Char} {l : List Nat}, splitSquares cs acc = some l →
    acc ++ cs = l.flatMap sqChars
  | [], [], l, h => by simp only [splitSquares, Option.some.injEq] at h; subst h; rfl
  | [], _ :: _, _, h => by simp [splitSquares] at h
  | c :: rest, acc, l, h => by
    unfold splitSquares at h
    split at h
    · have := splitSquares_exact h
      simpa using this
    · split at h
      · rename_i s ss hs hss
        cases h
        rw [List.flatMap_cons, parseSqChars_exact hs, ← splitSquares_exact hss]
        simp
      · cases h

theorem moveOfSquares_exact {l : List Nat} {m : Move} (h : moveOfSquares l = some m) : m.squares = l := by
  match l, h with
  | a :: b :: rest, h =>
    simp only [moveOfSquares, Option.some.injEq] at h
    subst h
    simp only [Move.squares, List.cons_append, List.cons.injEq, true_and]
    rw [List.getLastD_eq_getLast?, List.getLast?_eq_some_getLast (List.cons_ne_nil b rest)]
    exact List.dropLast_concat_getLast (List.cons_ne_nil b rest)

theorem stripPlus_exact {cs body : List Char} (h : stripPlus cs = body) : cs = body ∨ cs = body ++ ['+'] := by
  unfold stripPlus at h
  split at h
  · rename_i hl
    right
    rw [← h]
    simp only [beq_iff_eq] at hl
    have hne : cs ≠ [] := by intro e; rw [e] at hl; cases hl
    rw [List.getLast?_eq_some_getLast hne, Option.some.injEq] at hl
    conv => lhs; rw [← List.dropLast_concat_getLast hne]
    rw [hl]
  · left; exact h

/-- **10.2 (v0.4): the parser accepts nothing but written forms.** A string
the parser accepts is the written form of the move it denotes, with or
without one trailing `+`. -/
theorem parseMoveChars_exact {cs : List Char} {m : Move} (h : parseMoveChars cs = some m) :
    cs = m.bodyChars ∨ cs = m.bodyChars ++ ['+'] := by
  unfold parseMoveChars at h
  cases hs : splitSquares (stripPlus cs) [] with
  | none => rw [hs] at h; cases h
  | some l =>
    rw [hs] at h
    have e1 := splitSquares_exact hs
    have e2 := moveOfSquares_exact h
    apply stripPlus_exact
    rw [Move.bodyChars, e2, ← e1, List.nil_append]

/-- With `parse_legal`: a string is accepted in a position iff it is the
written form of a legal move there, with or without one trailing `+`. -/
theorem parse_iff {o : Options} {p : Position} (hsize : p.board.size = 304) (str : String) :
    (parseMove o p str).isSome = true ↔
      ∃ m ∈ legalMoves o p, str.toList = m.bodyChars ∨ str.toList = m.bodyChars ++ ['+'] := by
  constructor
  · intro h
    cases hp : parseMove o p str with
    | none => rw [hp] at h; cases h
    | some m =>
      unfold parseMove at hp
      cases hs : parseMoveShape str with
      | none => rw [hs] at hp; cases hp
      | some m' =>
        rw [hs] at hp
        simp only at hp
        split at hp
        · rename_i hl
          exact ⟨m', List.contains_iff_mem.mp hl, parseMoveChars_exact hs⟩
        · cases hp
  · rintro ⟨m, hm, e | e⟩
    · have := parse_legal hsize hm false
      rw [show String.ofList (m.bodyChars ++ plusChars false) = str by
        apply String.toList_inj.mp; simp [plusChars, e]] at this
      rw [this]; rfl
    · have := parse_legal hsize hm true
      rw [show String.ofList (m.bodyChars ++ plusChars true) = str by
        apply String.toList_inj.mp; simp [plusChars, e]] at this
      rw [this]; rfl

end Maka
