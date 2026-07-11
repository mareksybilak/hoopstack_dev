defmodule Hoopstack.Config do
  @moduledoc """
  Production boot-time validation. A prototype that boots with a known secret on a
  public VPS is worse than one that refuses to boot. Kept as a pure function so it
  is testable; `config/runtime.exs` calls it with `System.get_env()` and `config_env()`.
  """

  @max_password_bytes 72

  @spec validate!(map, atom) :: :ok
  def validate!(env, :prod) when is_map(env) do
    offenders =
      []
      |> reject_blank(env, "SECRET_KEY_BASE")
      |> reject_blank(env, "HOOPSTACK_COACH_USERNAME")
      |> reject_blank(env, "HOOPSTACK_COACH_PASSWORD")
      |> reject_long_password(env)
      |> reject_localhost(env, "HOOPSTACK_PUBLIC_BASE_URL")
      |> reject_sqlite(env, "DATABASE_URL")

    case Enum.reverse(offenders) do
      [] ->
        :ok

      names ->
        raise """
        Refusing to start in production: #{Enum.join(names, ", ")} \
        #{if length(names) == 1, do: "is", else: "are"} unset or still at a development default.
        """
    end
  end

  def validate!(_env, _config_env), do: :ok

  defp reject_blank(offenders, env, key) do
    if blank?(Map.get(env, key)), do: [key | offenders], else: offenders
  end

  defp reject_long_password(offenders, env) do
    pw = Map.get(env, "HOOPSTACK_COACH_PASSWORD") || ""

    if byte_size(pw) > @max_password_bytes and "HOOPSTACK_COACH_PASSWORD" not in offenders,
      do: ["HOOPSTACK_COACH_PASSWORD" | offenders],
      else: offenders
  end

  defp reject_localhost(offenders, env, key) do
    value = Map.get(env, key) || ""

    if blank?(value) or String.contains?(value, "localhost") or
         String.contains?(value, "127.0.0.1"),
       do: [key | offenders],
       else: offenders
  end

  defp reject_sqlite(offenders, env, key) do
    value = Map.get(env, key) || ""

    if blank?(value) or String.starts_with?(value, "sqlite"),
      do: [key | offenders],
      else: offenders
  end

  defp blank?(nil), do: true
  defp blank?(v) when is_binary(v), do: String.trim(v) == ""
  defp blank?(_), do: false
end
