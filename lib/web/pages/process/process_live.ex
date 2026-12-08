defmodule Bonfire.UI.Coordination.ProcessLive do
  use Bonfire.UI.Common.Web, :surface_live_view
  # use Surface.LiveView
  use AbsintheClient, schema: Bonfire.API.GraphQL.Schema, action: [mode: :internal]

  # alias Bonfire.UI.Coordination.ResourceWidget

  on_mount {LivePlugs, [Bonfire.UI.Me.LivePlugs.LoadCurrentUser]}

  def mount(%{"id" => id} = _params, _session, socket) do
    # TODO: the open and closed tabs need a `finished` filter, which vf-graphql's `ProcessIntentFilterParams` does not have, so the page lists every intent of the process: `%{intent_filter: %{"status" => "open"}}`
    process = process_filtered(%{id: id}, socket)

    debug(process: process)

    {:ok,
     socket
     |> assign_global(category_link_prefix: "/coordination/tasks?tag_ids[]=")
     |> assign(
       page_title: e(process, :name, nil) || l("List"),
       page: "process",
       selected_tab: "open",
       #  create_object_type: :task,
       #  smart_input_opts: %{prompt: l("New task")},
       #  without_sidebar: true,
       process: process,
       #  reply_to_id: process,
       context_id: id(process),
       sidebar_widgets: [
         users: [
           secondary: [
             {Bonfire.Tag.Web.WidgetTagsLive, []}
           ]
         ],
         guests: [
           secondary: nil
         ]
       ]
     )}
  end

  @quantity_fields """
  {
    has_numerical_value
    has_unit {
      label
      symbol
    }
  }
  """

  @resource_fields """
  {
    __typename
    id
    name
    note
    image
    onhand_quantity #{@quantity_fields}
    accounting_quantity #{@quantity_fields}
  }
  """

  @intent_fields """
  {
    __typename
    id
    name
    note
    due
    finished
    context: in_scope_of
    available_quantity #{@quantity_fields}
    resource_quantity #{@quantity_fields}
    effort_quantity #{@quantity_fields}
    provider {
      id
      name
      display_username
      image
    }
    receiver {
      id
      name
      display_username
      image
    }
    resource_inventoried_as #{@resource_fields}
  }
  """
  def intent_fields, do: @intent_fields

  @doc """
  vf-graphql's `IntentFilterParams` (the `filter` of `intents`) from the filters of the tasks pages, which come from the URL with string keys, `"me"` standing for the signed-in user.

  Two of the page's filters have no vf-graphql param: `tag_ids` is left out, and `agent` (the provider or the receiver) is narrowed to the provider.
  """
  def intent_filter_params(filters, socket) do
    me = fn
      "me" -> current_user_id(socket)
      id -> id
    end

    ids = fn value -> value |> List.wrap() |> Enum.map(me) end

    Enum.reduce(filters, %{}, fn
      {"search_string", text}, acc -> Map.put(acc, "searchString", text)
      {"provider", id}, acc -> Map.put(acc, "providerId", ids.(id))
      {"receiver", id}, acc -> Map.put(acc, "receiverId", ids.(id))
      {"agent", id}, acc -> Map.put_new(acc, "providerId", ids.(id))
      {"action", action}, acc -> Map.put(acc, "action", List.wrap(action))
      {"start_date", date}, acc -> Map.put(acc, "startDate", date)
      {"end_date", date}, acc -> Map.put(acc, "endDate", date)
      {"finished", finished}, acc -> Map.put(acc, "finished", finished in [true, "true"])
      {"status", "open"}, acc -> Map.put_new(acc, "finished", false)
      {"status", "closed"}, acc -> Map.put_new(acc, "finished", true)
      _, acc -> acc
    end)
  end

  @graphql """
  query($id: ID, $intent_filter: ProcessIntentFilterParams) {
    process(id: $id) {
     __typename
     id
      name
      note
      has_end
      finished
      working_agents {
        __typename
        id
        name
        image
      }
      intended_inputs(filter: $intent_filter) #{@intent_fields}
      intended_outputs(filter: $intent_filter) #{@intent_fields}
    }
  }
  """

  def process(params \\ %{}, socket), do: liveql(socket, :process, params)
  def process_filtered(params \\ %{}, socket), do: liveql(socket, :process, params)

  def handle_params(%{"filter" => status}, _, %{assigns: %{process: process}} = socket) do
    # TODO: the tab's `status` has no vf-graphql filter (see `mount/3`), so only the selected tab changes: `intent_filter: %{"status" => status}`
    process = process_filtered(%{id: process.id}, socket)
    {:noreply, socket |> assign(process: process, selected_tab: status)}
  end

  def handle_params(_params, _attrs, socket), do: {:noreply, socket}

  def handle_event(
        "search",
        %{"key" => "Enter", "value" => search_term},
        %{assigns: %{process: process}} = socket
      ) do
    process =
      process_filtered(%{id: process.id, intent_filter: %{"searchString" => search_term}}, socket)

    {:noreply, socket |> assign(process: process)}
  end

  def handle_event("search", _attrs, socket) do
    {:noreply, socket}
  end
end
