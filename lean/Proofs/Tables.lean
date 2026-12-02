/-
Target (h): facts about the piece tables (RULES.md 3.1-3.3, 8.1, 8.2;
Specification.md section 3), checked by evaluation in the kernel.
-/
import Maka

namespace Maka
open Dir

/-- Every kind is in `Base.all`, which lists 50 different kinds. -/
theorem base_complete (b : Base) : b ∈ Base.all := by cases b <;> decide
theorem base_count : Base.all.length = 50 ∧ Base.all.Nodup := by decide +kernel

/-- The 50 codes are distinct two-letter upper-case codes. -/
theorem codes_ok : (Base.all.map Base.chars).Nodup ∧
    Base.all.all (fun b => b.chars.length == 2 && b.chars.all Char.isUpper) := by decide +kernel

/-- 3.2: 96 pieces per side; 24 walkers, 14 runners, 12 odori pieces. -/
theorem piece_counts : (Base.all.map Base.count).sum = 96 ∧
    (Base.all.filter (·.group == .walker)).length = 24 ∧
    (Base.all.filter (·.group == .runner)).length = 14 ∧
    (Base.all.filter (·.group == .odori)).length = 12 := by decide +kernel

/-- 8.1: 29 enter-type, 14 exit-type and 7 non-promoting kinds, exactly the
lists of 8.1. -/
theorem camp_classes :
    Base.all.filter (·.campTiming == .enter) =
      (Base.all.filter (·.group == .walker)) ++ [.LA, .RC, .KR, .PH, .KN] ∧
    Base.all.filter (·.campTiming == .exit) =
      [.RO, .BI, .VM, .SM, .SF, .LC, .RH, .GU, .WR, .BD, .SD, .VO, .FD, .DN] ∧
    Base.all.filter (·.campTiming == .never) = [.HM, .CA, .DH, .DK, .FK, .LI, .LD] ∧
    (Base.all.filter (·.campTiming == .enter)).length = 29 := by decide +kernel

/-- 3.1, 8.2: 43 kinds promote under `camp`, 45 under `capture`; the five
kinds `FK DK DH LI LD` never promote. -/
theorem promoting_counts :
    (Base.all.filter (canPromote { prom := .camp })).length = 43 ∧
    (Base.all.filter (canPromote { prom := .capture })).length = 45 ∧
    Base.all.filter (fun b => !canPromote { prom := .capture } b) = [.DH, .DK, .FK, .LI, .LD] := by
  decide +kernel

/-- Directions as sets. -/
def sameDirs (a b : List Dir) : Bool := a.all b.contains && b.all a.contains

/-- Table 3.3, the rows of the promoted walkers, copied from the text. -/
def table33 : List (Base × List Dir) := [
  (.GB, [F, B, L, R]), (.EA, [F, B]), (.ST, [FL, FR]), (.TI, [B, FL, FR]), (.IR, [F, FL, FR]),
  (.CO, [F, B, FL, FR]), (.SI, [F, B, L, R, BL, BR]), (.GO, [F, B, L, R, FL, FR]),
  (.BT, [B, L, R, FL, FR, BL, BR]), (.FL, [F, B, FL, FR, BL, BR]), (.CL, [B, L, R, FL, FR]),
  (.RD, [F, FL, FR, BL, BR]), (.CC, [F, L, R, BL, BR]), (.OM, [B, FL, FR, BL, BR]),
  (.CS, [FL, FR, BL, BR]), (.EW, [F, L, R, FL, FR]), (.BB, [L, R, FL, FR, BL, BR]),
  (.AB, [F, B, L, R]), (.OR, [F, BL, BR])]

/-- 3.3: the 19 promoted walkers other than +PA, +KI, +DE, +DS, +DV are
exactly the rows above; each slides in the rows' directions (the model's
movement) and these are exactly the directions in which the unpromoted piece
steps (the sentence after table 3.3). -/
theorem promoted_walkers_slide :
    (Base.all.filter fun b => b.group == .walker && ![Base.PA, .KI, .DE, .DS, .DV].contains b) =
      table33.map (·.1) ∧
    table33.all (fun (b, ds) => promotedMoves b == slides ds && unpromotedMoves b == steps (walkerDirs b) &&
      sameDirs ds (walkerDirs b)) := by decide +kernel

/-- 3.3: the 18 promoted gold generals (and +HM, +CA) move as the gold general. -/
theorem promoted_golds :
    [Base.PA, .LA, .RC, .RO, .BI, .VM, .SM, .SF, .LC, .RH, .GU, .WR, .BD, .SD, .VO, .FD, .KN, .DN, .HM, .CA].all
      (fun b => promotedMoves b == unpromotedMoves .GO) := by decide +kernel

/-- Specification.md 3 / 9.6: among the 24 walkers, the only two with the
same movement are the go-between and the angry boar. -/
theorem walkers_distinct :
    ((Base.all.filter (·.group == .walker)).flatMap fun a =>
      ((Base.all.filter (·.group == .walker)).filter fun b =>
        (Base.all.idxOf a < Base.all.idxOf b) && sameDirs (walkerDirs a) (walkerDirs b)).map (a, ·)) =
    [(.GB, .AB)] := by decide +kernel

/-- Specification.md 9.6: if the angry boar stepped F, L, R (the 2017 movement),
all 24 walkers would move differently. -/
def walkerDirsAlt (b : Base) : List Dir := if b == .AB then [F, L, R] else walkerDirs b

theorem walkers_distinct_if_boar_FLR :
    ((Base.all.filter (·.group == .walker)).flatMap fun a =>
      ((Base.all.filter (·.group == .walker)).filter fun b =>
        (Base.all.idxOf a < Base.all.idxOf b) && sameDirs (walkerDirsAlt a) (walkerDirsAlt b)).map (a, ·)) =
    [] := by decide +kernel

/-- Specification.md 3: the mirror and rotation relations of the revised
pieces, and RULES.md 2: left chariot and right chariot are mirror images. -/
theorem mirror_relations :
    sameDirs ((walkerDirs .CL).map vflip) (walkerDirs .CC) ∧
    sameDirs ((walkerDirs .RD).map vflip) (walkerDirs .OM) ∧
    sameDirs ((walkerDirs .DE).map vflip) (walkerDirs .BT) ∧
    sameDirs ((walkerDirs .SI).map vflip) (walkerDirs .GO) ∧
    sameDirs ((walkerDirs .DV).map hflip) (walkerDirs .DS) ∧
    sameDirs ((walkerDirs .CS).map rot45) (walkerDirs .AB) ∧
    unpromotedMoves .RH = [.slide F, .slide FL, .slide BR, .step R] ∧
    unpromotedMoves .LC = [.slide F, .slide FR, .slide BL, .step L] ∧
    [F, FR, BL, L].map hflip = [F, FL, BR, R] := by decide +kernel

/-- Section 2: exactly LC, RH, DV and DS are not left-right symmetric among
the unpromoted kinds; every promoted kind is. -/
def Movement.hflip : Movement → Movement
  | .step d => .step d.hflip
  | .slide d => .slide d.hflip
  | .odori n d => .odori n d.hflip
  | m => m

def symmetricMoves (ms : List Movement) : Bool :=
  ms.all (fun m => ms.contains m.hflip)

theorem asymmetric_kinds :
    Base.all.filter (fun b => !symmetricMoves (unpromotedMoves b)) = [.DV, .DS, .LC, .RH] ∧
    Base.all.all (fun b => symmetricMoves (promotedMoves b)) := by decide +kernel

end Maka
