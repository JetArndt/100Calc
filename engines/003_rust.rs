use std::io::{self, Read};

fn number(text: &str) -> Option<f64> {
    let body = text.strip_prefix(['+', '-']).unwrap_or(text);
    let dots = body.chars().filter(|c| *c == '.').count();
    let clean = body.chars().all(|c| c.is_ascii_digit() || c == '.');
    if body.is_empty() || dots > 1 || !clean {
        return None;
    }
    text.parse::<f64>().ok().filter(|v| v.is_finite())
}

fn calc(a: f64, op: &str, b: f64) -> Option<f64> {
    if op == "/" && b == 0.0 {
        return None;
    }
    let value = match op {
        "+" => a + b,
        "-" => a - b,
        "*" => a * b,
        "/" => a / b,
        "^" if a >= 0.0 || b.fract() == 0.0 => a.powf(b),
        _ => return None,
    };
    value.is_finite().then_some(value)
}

fn main() {
    let mut input = String::new();
    io::stdin().read_to_string(&mut input).ok();
    let t: Vec<&str> = input.split_whitespace().collect();
    if t.len() != 3 {
        println!("ERR");
        return;
    }
    match (number(t[0]), number(t[2])) {
        (Some(a), Some(b)) => match calc(a, t[1], b) {
            Some(value) => println!("{}", value),
            None => println!("ERR"),
        },
        _ => println!("ERR"),
    }
}
