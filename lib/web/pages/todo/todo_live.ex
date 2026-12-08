defmodule Bonfire.UI.Coordination.TodoLive do
  use Bonfire.UI.Common.Web, :surface_live_view

  use AbsintheClient, schema: Bonfire.API.GraphQL.Schema, action: [mode: :internal]

  # alias Bonfire.UI.Coordination.ResourceWidget

  declare_nav_link(l("All tasks"),
    page: "todo",
    href: "/coordination/todo",
    icon: "carbon:task-asset-view"
  )

  on_mount {LivePlugs, [Bonfire.UI.Me.LivePlugs.LoadCurrentUser]}

  def mount(_params, _session, socket) do
    intents =
      intents(
        %{
          filters:
            Bonfire.UI.Coordination.ProcessLive.intent_filter_params(
              %{"action" => "work"},
              socket
            )
        },
        socket
      )

    {:ok,
     socket
     |> assign(
       page_title: l("All tasks"),
       page: "todo",
       selected_tab: "todo",
       intents: intents,
       #  create_object_type: :task,
       #  smart_input_prompt: l("Add a task"),
       sidebar_widgets: [
         users: [
           secondary: [
             {Bonfire.Tag.Web.WidgetTagsLive, []}
           ]
         ]
       ]
     )}
  end

  @intent_fields Bonfire.UI.Coordination.ProcessLive.intent_fields()
  # TODO: pagination with intentsPages
  # filter:{
  #   agent: "me",
  #   # provider: "me",
  #   # receiver: "me",
  #   status: "open"
  #   # startDate: nil,
  #   # endDate: nil,
  #   # action:"work",
  #   # finished: false,
  #   # tagIds: []
  # }
  @filters [
    "agent",
    "provider",
    "receiver",
    "status",
    "action",
    "start_date",
    "end_date",
    "finished",
    "tag_ids",
    "search_string"
  ]
  @graphql """
  query($filters: IntentFilterParams) {
    intents(filter: $filters, first: 200) {
      edges {
        node #{@intent_fields}
      }
    }
  }
  """
  def intents(params \\ %{}, socket),
    do: Bonfire.API.GraphQL.connection_nodes(liveql(socket, :intents, params))

  # TODO: unused, merged the filters from the params with extra ones
  # defp merge_filters(params, extra) do
  #   Map.merge(filter_filters(params), extra)
  #   |> debug()
  # end

  # TODO: unused, only merge_filters (commented out) called it
  # defp filter_filters(params) do
  #   params
  #   |> Map.filter(fn
  #     {_, ""} -> false
  #     {name, _} when name in @filters -> true
  #     _ -> false
  #   end)
  # end

  defp do_filter(
         %{
           "field" => field,
           "id" => value
         },
         socket
       ) do
    do_filter(Map.put(%{}, field, value), socket)
  end

  defp do_filter(attrs, socket) do
    debug(attrs)

    params =
      attrs
      |> Map.filter(fn
        {_, ""} -> false
        {name, _} when name in @filters -> true
        _ -> false
      end)
      # |> debug()
      |> URI.encode_query()

    {:noreply, patch_to(socket, current_url(socket) <> "?" <> params)}
  end

  def handle_event("filter", %{"_target" => ["search_string"]}, socket) do
    debug("ignore")
    {:noreply, socket}
  end

  def handle_event("filter", attrs, socket) do
    do_filter(attrs, socket)
  end

  def handle_event("search", attrs, socket) do
    do_filter(attrs, socket)
  end
end
