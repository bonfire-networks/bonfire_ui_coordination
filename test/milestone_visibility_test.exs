defmodule Bonfire.UI.Coordination.MilestoneVisibilityTest do
  @moduledoc """
  A milestone made from the milestones page's composer gets the maker's general default boundary, so with a public default another user sees it, and with a local default a remote person does not.
  """
  use Bonfire.UI.Coordination.ConnCase, async: false

  import Ecto.Query
  import PhoenixTest

  alias Bonfire.Common.Settings
  alias ValueFlows.Process.Processes

  @composer_type "Bonfire.UI.ValueFlows.CreateProcessLive"

  setup do
    Tesla.Mock.mock(fn env -> ActivityPub.Test.HttpRequestMock.request(env) end)
    :ok
  end

  defp user_with_default(account, preset) do
    user = fake_user!(account)

    {:ok, _} =
      Settings.put([:bonfire_boundaries, :default_boundary_preset], preset,
        current_user: user,
        scope: :user
      )

    Bonfire.Common.Repo.maybe_preload(user, :settings, force: true)
  end

  # the page's composer, switched to the milestone form and submitted as it comes
  defp create_milestone(account, user, name) do
    conn(user: user, account: account)
    |> visit("/coordination/milestones")
    |> wait_async()
    |> unwrap(fn view ->
      composer = Bonfire.UI.Common.Testing.Helpers.composer_view(view)

      composer
      |> Phoenix.LiveViewTest.with_target("#smart_input")
      |> Phoenix.LiveViewTest.render_click("Bonfire.UI.Common.SmartInput:select_smart_input", %{
        "opts" => Jason.encode!(%{open: true}),
        "component" => @composer_type
      })

      composer
      |> Phoenix.LiveViewTest.form("form[phx-submit='ValueFlows.Process:create']", %{
        "process" => %{"name" => name}
      })
      |> Phoenix.LiveViewTest.render_submit()

      # the form redirects to the new process, which is not what is under test
      ""
    end)
  end

  defp process_named(name),
    do: Bonfire.Common.Config.repo().one!(from(p in ValueFlows.Process, where: p.name == ^name))

  test "a milestone made with a public default is listed for another user" do
    account = fake_account!()
    me = user_with_default(account, :public)
    other_account = fake_account!()
    other = fake_user!(other_account)

    create_milestone(account, me, "Public milestone")

    assert Bonfire.Boundaries.can?(other, :read, process_named("Public milestone"))

    conn(user: other, account: other_account)
    |> visit("/coordination/milestones")
    |> assert_has("*", text: "Public milestone")
  end

  test "a process made with no boundary is not visible to a remote person (control)" do
    account = fake_account!()
    me = user_with_default(account, :public)
    remote = Bonfire.Social.Fake.fake_remote_user!()

    {:ok, process} = Processes.create(me, %{name: "Bare process"})

    assert Bonfire.Boundaries.can?(me, :read, process)
    refute Bonfire.Boundaries.can?(remote, :read, process)
  end

  test "a milestone made with a local default is not visible to a remote person" do
    account = fake_account!()
    me = user_with_default(account, :local)
    remote = Bonfire.Social.Fake.fake_remote_user!()

    create_milestone(account, me, "Local milestone")
    process = process_named("Local milestone")

    assert Bonfire.Boundaries.can?(fake_user!(account), :read, process)
    refute Bonfire.Boundaries.can?(remote, :read, process)
  end
end
