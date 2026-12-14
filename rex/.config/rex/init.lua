-- Migrated tmux bindings. cmd+k keeps Rex's session picker.
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
rex.bind("ctrl+a>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+a>-", "pane.split", { direction = "down" })

rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+a>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")

rex.bind("ctrl+a>j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("repeat/j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("ctrl+a>k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("repeat/k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("ctrl+a>h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("repeat/h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("ctrl+a>l", "pane.resize", { amount = 5, direction = "right" })
rex.bind("repeat/l", "pane.resize", { amount = 5, direction = "right" })
rex.bind("ctrl+a>m", "pane.zoom")
rex.bind("repeat/m", "pane.zoom")
rex.bind("ctrl+a>r", "client.config.reload")
rex.bind("ctrl+a>x", "pane.close")
rex.bind("ctrl+a>c", "client.tab.new")
rex.bind("ctrl+a>n", "client.tab.next")
rex.bind("ctrl+a>p", "client.tab.previous")
rex.bind("ctrl+a>,", "client.tab.rename")
rex.bind("ctrl+a>shift+4", "session.rename")

-- Select tabs by number with the tmux prefix; Rex defaults remain available.
rex.bind("ctrl+a>1", "client.tab.goto", { index = 1 })
rex.bind("ctrl+a>2", "client.tab.goto", { index = 2 })
rex.bind("ctrl+a>3", "client.tab.goto", { index = 3 })
rex.bind("ctrl+a>4", "client.tab.goto", { index = 4 })
rex.bind("ctrl+a>5", "client.tab.goto", { index = 5 })
rex.bind("ctrl+a>6", "client.tab.goto", { index = 6 })
rex.bind("ctrl+a>7", "client.tab.goto", { index = 7 })
rex.bind("ctrl+a>8", "client.tab.goto", { index = 8 })
rex.bind("ctrl+a>9", "client.tab.goto", { index = 9 })

-- Focus panes with Vim-style directional keys.
rex.bind("ctrl+h", "pane.focus", { direction = "left" })
rex.bind("ctrl+j", "pane.focus", { direction = "down" })
rex.bind("ctrl+k", "pane.focus", { direction = "up" })
rex.bind("ctrl+l", "pane.focus", { direction = "right" })

-- sesh-style session & zoxide directory picker (Ctrl+a -> Shift+K).
local function exec_lines(bins, args)
  for _, bin in ipairs(bins) do
    local argv = { bin }
    for _, a in ipairs(args) do
      table.insert(argv, a)
    end
    local res = rex.exec(argv, { timeout = 5 })
    if res ~= nil then
      if not res.ok then return {} end
      local lines = {}
      for line in res.stdout:gmatch("[^\r\n]+") do
        if line ~= "" then
          table.insert(lines, line)
        end
      end
      return lines
    end
  end
  return {}
end

local function query_zoxide()
  return exec_lines(
    { "zoxide", "/opt/homebrew/bin/zoxide", "/usr/local/bin/zoxide" },
    { "query", "-l" }
  )
end

local function find_home_dirs(home)
  if home == "" then return {} end
  return exec_lines(
    { "fd", "/opt/homebrew/bin/fd", "/usr/local/bin/fd" },
    { "-H", "-d", "2", "-t", "d", "-E", ".Trash", ".", home }
  )
end

local function basename(path)
  local trimmed = path:gsub("/+$", "")
  if trimmed == "" then return "/" end
  return trimmed:match("([^/]+)$") or trimmed
end

local function shorten_home(path, home)
  if home ~= "" and path:sub(1, #home) == home then
    local rest = path:sub(#home + 1)
    if rest == "" or rest:sub(1, 1) == "/" then
      return "~" .. rest
    end
  end
  return path
end

local function open_or_switch_dir(dir, sessions_by_label)
  local clean_dir = dir:gsub("/+$", "")
  if clean_dir == "" then clean_dir = "/" end
  local label = basename(clean_dir)
  if sessions_by_label[label] ~= nil then
    rex.client.queue("session.select", { session_id = sessions_by_label[label] })
    return
  end

  local created, err = rex.call("session.create", {
    label = label,
    initial_windows = {
      {
        layout = rex.layout.block{
          flavor  = "com.superlogical.terminal.shell",
          options = { cwd = clean_dir },
        },
      },
    },
  })
  if err ~= nil then error(err, 0) end
  rex.client.queue("session.select", { session_id = created.session_id })
end

rex.action{
  name        = "session_picker",
  title       = "Switch or Open Session…",
  description = "Pick an existing Rex session or open a zoxide/fd directory as a new session.",
  category    = "Session",
  keywords    = "sesh zoxide fd project session switch",
  run         = function(ctx)
    local items = {}
    local sessions_by_label = {}

    local list, list_err = rex.call("session.list", {})
    if list_err == nil and list ~= nil and list.sessions ~= nil then
      for _, s in ipairs(list.sessions) do
        local label = s.label or s.session_id
        sessions_by_label[label] = s.session_id
        table.insert(items, {
          id     = "session:" .. s.session_id,
          title  = label,
          icon   = "terminal",
          detail = (s.session_id == ctx.session_id) and "current" or "session",
        })
      end
    end

    table.insert(items, {
      id       = "action:find_dir",
      title    = "Find directory under ~…",
      subtitle = "Search with fd (depth 2)",
      icon     = "plus",
      detail   = "fd",
    })

    local home = os.getenv("HOME") or ""
    local seen_dirs = {}
    for _, dir in ipairs(query_zoxide()) do
      if #items >= 2000 then break end
      if not seen_dirs[dir] then
        seen_dirs[dir] = true
        table.insert(items, {
          id       = "dir:" .. dir,
          title    = basename(dir),
          subtitle = shorten_home(dir, home),
          icon     = "folder",
          detail   = "zoxide",
        })
      end
    end

    local choice, why, detail = rex.ui.pick{
      title       = "Sessions & Projects",
      placeholder = "Filter sessions or zoxide directories…",
      items       = items,
    }
    if choice == nil then
      if why ~= "cancelled" then
        rex.log("warn", "session_picker: " .. tostring(why) .. " " .. tostring(detail or ""))
      end
      return
    end

    if choice == "action:find_dir" then
      local fd_items = {}
      local seen_fd = {}
      for _, dir in ipairs(find_home_dirs(home)) do
        if #fd_items >= 2000 then break end
        local clean = dir:gsub("/+$", "")
        if clean ~= "" and not seen_fd[clean] then
          seen_fd[clean] = true
          table.insert(fd_items, {
            id       = clean,
            title    = basename(clean),
            subtitle = shorten_home(clean, home),
            icon     = "folder",
          })
        end
      end

      local picked_dir, fd_why, fd_detail = rex.ui.pick{
        title       = "Find Directory (~)",
        placeholder = "Filter directories under ~…",
        items       = fd_items,
      }
      if picked_dir == nil then
        if fd_why ~= "cancelled" then
          rex.log("warn", "session_picker(fd): " .. tostring(fd_why) .. " " .. tostring(fd_detail or ""))
        end
        return
      end

      open_or_switch_dir(picked_dir, sessions_by_label)
      return
    end

    if choice:sub(1, 8) == "session:" then
      rex.client.queue("session.select", { session_id = choice:sub(9) })
      return
    end

    if choice:sub(1, 4) == "dir:" then
      open_or_switch_dir(choice:sub(5), sessions_by_label)
    end
  end,
}

rex.bind("ctrl+a>shift+k", "session_picker")

rex.action{
  name        = "session_close_picker",
  title       = "Close Sessions…",
  description = "Select one or more Rex sessions to close.",
  category    = "Session",
  keywords    = "session close kill destroy remove",
  run         = function(ctx)
    local list, list_err = rex.call("session.list", {})
    if list_err ~= nil then error(list_err, 0) end
    if list == nil or list.sessions == nil or #list.sessions == 0 then return end

    local items = {}
    for _, s in ipairs(list.sessions) do
      table.insert(items, {
        id     = s.session_id,
        title  = s.label or s.session_id,
        icon   = "terminal",
        detail = (s.session_id == ctx.session_id) and "current" or "session",
      })
    end

    local selected, why, detail = rex.ui.pick{
      title       = "Close Sessions",
      placeholder = "Select sessions to close (Cmd+Return to confirm)…",
      multiple    = true,
      confirm     = "Close",
      items       = items,
    }
    if selected == nil or #selected == 0 then
      if why ~= nil and why ~= "cancelled" then
        rex.log("warn", "session_close_picker: " .. tostring(why) .. " " .. tostring(detail or ""))
      end
      return
    end

    for _, sid in ipairs(selected) do
      rex.call("session.attach", { session_id = sid })
      local _, err = rex.call("session.destroy", { session_id = sid })
      if err ~= nil then
        rex.log("warn", "session_close_picker: failed to destroy " .. sid .. ": " .. tostring(err))
      end
    end
  end,
}

rex.bind("ctrl+a>shift+x", "session_close_picker")
