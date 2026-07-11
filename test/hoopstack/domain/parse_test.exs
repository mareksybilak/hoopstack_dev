defmodule Hoopstack.Domain.ParseTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.{Parse, RejectReason}

  test "a valid evaluation returns the decoded map" do
    assert Parse.parse(~s({"player": {"evaluation": {}}})) ==
             {:ok, %{"player" => %{"evaluation" => %{}}}}
  end

  test "a coach-only file is accepted" do
    assert {:ok, _} = Parse.parse(~s({"coach": {"evaluation": {}}}))
  end

  test "truncated json is rejected as :not_json" do
    assert {:reject, %RejectReason{code: :not_json}} =
             Parse.parse(~s({"player": {"evaluation": ))
  end

  test "a json array is rejected as :not_object with the canvas message" do
    assert {:reject, %RejectReason{code: :not_object, message: msg}} = Parse.parse("[1, 2, 3]")
    assert msg == "This is a JSON array; an evaluation must be an object."
  end

  test "an object without player or coach is not an evaluation" do
    assert {:reject, %RejectReason{code: :not_evaluation, message: msg}} =
             Parse.parse(~s({"team": {"name": "Lakers"}}))

    assert msg =~ "player" and msg =~ "coach"
  end

  test "empty input is rejected as :not_json" do
    assert {:reject, %RejectReason{code: :not_json}} = Parse.parse("")
  end
end
