defmodule Bonfire.UI.Coordination.Test.ConnHelpers do
  import Phoenix.ConnTest
  # alias CommonsPub.Accounts

  ### conn

  def session_conn(conn \\ build_conn()), do: Plug.Test.init_test_session(conn, %{})
end
