defmodule Hoopstack.Domain.Label do
  @moduledoc """
  `use` this to make a struct recognised from messy real-world labels.

      use Hoopstack.Domain.Label,
        match: :substring,          # or :token
        values: [name: ["alias", ...], ...]

  Generates `defstruct [:name]`, `values/0`, `label/1`, `from_label/1`.
  `from_label/1` returns `{:ok, %__MODULE__{}} | :error` — never nil.
  """

  defmacro __using__(opts) do
    values = Keyword.fetch!(opts, :values)
    match = Keyword.get(opts, :match, :substring)
    build(values, match)
  end

  @doc false
  def build(values, match) do
    names = Enum.map(values, fn {name, _aliases} -> name end)

    # [{alias, name}] sorted longest-alias-first, then alias text, then name — deterministic.
    pairs =
      for {name, aliases} <- values, alias <- aliases, do: {alias, name}

    sorted_pairs =
      Enum.sort_by(pairs, fn {a, name} -> {-String.length(a), a, Atom.to_string(name)} end)

    quote do
      alias Hoopstack.Domain.Label
      alias Hoopstack.Domain.Values

      defstruct [:name]

      @type t :: %__MODULE__{name: atom}

      @spec values() :: [atom]
      def values, do: unquote(names)

      @spec label(t) :: atom
      def label(%__MODULE__{name: name}), do: name

      @spec from_label(binary) :: {:ok, t} | :error
      def from_label(raw) when is_binary(raw) do
        key = Values.normalize_key(raw)

        if key == "" do
          :error
        else
          Label.find_match(key, unquote(Macro.escape(sorted_pairs)), unquote(match), __MODULE__)
        end
      end

      def from_label(_), do: :error
    end
  end

  @doc false
  def find_match(key, pairs, match, module) do
    Enum.find_value(pairs, :error, fn {alias, name} ->
      if matches?(key, alias, match), do: {:ok, struct(module, name: name)}, else: false
    end)
  end

  @doc false
  def matches?(key, alias, :substring), do: String.contains?(key, alias)

  def matches?(key, alias, :token) do
    # word-boundary match: alias surrounded by start/end or non-word chars
    Regex.match?(~r/(^|[^\p{L}\p{N}])#{Regex.escape(alias)}($|[^\p{L}\p{N}])/u, key)
  end
end
