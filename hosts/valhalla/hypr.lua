hl.monitor({ output = "desc:Samsung Electric Company Odyssey G8", mode = "highrr", position = "auto", scale = 1.25, vrr = 0 })

for _, workspace in ipairs({ "1", "2", "3", "4", "5", "6" }) do
  hl.workspace_rule({ workspace = workspace, persistent = true })
end

hl.on("hyprland.start", function()
  hl.exec_cmd("uwsm app -- helium.desktop")
  hl.exec_cmd("uwsm app -- com.mitchellh.ghostty.desktop", { workspace = "2 silent" })
  hl.exec_cmd("uwsm app -- slack.desktop", { workspace = "3 silent" })
  hl.exec_cmd("uwsm app -- fastmail.desktop", { workspace = "4 silent" })
  hl.exec_cmd("uwsm app -- signal.desktop", { workspace = "4 silent" })
  hl.exec_cmd("uwsm app -- spotify.desktop", { workspace = "5 silent" })
  hl.exec_cmd("uwsm app -- ~/bin/unlock-keepass ~/keepass/main.kdbx", { workspace = "6 silent" })
end)
