defmodule Bonfire.UI.Coordination.PrivateProcessTest do
  @moduledoc """
  A process made with no boundary is private: its creator sees its list page, and another user or a guest does not. A public process is seen by the other user and by a guest.
  """
  use Bonfire.UI.Coordination.ConnCase, async: false

  import PhoenixTest
  import ValueFlows.Simulate, only: [fake_process!: 2]

  setup do
    account = fake_account!()
    me = fake_user!(account)
    other_account = fake_account!()
    other = fake_user!(other_account)

    {:ok, me: me, account: account, other: other, other_account: other_account}
  end

  test "the creator sees their private process (control)", %{me: me, account: account} do
    process = fake_process!(me, %{name: "Creators private list", to_boundaries: nil})

    conn(user: me, account: account)
    |> visit("/coordination/list/#{process.id}")
    |> assert_has("*", text: "Creators private list")
  end

  test "another user and a guest see a public process (control)", %{
    me: me,
    other: other,
    other_account: other_account
  } do
    process = fake_process!(me, %{name: "Shared public list", to_boundaries: "public"})

    conn(user: other, account: other_account)
    |> visit("/coordination/list/#{process.id}")
    |> assert_has("*", text: "Shared public list")

    build_conn()
    |> visit("/coordination/list/#{process.id}")
    |> assert_has("*", text: "Shared public list")
  end

  test "another user does not see a private process", %{
    me: me,
    other: other,
    other_account: other_account
  } do
    process = fake_process!(me, %{name: "Hidden private list", to_boundaries: nil})

    conn(user: other, account: other_account)
    |> visit("/coordination/list/#{process.id}")
    |> refute_has("*", text: "Hidden private list")
  end

  test "a guest does not see a private process", %{me: me} do
    process = fake_process!(me, %{name: "Hidden private list", to_boundaries: nil})

    build_conn()
    |> visit("/coordination/list/#{process.id}")
    |> refute_has("*", text: "Hidden private list")
  end
end
