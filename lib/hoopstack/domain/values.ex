defmodule Hoopstack.Domain.Values do
  @moduledoc """
  Shared value helpers, and the home of the domain sentinel.

  `:unanswered` is the atom every `Eval` field defaults to. It is never `nil`:
  Ecto hands you `nil` for SQL NULL, and a detector must be structurally unable
  to confuse "the player rated their control 0" with "nobody answered". Detectors
  pattern-match `:unanswered` (or match a concrete struct and fall through).
  """

  @doc "NFKC-normalize, downcase, trim, collapse internal whitespace."
  @spec normalize_key(binary) :: binary
  def normalize_key(raw) when is_binary(raw) do
    raw
    |> :unicode.characters_to_nfkc_binary()
    |> String.downcase()
    |> String.trim()
    |> String.replace(~r/\s+/u, " ")
  end
end

defmodule Hoopstack.Domain.Scale do
  @moduledoc "An integer rating 1..10. Out-of-range is dropped, never clamped."

  @spec parse(term) :: {:ok, 1..10} | :error
  def parse(value) when is_integer(value), do: in_range(value)

  def parse(value) when is_binary(value) do
    case Integer.parse(String.trim(value)) do
      {n, ""} -> in_range(n)
      _ -> :error
    end
  end

  def parse(_), do: :error

  defp in_range(n) when n in 1..10, do: {:ok, n}
  defp in_range(_), do: :error
end
