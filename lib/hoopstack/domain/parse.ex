defmodule Hoopstack.Domain.RejectReason do
  @moduledoc "Structured rejection reason with code and message."
  @enforce_keys [:code, :message]
  defstruct [:code, :message]
  @type code :: :not_json | :not_object | :not_evaluation
  @type t :: %__MODULE__{code: code, message: binary}
end

defmodule Hoopstack.Domain.Parse do
  @moduledoc """
  Tier 1 of the bad-input policy: reject what cannot be an evaluation at all.
  Everything that survives is normalized with warnings rather than refused.
  """

  alias Hoopstack.Domain.RejectReason

  @spec parse(binary) :: {:ok, map} | {:reject, RejectReason.t()}
  def parse(data) when is_binary(data) do
    case Jason.decode(data) do
      {:ok, payload} -> classify(payload)
      {:error, _} -> reject(:not_json, "This file is not valid JSON.")
    end
  end

  defp classify(payload) when is_list(payload),
    do: reject(:not_object, "This is a JSON array; an evaluation must be an object.")

  defp classify(payload) when is_map(payload) do
    if Map.has_key?(payload, "player") or Map.has_key?(payload, "coach") do
      {:ok, payload}
    else
      reject(
        :not_evaluation,
        "No `player` or `coach` section — this doesn't look like a hoopstack evaluation."
      )
    end
  end

  defp classify(other),
    do: reject(:not_object, "Expected a JSON object; got #{inspect(other)}.")

  defp reject(code, message), do: {:reject, %RejectReason{code: code, message: message}}
end
