// Kind 1 arithmetic engine: reads "a op b" from stdin, prints the result or ERR.
open System
open System.Globalization
open System.Text.RegularExpressions

let numberPattern = Regex(@"^[+-]?(?:[0-9]+\.?[0-9]*|\.[0-9]+)$", RegexOptions.Compiled)

let finite (x: float) = not (Double.IsNaN x) && not (Double.IsInfinity x)
let isInteger (x: float) = floor x = x

let parseNumber (text: string) =
    if not (numberPattern.IsMatch(text)) then None
    else
        match Double.TryParse(text, NumberStyles.Float, CultureInfo.InvariantCulture) with
        | true, value when finite value -> Some value
        | _ -> None

let apply (a: float) (op: string) (b: float) =
    match op with
    | "+" -> Some (a + b)
    | "-" -> Some (a - b)
    | "*" -> Some (a * b)
    | "/" -> if b = 0.0 then None else Some (a / b)
    | "^" ->
        if a < 0.0 && not (isInteger b) then None
        else
            try Some (a ** b) with _ -> None
    | _ -> None

let calc (sa: string) (op: string) (sb: string) =
    match parseNumber sa, parseNumber sb with
    | Some a, Some b ->
        match apply a op b with
        | Some r when finite r -> Some r
        | _ -> None
    | _ -> None

let tokens =
    match Console.ReadLine() with
    | null -> [||]
    | line -> line.Split([| ' '; '\t' |], StringSplitOptions.RemoveEmptyEntries)

match tokens with
| [| sa; op; sb |] ->
    match calc sa op sb with
    | Some r -> printfn "%s" (r.ToString("R", CultureInfo.InvariantCulture))
    | None -> printfn "ERR"
| _ -> printfn "ERR"
