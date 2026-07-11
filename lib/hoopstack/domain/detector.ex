defmodule Hoopstack.Domain.Detector do
  @moduledoc """
  A detector is a pure function of an `Eval` to a list of `Finding`s. A detector
  whose required fields are `:unanswered` returns `[]` and abstains — that is
  where tier-2 degradation comes from.
  """
  alias Hoopstack.Domain.{Eval, Finding}

  @callback name() :: atom
  @callback run(Eval.t()) :: [Finding.t()]
end
