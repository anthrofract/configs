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
local current_session: number? = nil
local previous_session: number? = nil

local function track_session(cx)
  local current = cx.sessions:current()
  if current_session ~= nil and current_session ~= current.id then
    previous_session = current_session
  end
  current_session = current.id
end

tern.on("window_start", function(cx)
  track_session(cx)
end)

tern.on("focus", function(ev, cx)
  tern.css("sesh", if ev.pane == sesh_pane then CSS else "")
  track_session(cx)
end)

tern.on("session_ended", function(ev, cx)
  if ev.session == previous_session then
    previous_session = nil
  end
  if ev.session == current_session then
    current_session = nil
    track_session(cx)
  end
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
    track_session(cx)
    local owner = cx.session:focused()
    if not owner then
      return
    end
    local pane = cx.layout:split(owner, "right", {
      command = "~/projects/sesh/target/release/sesh tui",
    })
    if pane and cx.layout:float(pane, owner, "br", { size = { 0.66, 0.66 } }) then
      sesh_pane = pane
      tern.css("sesh", CSS)
      cx.layout:focus(pane)
    end
  end,
})

tern.command({
  id = "last_session",
  title = "Switch to Last Session",
  run = function(cx)
    track_session(cx)
    local target = previous_session
    if target and target ~= current_session then
      cx.sessions:switch(target)
      track_session(cx)
    end
  end,
})
