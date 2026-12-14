rex.action{
  name = "sesh",
  title = "Open Sesh",
  run = function()
    assert(rex.session.new_layer{
      bounds = { 1/6, 1/6, 2/3, 2/3 },
      focus = true,
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        options = {
          shell = "none",
          command = { "nu", "-l", "-c", "~/projects/sesh/default/target/release/sesh tui" },
        },
      },
    })
  end,
}

rex.action{
  name = "last_session",
  title = "Switch to Last Session",
  run = function(ctx)
    local result = assert(rex.call("focus_history.reverse", {
      not_session_id = ctx.session_id,
    }))
    if result.reversed then
      rex.client.queue("session.select", { session_id = result.session_id })
    end
  end,
}

rex.action{
  name = "last_tab",
  title = "Switch to Last Tab",
  run = function(ctx)
    local view = assert(rex.session.view{})
    assert(rex.call("focus_history.reverse", {
      session_id = ctx.session_id,
      not_window_id = view.active_window_id,
    }))
  end,
}

rex.bind("cmd+o", "sesh")
rex.bind("alt+`", "last_session")
rex.bind("alt+enter", "last_tab")
