defmodule Hoopstack.Domain.Issue do
  @moduledoc "A single field that `Normalize` had to coerce, drop, or treat as blank."

  @enforce_keys [:field_path, :raw_value, :action, :message]
  defstruct [:field_path, :raw_value, :action, :message]
  @type action :: :coerced | :dropped | :unanswered
  @type t :: %__MODULE__{field_path: binary, raw_value: binary, action: action, message: binary}
end

defmodule Hoopstack.Domain.Report do
  @moduledoc "The data-quality report `Normalize` returns alongside the coerced model."

  alias Hoopstack.Domain.Issue

  defstruct issues: []
  @type t :: %__MODULE__{issues: [Issue.t()]}

  @spec empty?(t) :: boolean
  def empty?(%__MODULE__{issues: issues}), do: issues == []

  @spec for_path(t, binary) :: Issue.t() | nil
  def for_path(%__MODULE__{issues: issues}, path),
    do: Enum.find(issues, fn issue -> issue.field_path == path end)
end
