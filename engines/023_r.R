number_pattern <- "^[+-]?(\\d+\\.?\\d*|\\.\\d+)$"

parse_number <- function(text) {
  if (!grepl(number_pattern, text)) {
    return(NULL)
  }
  value <- suppressWarnings(as.numeric(text))
  if (is.na(value) || !is.finite(value)) return(NULL)
  value
}

apply_op <- function(a, op, b) {
  value <- tryCatch(
    switch(op,
      "+" = a + b,
      "-" = a - b,
      "*" = a * b,
      "/" = if (b == 0) NULL else a / b,
      "^" = if (a < 0 && b != trunc(b)) NULL else a ^ b,
      NULL
    ),
    warning = function(w) NULL,
    error = function(e) NULL
  )
  if (is.null(value) || !is.finite(value)) NULL else value
}

line <- readLines(file("stdin"), n = 1, warn = FALSE)
parts <- if (length(line) == 1) strsplit(trimws(line), "\\s+")[[1]] else character(0)
result <- NULL
if (length(parts) == 3) {
  a <- parse_number(parts[1])
  b <- parse_number(parts[3])
  op <- parts[2]
  if (!is.null(a) && !is.null(b)) {
    result <- apply_op(a, op, b)
  }
}
if (is.null(result)) {
  cat("ERR\n")
} else {
  cat(sprintf("%.15g\n", result))
}
