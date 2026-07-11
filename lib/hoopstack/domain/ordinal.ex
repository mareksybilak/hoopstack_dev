defmodule Hoopstack.Domain.Ordinal do
  @moduledoc """
  `use` this for a ranked, comparable label type.

      use Hoopstack.Domain.Ordinal,
        values: [name: {rank, ["alias", ...]}, ...]

  Everything `Label` produces, plus `rank/1`, `compare/2`, `at_least?/2`,
  `at_most?/2`. Every function pattern-matches `%__MODULE__{}`, so a foreign
  struct raises FunctionClauseError instead of comparing silently.
  """

  alias Hoopstack.Domain.Label

  defmacro __using__(opts) do
    values = Keyword.fetch!(opts, :values)
    match = Keyword.get(opts, :match, :substring)

    # Strip ranks to feed Label; keep them for rank/1.
    label_values = for {name, {_rank, aliases}} <- values, do: {name, aliases}
    ranks = for {name, {rank, _aliases}} <- values, do: {name, rank}

    label_ast = Label.build(label_values, match)

    quote do
      unquote(label_ast)

      @ranks unquote(Macro.escape(Map.new(ranks)))

      @spec rank(t) :: non_neg_integer
      def rank(%__MODULE__{name: name}), do: Map.fetch!(@ranks, name)

      @spec compare(t, t) :: :lt | :eq | :gt
      def compare(%__MODULE__{} = a, %__MODULE__{} = b) do
        ra = rank(a)
        rb = rank(b)

        cond do
          ra < rb -> :lt
          ra > rb -> :gt
          true -> :eq
        end
      end

      @spec at_least?(t, atom) :: boolean
      def at_least?(%__MODULE__{} = v, name) when is_map_key(@ranks, name),
        do: rank(v) >= Map.fetch!(@ranks, name)

      @spec at_most?(t, atom) :: boolean
      def at_most?(%__MODULE__{} = v, name) when is_map_key(@ranks, name),
        do: rank(v) <= Map.fetch!(@ranks, name)
    end
  end
end
