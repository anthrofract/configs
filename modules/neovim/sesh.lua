local api = vim.api
local sesh = vim.fn.expand("~/projects/sesh/target/release/sesh")
local watcher

local function tabs_by_path()
  local current = api.nvim_get_current_tabpage()
  local tabs = {}
  for nr, tab in ipairs(api.nvim_list_tabpages()) do
    local path = vim.fn.getcwd(-1, nr)
    if not tabs[path] or tab == current then
      tabs[path] = tab
    end
  end
  return tabs
end

local function open_tab(path, index, tab)
  if tab then
    api.nvim_set_current_tabpage(tab)
    if vim.fn.tabpagenr() ~= index then
      vim.cmd.tabmove(index - 1)
    end
  else
    vim.cmd((index - 1) .. "tabnew")
    tab = api.nvim_get_current_tabpage()
  end
  vim.cmd("tcd " .. vim.fn.fnameescape(path))
  vim.t.tabname = vim.fn.fnamemodify(path, ":t")
  return tab
end

local function open_task_tab(path, index, tab)
  local task = open_tab(path, index, tab)
  if vim.bo.buftype == "" and api.nvim_buf_get_name(0) == "" and not vim.bo.modified then
    require("oil").open(".")
  end
  return task
end

local function sync_workspaces(session)
  local current = api.nvim_get_current_tabpage()
  local tabs = tabs_by_path()
  local task = open_task_tab(session.path, 1, tabs[session.path])
  local focus
  for i, repo in ipairs(session.repos) do
    local tab = open_tab(repo.path, i + 1, tabs[repo.path])
    require("majjit").open()
    if not focus or tab == current then
      focus = tab
    end
  end
  api.nvim_set_current_tabpage(focus or task)
  for nr = vim.fn.tabpagenr("$"), #session.repos + 2, -1 do
    vim.cmd.tabclose(nr)
  end
end

local function update_workspaces(session, repos)
  if vim.deep_equal(session.repos, repos) then
    return
  end
  local current = api.nvim_get_current_tabpage()
  local tabs = tabs_by_path()
  local dropped = {}
  for _, repo in ipairs(session.repos) do
    dropped[repo.path] = true
  end

  -- Insert after the nearest open workspace, skipping tabs the user closed
  local previous = tabs[session.path]
  for _, repo in ipairs(repos) do
    local tab = tabs[repo.path]
    if not tab and not dropped[repo.path] then
      local index = previous and api.nvim_tabpage_get_number(previous) + 1 or 1
      tab = open_tab(repo.path, index)
      require("majjit").open()
    end
    previous = tab or previous
    dropped[repo.path] = nil
  end
  for nr = vim.fn.tabpagenr("$"), 1, -1 do
    if dropped[vim.fn.getcwd(-1, nr)] then
      if vim.fn.tabpagenr("$") == 1 then
        open_task_tab(session.path, 2)
      end
      vim.cmd.tabclose(nr)
    end
  end
  if api.nvim_tabpage_is_valid(current) then
    api.nvim_set_current_tabpage(current)
  end
  session.repos = repos
end

local function watch_workspaces(session)
  local watch = assert(vim.uv.new_fs_event())
  watcher = watch
  local pending
  local function refresh()
    if watch ~= watcher then
      return
    end
    local request = pending
    vim.system(
      { sesh, "show", session.id },
      { text = true },
      vim.schedule_wrap(function(result)
        if watch == watcher and request == pending and result.code == 0 then
          update_workspaces(session, vim.json.decode(result.stdout).repos)
        end
      end)
    )
  end

  assert(watch:start(
    session.path,
    {},
    vim.schedule_wrap(function(err, _, events)
      if watch ~= watcher or err or not events.rename then
        return
      end

      -- Close vanished workspaces before Majjit tries to refresh them
      update_workspaces(
        session,
        vim.tbl_filter(function(repo)
          return vim.uv.fs_stat(repo.path) ~= nil
        end, session.repos)
      )

      -- Let jj initialize new checkouts and coalesce bursts of directory changes
      if pending and not pending:is_closing() then
        pending:close()
      end
      pending = vim.defer_fn(refresh, 250)
    end)
  ))
end

api.nvim_create_user_command("SeshWorkspaces", function()
  local result = vim.system({ sesh, "show" }, { text = true }):wait()
  if result.code ~= 0 then
    vim.notify(vim.trim(result.stderr), vim.log.levels.ERROR)
    return
  end

  if watcher then
    watcher:close()
    watcher = nil
  end
  local session = vim.json.decode(result.stdout)
  if session.type == "default" then
    require("majjit").open()
    return
  end
  watch_workspaces(session)
  sync_workspaces(session)
end, {})
