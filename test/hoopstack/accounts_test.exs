defmodule Hoopstack.AccountsTest do
  use Hoopstack.DataCase, async: true

  alias Hoopstack.Accounts
  alias Hoopstack.Accounts.Coach

  setup do
    # Seed reads app env; pin known values for the test.
    Application.put_env(:hoopstack, :coach_username, "coach")
    Application.put_env(:hoopstack, :coach_password, "hoopstack")
    :ok
  end

  test "seed_coach! creates the coach once and is idempotent" do
    assert :ok = Accounts.seed_coach!()
    assert :ok = Accounts.seed_coach!()
    assert [%Coach{username: "coach"}] = Repo.all(Coach)
  end

  test "seed_coach! rotates the stored hash when the env password changes" do
    # Restore promptly: env is global and other async modules seed from it.
    on_exit(fn -> Application.put_env(:hoopstack, :coach_password, "hoopstack") end)

    Accounts.seed_coach!()
    Application.put_env(:hoopstack, :coach_password, "new-rotated-password")
    assert :ok = Accounts.seed_coach!()

    assert {:ok, _} = Accounts.authenticate("coach", "new-rotated-password")
    assert :error = Accounts.authenticate("coach", "hoopstack")
  end

  test "the seeded password is hashed, not stored in the clear" do
    Accounts.seed_coach!()
    coach = Repo.one!(Coach)
    refute coach.password_hash == "hoopstack"
    assert String.starts_with?(coach.password_hash, "$2")
  end

  test "authenticate accepts the right password" do
    Accounts.seed_coach!()
    assert {:ok, %Coach{username: "coach"}} = Accounts.authenticate("coach", "hoopstack")
  end

  test "authenticate rejects a wrong password and an unknown user identically" do
    Accounts.seed_coach!()
    assert :error = Accounts.authenticate("coach", "wrong")
    assert :error = Accounts.authenticate("nobody", "hoopstack")
  end

  test "authenticate spends bcrypt time on an unknown user too (no username oracle)" do
    Accounts.seed_coach!()

    known = time_us(fn -> Accounts.authenticate("coach", "wrong") end)
    unknown = time_us(fn -> Accounts.authenticate("nobody", "wrong") end)

    # Generous: proves bcrypt ran on the unknown-user path, not microsecond parity.
    assert unknown > known / 4
  end

  defp time_us(fun) do
    {us, _} = :timer.tc(fun)
    us
  end
end
