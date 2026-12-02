/-
maka-lean: the Lean model as a line-protocol program. One command per line;
see NOTES.md for the full protocol.
-/
import Maka
import Maka.Checks

open Maka

def resultStr : Option (Result × String) → String
  | none => "ongoing"
  | some (.senteWins, r) => s!"win sente {r}"
  | some (.goteWins, r) => s!"win gote {r}"
  | some (.draw, r) => s!"draw {r}"

def sortStrings (l : List String) : List String := (l.toArray.qsort (· < ·)).toList

def setPosition (o : Options) (toks : List String) : Except String Game := do
  let (sfenToks, rest) := match toks with
    | "startpos" :: r => (startSfen.splitOn " ", r)
    | "sfen" :: r => (r.takeWhile (· ≠ "moves"), r.dropWhile (· ≠ "moves"))
    | _ => ([], [])
  if sfenToks.isEmpty then throw "expected startpos or sfen"
  let moves := match rest with
    | "moves" :: ms => ms
    | _ => []
  gameOf o (" ".intercalate sfenToks) moves

def parseOptions (w pr : String) : Option Options := do
  let w ← match w with | "escape" => some WinRule.escape | "royal" => some .royal | _ => none
  let pr ← match pr with | "camp" => some PromRule.camp | "capture" => some .capture | _ => none
  pure { win := w, prom := pr }

def legalLine (o : Options) (g : Game) : String :=
  "legal" ++ String.join ((sortStrings ((g.legal o).map (moveString o g.current))).map (" " ++ ·))

partial def loop (o : Options) (g : Game) : IO Unit := do
  let stdin ← IO.getStdin
  let line ← stdin.getLine
  if line.isEmpty then return
  let clean := String.ofList (line.toList.filter fun ch => ch != '\n' && ch != '\r')
  let toks := (clean.splitOn " ").filter (· ≠ "")
  let out ← IO.getStdout
  let reply (s : String) : IO Unit := do out.putStrLn s; out.flush
  match toks with
  | [] => loop o g
  | "quit" :: _ => return
  | ["options", w, pr] =>
    match parseOptions w pr with
    | some o' => reply "ok"; loop o' g
    | none => reply "error bad options"; loop o g
  | "position" :: rest =>
    match setPosition o rest with
    | .ok g' => reply "ok"; loop o g'
    | .error e => reply s!"error {e}"; loop o g
  | ["legal"] => reply (legalLine o g); loop o g
  | ["play", mv] =>
    if (g.status o).isSome then reply "error game over"; loop o g else
    match parseMove o g.current mv with
    | some m => reply ("ok " ++ moveString o g.current m); loop o (g.play o m)
    | none => reply s!"error illegal move {mv}"; loop o g
  | ["status"] => reply ("status " ++ resultStr (g.status o)); loop o g
  | ["sfen"] => reply ("sfen " ++ g.current.sfen3); loop o g
  | ["transitions"] =>
    let p := g.current
    let lines := (g.legal o).map fun (m : Move) =>
      let pl := playMove o p m
      moveString o p m ++ " " ++ pl.pos.sfen3 ++ " " ++ resultStr ((pl.result).map (·, reasonOf o))
    for l in sortStrings lines do out.putStrLn l
    reply "end"; loop o g
  | ["perft", d] => reply s!"perft {perft o g.current d.toNat!}"; loop o g
  | ["divide", d] =>
    let p := g.current
    for m in legalIn o p do
      let pl := playMove o p m
      let n := if d.toNat! ≤ 1 then 1 else if pl.result.isSome then 0 else perft o pl.pos (d.toNat! - 1)
      out.putStrLn s!"{moveString o p m} {n}"
    reply "end"; loop o g
  | ["bypiece"] =>
    let p := g.current
    let codes := (g.legal o).filterMap fun m => (p.at m.src).map (·.code)
    let uniq := sortStrings codes.eraseDups
    reply ("bypiece" ++ String.join (uniq.map fun c => s!" {c}:{codes.count c}")); loop o g
  | ["counts"] =>
    let codes := g.current.pieces.map (·.2.code)
    let uniq := sortStrings codes.eraseDups
    reply ("counts" ++ String.join (uniq.map fun c => s!" {c}:{codes.count c}")); loop o g
  | ["symcheck"] =>
    let fs := symFailures o g.current
    reply (if fs.isEmpty then "symcheck ok" else "symcheck FAIL " ++ "; ".intercalate fs); loop o g
  | ["dupcheck"] =>
    let ds := samePositionPairs o g.current
    reply ("dupcheck" ++ String.join (ds.map fun (a, b) => s!" {a}={b}")); loop o g
  | _ => reply "error unknown command"; loop o g

/-- SFEN and move round trips on a file of sample positions
(`<options> <game> <ply> <board> <side> -` per line): the SFEN parses under its
options, prints back to the same text, and every legal move parses back from
its written form, with and without `+` (the test of `parseMove`, with the
legal moves computed once per position). -/
def roundtrip (file : String) : IO Unit := do
  let lines ← IO.FS.lines file
  let mut n := 0
  let mut moves := 0
  let mut fails : List String := []
  for line in lines do
    match (line.splitOn " ").filter (· ≠ "") with
    | oname :: _ :: _ :: rest =>
      let o := (allOptions.find? (·.name == oname)).getD {}
      let text := " ".intercalate rest
      match parseSfen o text with
      | .error e => fails := fails ++ [s!"{text}: {e}"]
      | .ok p =>
        n := n + 1
        if p.sfen3 != text then fails := fails ++ [s!"{text}: prints as {p.sfen3}"]
        if (parseSfen o p.sfen).toOption != some p then fails := fails ++ [s!"{text}: does not parse back"]
        -- `parseMove o p w` is `parseMoveShape w` followed by membership in
        -- `legalMoves o p`; the legal list is computed once per position here,
        -- which is the same test without regenerating it for every move.
        let ms := legalMoves o p
        let parses (w : String) (m : Move) : Bool :=
          match parseMoveShape w with
          | some m' => m' == m && ms.contains m'
          | none => false
        for m in ms do
          moves := moves + 1
          if !(parses (moveString o p m) m && parses (m.body ++ "+") m && parses m.body m) then
            fails := fails ++ [s!"{text}: move {moveString o p m}"]
    | _ => pure ()
  IO.println s!"{file}: {n} positions, {moves} legal moves, {fails.length} failures"
  for f in fails.take 10 do IO.println s!"  {f}"

def main (args : List String) : IO Unit := do
  match args with
  | "check" :: rest => runChecks rest
  | ["roundtrip", file] => roundtrip file
  | _ =>
    match gameOf {} startSfen with
    | .ok g => loop {} g
    | .error e => IO.eprintln e
