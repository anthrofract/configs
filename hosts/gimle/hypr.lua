hl.workspace_rule({ workspace = "2", persistent = true })

hl.on("hyprland.start", function()
  hl.exec_cmd("uwsm app -- com.mitchellh.ghostty.desktop", { workspace = "2 silent" })
end)
