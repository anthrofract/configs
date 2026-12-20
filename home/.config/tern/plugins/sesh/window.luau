--!strict

local CSS = [[
.tn-pane.pip.pip-focus {
  left: 17% !important;
  top: 17% !important;
  width: 66% !important;
  height: 66% !important;
}
]]

local sesh_pane: number? = nil

tern.on("focus", function(ev, _cx)
  tern.css("sesh", if ev.pane == sesh_pane then CSS else "")
end)

tern.on("pane_closed", function(ev, _cx)
  if ev.pane == sesh_pane then
    sesh_pane = nil
    tern.css("sesh", "")
  end
end)

tern.command({
  id = "open",
  title = "Open Sesh",
  run = function(cx)
    local owner = cx.session:focused()
    if not owner then
      return
    end
    local pane = cx.layout:split(owner, "right", {
      command = "~/projects/sesh/default/target/release/sesh tui",
    })
    if pane and cx.layout:float(pane, owner, "br", { size = { 0.66, 0.66 } }) then
      sesh_pane = pane
      tern.css("sesh", CSS)
      cx.layout:focus(pane)
    end
  end,
})
