defmodule Hoopstack.ConfigTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Config

  defp prod(overrides) do
    Map.merge(
      %{
        "SECRET_KEY_BASE" => String.duplicate("a", 64),
        "HOOPSTACK_COACH_USERNAME" => "a-real-coach",
        "HOOPSTACK_COACH_PASSWORD" => "a-real-password",
        "HOOPSTACK_PUBLIC_BASE_URL" => "https://hoopstack.example.com",
        "DATABASE_URL" => "ecto://u:p@db/hoopstack"
      },
      overrides
    )
  end

  test "a fully-configured production env passes" do
    assert Config.validate!(prod(%{}), :prod) == :ok
  end

  test "non-production is always a no-op, even with an empty env" do
    assert Config.validate!(%{}, :dev) == :ok
    assert Config.validate!(%{}, :test) == :ok
  end

  test "production refuses a missing secret key base" do
    assert_raise RuntimeError, ~r/SECRET_KEY_BASE/, fn ->
      Config.validate!(prod(%{"SECRET_KEY_BASE" => ""}), :prod)
    end
  end

  test "production refuses a localhost public base url" do
    assert_raise RuntimeError, ~r/HOOPSTACK_PUBLIC_BASE_URL/, fn ->
      Config.validate!(prod(%{"HOOPSTACK_PUBLIC_BASE_URL" => "http://localhost:4000"}), :prod)
    end
  end

  test "production refuses a sqlite database url" do
    assert_raise RuntimeError, ~r/DATABASE_URL/, fn ->
      Config.validate!(prod(%{"DATABASE_URL" => "sqlite:///x.db"}), :prod)
    end
  end

  test "production refuses a coach password over bcrypt's 72-byte limit" do
    assert_raise RuntimeError, ~r/HOOPSTACK_COACH_PASSWORD/, fn ->
      Config.validate!(prod(%{"HOOPSTACK_COACH_PASSWORD" => String.duplicate("x", 73)}), :prod)
    end
  end

  test "every offending variable is named at once" do
    error =
      assert_raise RuntimeError, fn ->
        Config.validate!(
          prod(%{"SECRET_KEY_BASE" => "", "HOOPSTACK_COACH_PASSWORD" => ""}),
          :prod
        )
      end

    assert error.message =~ "SECRET_KEY_BASE"
    assert error.message =~ "HOOPSTACK_COACH_PASSWORD"
  end
end
