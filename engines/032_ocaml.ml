(* Kind 1 arithmetic engine: reads "a op b" from stdin, prints the result or ERR. *)

let parse_number text =
  let start = if String.length text > 0 && (text.[0] = '+' || text.[0] = '-') then 1 else 0 in
  let sign = if start = 1 && text.[0] = '-' then "-" else "" in
  let body = String.sub text start (String.length text - start) in
  let digits = String.fold_left (fun n c -> if c >= '0' && c <= '9' then n + 1 else n) 0 body in
  let dots = String.fold_left (fun n c -> if c = '.' then n + 1 else n) 0 body in
  if digits = 0 || dots > 1 || digits + dots <> String.length body then None
  else
    let first = if body.[0] = '.' then "0" else "" in
    let last = if dots = 0 then ".0" else if body.[String.length body - 1] = '.' then "0" else "" in
    match float_of_string_opt (sign ^ first ^ body ^ last) with
    | Some value when Float.is_finite value -> Some value
    | _ -> None

let apply_op a op b =
  match op with
  | "+" -> Some (a +. b)
  | "-" -> Some (a -. b)
  | "*" -> Some (a *. b)
  | "/" -> if b = 0. then None else Some (a /. b)
  | "^" ->
      if a < 0. && Float.rem b 1. <> 0. then None else (try Some (a ** b) with _ -> None)
  | _ -> None

let tokenize line =
  let spaced = String.map (fun c -> if c = '\t' || c = '\r' || c = '\n' then ' ' else c) line in
  List.filter (fun token -> token <> "") (String.split_on_char ' ' spaced)

let () =
  let line = try input_line stdin with End_of_file -> "" in
  let result =
    match tokenize line with
    | [sa; op; sb] ->
        Option.bind (parse_number sa) (fun a ->
            Option.bind (parse_number sb) (fun b ->
                match apply_op a op b with
                | Some value when Float.is_finite value -> Some value
                | _ -> None))
    | _ -> None
  in
  match result with
  | Some value -> Printf.printf "%.17g\n" value
  | None -> print_endline "ERR"
