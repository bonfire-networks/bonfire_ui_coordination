defmodule Bonfire.UI.Coordination.HostileTextRenderTest do
  @moduledoc """
  Names and notes of tasks and processes are written by users and kept as received, so they must never come out as raw HTML.
  """
  use Bonfire.UI.Coordination.ConnCase, async: false
  use Surface.LiveViewTest

  @moduletag :ui

  alias Bonfire.UI.Coordination.ProcessInfoLive
  alias Bonfire.UI.Coordination.TaskHeroLive

  @payload "<img src=x onerror=alert(1)>"

  defp live_onerror?(html), do: html =~ ~r/<img[^>]*onerror/i

  defp render_process_info(process) do
    assigns = %{process: process}

    render_surface do
      ~F"""
      <ProcessInfoLive process={@process} />
      """
    end
  end

  defp task(attrs) do
    Map.merge(
      %{
        id: Needle.UID.generate(),
        name: "Fix the gate",
        note: nil,
        finished: false,
        output_of: %{id: Needle.UID.generate(), name: "Chores"}
      },
      attrs
    )
  end

  defp render_task_hero(task) do
    assigns = %{task: task}

    render_surface do
      ~F"""
      <TaskHeroLive task={@task} />
      """
    end
  end

  describe "process info" do
    test "a hostile note renders without a live onerror" do
      refute live_onerror?(render_process_info(%{finished: false, note: @payload}))
    end

    test "a plain note is shown (control)" do
      assert render_process_info(%{finished: false, note: "Bring gloves"}) =~ "Bring gloves"
    end
  end

  describe "task hero" do
    test "a hostile task name and list name render without a live onerror" do
      refute live_onerror?(render_task_hero(task(%{name: @payload})))

      refute live_onerror?(
               render_task_hero(task(%{output_of: %{id: Needle.UID.generate(), name: @payload}}))
             )
    end

    test "plain names are shown (control)" do
      html = render_task_hero(task(%{}))
      assert html =~ "Fix the gate"
      assert html =~ "Chores"
    end
  end
end
