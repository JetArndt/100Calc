# Kind 1 arithmetic engine: reads "a op b" from stdin, prints the result or ERR.

defmodule Calc do
  @number ~r/^[+-]?(?:\d+\.?\d*|\.\d+)$/

  defp finite?(x), do: x == x and x - x == 0.0
  defp wrap(fun), do: (try do {:ok, fun.()} rescue ArithmeticError -> :error end)

  # Strip an optional sign, pad ".5" and "5." to valid float text, keep the sign.
  defp normalize(text) do
    {sign, body} = case text do "-" <> rest -> {"-", rest}; "+" <> rest -> {"", rest}; _ -> {"", text} end
    body = if String.starts_with?(body, "."), do: "0" <> body, else: body
    sign <> (if String.ends_with?(body, "."), do: body <> "0", else: body)
  end

  def parse(text) do
    with true <- Regex.match?(@number, text),
         {value, ""} <- (try do Float.parse(normalize(text)) rescue ArgumentError -> :error end), true <- finite?(value) do
      {:ok, value}
    else
      _ -> :error
    end
  end

  def apply(a, "+", b), do: wrap(fn -> a + b end)
  def apply(a, "-", b), do: wrap(fn -> a - b end)
  def apply(a, "*", b), do: wrap(fn -> a * b end)
  def apply(_a, "/", b) when b == 0.0, do: :error
  def apply(a, "/", b), do: wrap(fn -> a / b end)
  def apply(a, "^", b) when a < 0.0 and trunc(b) != b, do: :error
  def apply(a, "^", b), do: wrap(fn -> :math.pow(a, b) end)
  def apply(_a, _op, _b), do: :error

  def main do
    tokens = case IO.gets("") do line when is_binary(line) -> String.split(line); _ -> [] end
    case tokens do
      [sa, op, sb] ->
        with {:ok, a} <- parse(sa), {:ok, b} <- parse(sb),
             {:ok, value} <- apply(a, op, b), true <- finite?(value) do
          IO.puts(value)
        else
          _ -> IO.puts("ERR")
        end
      _ -> IO.puts("ERR")
    end
  end
end

Calc.main()
