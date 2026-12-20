rex.action{
  name = "sesh",
  title = "Open Sesh",
  run = function(ctx)
    local shell = "com.superlogical.terminal.shell"
    local command = "~/projects/sesh/default/target/release/sesh tui"
    local session_id = ctx.session_id
    if not session_id then
      local picker = assert(rex.call("session.create", {
        label = "Sesh",
        initial_windows = { { layout = rex.layout.block{ flavor = shell } } },
      }))
      session_id = picker.session_id

      -- Selecting from the action can race Rune's session list update
      command = ([[
        let picker = '%s'
        try {
          rex -C '%s' do session.select $"session_id=($picker)"
          %s
        } finally {
          exec rex kill $picker
        }
      ]]):format(session_id, ctx.client_id, command)
    end

    local layer, err = rex.session.new_layer{
      session_id = session_id,
      bounds = { 1/6, 1/6, 2/3, 2/3 },
      focus = true,
      layout = rex.layout.block{
        flavor = shell,
        options = {
          shell = "none",
          command = { "nu", "-l", "-c", command },
        },
      },
    }
    if not layer and not ctx.session_id then
      rex.call("session.destroy", { session_id = session_id })
    end
    assert(layer, err)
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
