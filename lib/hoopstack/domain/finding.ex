defmodule Hoopstack.Domain.Evidence do
  @moduledoc """
  An observation from a detector: a field path, label, and stringified value.
  """
  @enforce_keys [:field_path, :label, :value]
  defstruct [:field_path, :label, :value]
  @type t :: %__MODULE__{field_path: binary, label: binary, value: binary}

  @spec new(binary, binary, term) :: t
  def new(field_path, label, value),
    do: %__MODULE__{field_path: field_path, label: label, value: to_string(value)}
end

defmodule Hoopstack.Domain.Finding do
  @moduledoc """
  A semantic assertion about an evaluation: a detector output with severity, confidence,
  and evidence. Findings are sortable and filterably by actionability and confidence.
  """
  alias Hoopstack.Domain.{Evidence, SkillArea}

  @enforce_keys [:detector, :kind, :severity, :confidence, :headline, :detail]
  defstruct [
    :detector,
    :kind,
    :severity,
    :confidence,
    :headline,
    :detail,
    skill_tags: [],
    evidence: []
  ]

  @type kind :: :conflict | :gap | :asymmetry | :strength | :agreement | :context
  @type confidence :: :low | :medium | :high
  @type t :: %__MODULE__{
          detector: atom,
          kind: kind,
          skill_tags: [SkillArea.t()],
          severity: integer,
          confidence: confidence,
          headline: binary,
          detail: binary,
          evidence: [Evidence.t()]
        }

  @spec actionable() :: [kind]
  def actionable, do: [:gap, :asymmetry]

  @spec confidence_rank(confidence) :: 0..2
  def confidence_rank(:low), do: 0
  def confidence_rank(:medium), do: 1
  def confidence_rank(:high), do: 2
end
