-- Rex config migrated from tmux, Ghostty, Alacritty and iTerm2.
-- cmd+k keeps Rex's default (session picker), by choice.

---------------------------------------------------------------------------
-- tmux (~/.config/tmux/tmux.conf), prefix ctrl+a
---------------------------------------------------------------------------

-- tmux.conf:10  bind C-a send-prefix
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
-- tmux.conf:15  bind-key a send-prefix
rex.bind("ctrl+a>a", "pane.send_key", { key = "ctrl+a" })

-- tmux.conf:50  bind = select-layout tiled
rex.bind("ctrl+a>=", "pane.balance")
-- tmux.conf:53  bind N new-window
rex.bind("ctrl+a>shift+n", "client.tab.new")

-- tmux default  bind 1-9 select-window (base-index 1): tab N of the current
-- session. Rex's client.tab.goto counts tabs across all sessions instead.
rex.action{
  name  = "session_tab",
  title = "Go to Tab in This Session",
  args  = { index = "integer" },
  run   = function(ctx, args)
    if ctx.session_id == nil then error("session_tab: no session", 0) end
    local view, err = rex.session.view{ session_id = ctx.session_id }
    if view == nil then error(err, 0) end
    local w = (view.windows or {})[args.index]
    if w == nil then return end
    local _, ferr = rex.session.focus_window{ session_id = ctx.session_id, window_id = w.window_id }
    if ferr ~= nil then error(ferr, 0) end
    -- Also tell the app to show it, in case it doesn't follow the server.
    if ctx.client_id ~= nil then
      rex.client.queue("session.select", { session_id = ctx.session_id, window_id = w.window_id })
    end
  end,
}
for i = 1, 9 do
  rex.bind("ctrl+a>" .. i, "session_tab", { index = i })
end

-- tmux.conf:74  bind '"' split-window -v -c "#{pane_current_path}"
rex.bind("ctrl+a>shift+'", "pane.split", { direction = "down" })
-- tmux.conf:75  bind % split-window -h -c "#{pane_current_path}"
rex.bind("ctrl+a>shift+5", "pane.split", { direction = "right" })

-- Repeatable (bind -r) bindings: ctrl+a then r enters mode "repeat";
-- enter or escape leaves it.
rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+a>r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")

-- tmux.conf:69  bind -r H resize-pane -L 10
rex.bind("ctrl+a>shift+h", "pane.resize", { amount = 10, direction = "left" })
rex.bind("repeat/shift+h", "pane.resize", { amount = 10, direction = "left" })
-- tmux.conf:70  bind -r J resize-pane -D 10
rex.bind("ctrl+a>shift+j", "pane.resize", { amount = 10, direction = "down" })
rex.bind("repeat/shift+j", "pane.resize", { amount = 10, direction = "down" })
-- tmux.conf:71  bind -r K resize-pane -U 10
rex.bind("ctrl+a>shift+k", "pane.resize", { amount = 10, direction = "up" })
rex.bind("repeat/shift+k", "pane.resize", { amount = 10, direction = "up" })
-- tmux.conf:72  bind -r L resize-pane -R 10
rex.bind("ctrl+a>shift+l", "pane.resize", { amount = 10, direction = "right" })
rex.bind("repeat/shift+l", "pane.resize", { amount = 10, direction = "right" })

---------------------------------------------------------------------------
-- iTerm2 (com.googlecode.iterm2.plist, profile "Default", Keyboard Map)
-- Hex-code entries that send one control byte (action 11).
---------------------------------------------------------------------------

-- 0x32-0x40000 (ctrl+2) sends 0x00 (^@)
rex.bind("ctrl+2", "pane.send_key", { key = "ctrl+shift+2" })
-- 0x33-0x40000 (ctrl+3) sends 0x1b (esc)
rex.bind("ctrl+3", "pane.send_key", { key = "esc" })
-- 0x34-0x40000 (ctrl+4) sends 0x1c (^\)
rex.bind("ctrl+4", "pane.send_key", { key = "ctrl+\\" })
-- 0x35-0x40000 (ctrl+5) sends 0x1d (^])
rex.bind("ctrl+5", "pane.send_key", { key = "ctrl+]" })
-- 0x36-0x40000 (ctrl+6) sends 0x1e (^^)
rex.bind("ctrl+6", "pane.send_key", { key = "ctrl+shift+6" })
-- 0x37-0x40000 (ctrl+7) sends 0x1f (^_)
rex.bind("ctrl+7", "pane.send_key", { key = "ctrl+shift+-" })
-- 0x38-0x40000 (ctrl+8) sends 0x7f (DEL)
rex.bind("ctrl+8", "pane.send_key", { key = "backspace" })
-- 0x2d-0x40000 (ctrl+-) sends 0x1f (^_)
rex.bind("ctrl+-", "pane.send_key", { key = "ctrl+shift+-" })

---------------------------------------------------------------------------
-- Sessions: tmux-sessionizer / tmux-grep replacements
-- Project list comes from ~/.local/scripts/list-projects (shared with tmux).
---------------------------------------------------------------------------

local HOME = os.getenv("HOME")
local SHELL = "com.superlogical.terminal.shell"
local TERMINAL = "com.superlogical.terminal"

-- Same naming as tmux-sessionizer: basename, dots replaced by underscores.
local function session_name(dir)
  local base = (dir:gsub("/+$", "")):match("[^/]+$") or dir
  return (base:gsub("%.", "_"))
end

local function tilde(path)
  if path:sub(1, #HOME) == HOME then return "~" .. path:sub(#HOME + 1) end
  return path
end

-- Recently used sessions, newest first, one ID per line: the same file
-- rex-sessionizer keeps, so alt+b and ctrl+a g agree on which session was last.
-- The app doesn't tell the server when you change sessions in the sidebar
-- or with cmd+k, so only switches made by these actions are recorded.
local MRU_DIR = (os.getenv("XDG_STATE_HOME") or (HOME .. "/.local/state")) .. "/rex-sessionizer"
local MRU_FILE = MRU_DIR .. "/mru"

local function mru_read()
  local list, f = {}, io.open(MRU_FILE, "r")
  if f == nil then return list end
  for line in f:lines() do
    if line ~= "" then table.insert(list, line) end
  end
  f:close()
  return list
end

-- Move each ID to the front, in order, so the last one given ends up first.
local function mru_push(...)
  local list = mru_read()
  for i = 1, select("#", ...) do
    local id = select(i, ...)
    if id ~= nil and id ~= "" then
      for j = #list, 1, -1 do
        if list[j] == id then table.remove(list, j) end
      end
      table.insert(list, 1, id)
    end
  end
  while #list > 100 do table.remove(list) end
  rex.exec({ "mkdir", "-p", MRU_DIR }, { timeout = 5 })
  local tmp = MRU_FILE .. ".lua.tmp"
  local f = io.open(tmp, "w")
  if f == nil then return end
  f:write(table.concat(list, "\n"), "\n")
  f:close()
  os.rename(tmp, MRU_FILE)
end

local function sessions_by_label()
  local r, err = rex.call("session.list")
  if r == nil then error(err, 0) end
  local by_label = {}
  for _, s in ipairs(r.sessions or {}) do by_label[s.label] = s.session_id end
  return by_label
end

-- Switch the app to dir's session, creating it (a shell in dir) if needed.
-- from is the session being left, recorded as the last one for alt+b.
local function open_project(dir, from)
  local name = session_name(dir)
  local id = sessions_by_label()[name]
  if id == nil then
    local r, err = rex.call("session.create", {
      label = name,
      initial_windows = {
        { layout = rex.layout.block{ flavor = SHELL, options = { cwd = dir } } },
      },
    })
    if r == nil then error(err, 0) end
    id = r.session_id
  end
  mru_push(from, id)
  rex.client.queue("session.select", { session_id = id })
  return { session_id = id, label = name }
end

-- tmux.conf:55  bind f run-shell "tmux neww ~/.local/scripts/tmux-sessionizer"
rex.action{
  name        = "sessionizer",
  title       = "Open Project…",
  description = "Switch to a project's session, creating it if needed.",
  keywords    = "project session sessionizer tmux",
  args        = { dir = "string?" },
  run         = function(ctx, args)
    local dir = args.dir
    if dir == nil then
      local r, err = rex.exec({ HOME .. "/.local/scripts/list-projects" }, { timeout = 10 })
      if r == nil then error(err, 0) end
      local open = sessions_by_label()
      local running, rest, seen = {}, {}, {}
      for path in r.stdout:gmatch("[^\n]+") do
        if not seen[path] then
          seen[path] = true
          local name = session_name(path)
          local item = { id = path, title = name, subtitle = tilde(path), icon = "folder" }
          if open[name] then
            item.detail = "open"
            table.insert(running, item)
          else
            table.insert(rest, item)
          end
        end
      end
      for _, item in ipairs(rest) do table.insert(running, item) end
      dir = rex.ui.pick{ title = "Open project", placeholder = "Filter projects", items = running }
      if dir == nil then return end
    end
    return open_project(dir, ctx.session_id)
  end,
}

-- New: session for the git repo (or directory) of the focused pane.
rex.action{
  name        = "project_session",
  title       = "Session for Current Project",
  description = "Switch to the session for the focused pane's git repo, creating it if needed.",
  keywords    = "project session git repo",
  args        = { dir = "string?" },
  run         = function(ctx, args)
    local dir = args.dir
    if dir == nil then
      local r, err = rex.block.call(TERMINAL, "pwd", { block_id = ctx.block_id })
      if r == nil or r.pwd == nil or r.pwd == "" then
        error(err or "the focused pane hasn't reported its directory", 0)
      end
      dir = r.pwd:gsub("^file://[^/]*", "")
      dir = dir:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
    end
    local g = rex.exec({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { timeout = 5 })
    if g ~= nil and g.ok then dir = g.stdout:gsub("%s+$", "") end
    return open_project(dir, ctx.session_id)
  end,
}

-- tmux.conf:67  bind -r Q confirm-before -p "kill-session #S? (y/n)" kill-session
rex.action{
  name  = "kill_session",
  title = "Kill Session…",
  run   = function(ctx)
    local answer = rex.ui.pick{
      title = "Kill this session?",
      items = { { id = "no", title = "No" }, { id = "yes", title = "Yes, kill it" } },
    }
    if answer ~= "yes" then return end
    local _, err = rex.call("session.destroy", { session_id = ctx.session_id })
    if err ~= nil then error(err, 0) end
  end,
}

---------------------------------------------------------------------------
-- sessionx: tmux-sessionx-style picker with live previews, in a floating
-- layer running ~/.local/scripts/rex-sessionizer (fzf). Inside it, ctrl-s /
-- ctrl-w / ctrl-f switch between sessions, this session's windows and
-- projects; ctrl-r renames, ctrl-x kills, ctrl-o creates from the query.
---------------------------------------------------------------------------

-- The Mac app runs this action on its own Rex server, even for a session on
-- a remote host, so HOME here can be /Users/qwe while the layer runs on the
-- Linux box. Let the shell on the session's host expand $HOME instead.
local SESSIONX = { "/bin/sh", "-c", 'exec "$HOME/.local/scripts/rex-sessionizer" "$@"', "rex-sessionizer" }
local SESSIONX_LABEL = "rex-sessionizer"

rex.action{
  name        = "sessionx",
  title       = "Switch Session or Window…",
  description = "Pick a session, a window of this session, or a project, with a preview of each.",
  keywords    = "session window tab switch picker preview fzf sessionx tmux",
  args        = { mode = "string?" },
  run         = function(ctx, args)
    if ctx.session_id == nil then error("sessionx: no session", 0) end
    local view, err = rex.session.view{ session_id = ctx.session_id }
    if view == nil then error(err, 0) end
    local win
    for _, w in ipairs(view.windows or {}) do
      if w.window_id == view.active_window_id then win = w end
    end
    if win == nil then return end

    -- Pressing the key again while the picker is open closes it.
    for _, layer in ipairs(win.layers or {}) do
      for _, b in ipairs(layer.blocks or {}) do
        if b.label == SESSIONX_LABEL then
          rex.session.close_layer{ session_id = ctx.session_id, layer_id = layer.layer_id }
          return
        end
      end
    end

    local cmd = {}
    for _, a in ipairs(SESSIONX) do table.insert(cmd, a) end
    for _, a in ipairs{
      args.mode or "sessions",
      "--session", ctx.session_id,
      "--window", win.window_id,
      "--block", ctx.block_id or win.focused_block_id or "",
      "--label", view.label or "",
    } do table.insert(cmd, a) end
    if ctx.client_id ~= nil then
      table.insert(cmd, "--client")
      table.insert(cmd, ctx.client_id)
    end
    local _, lerr = rex.session.new_layer{
      session_id = ctx.session_id,
      window_id  = win.window_id,
      bounds     = { 0.075, 0.1, 0.85, 0.8 },
      focus      = true,
      layout     = { block = { flavor = SHELL, label = SESSIONX_LABEL, options = { command = cmd } } },
    }
    if lerr ~= nil then error(lerr, 0) end
  end,
}

rex.bind("ctrl+a>f", "sessionizer")
rex.bind("ctrl+a>p", "project_session")
rex.bind("ctrl+a>shift+q", "kill_session")
-- tmux.conf:56  bind g ... tmux-grep: now sessionx. Rex's own session
-- picker stays on cmd+k.
rex.bind("ctrl+a>g", "sessionx", { mode = "sessions" })
-- tmux default  bind w choose-tree -Zw: the windows of this session.
rex.bind("ctrl+a>w", "sessionx", { mode = "windows" })
-- tmux.conf:59  bind -n M-b switch-client -l: toggle between this session
-- and the last one. client.navigate.back walks back pane by pane (a back
-- button), and the server's focus history never sees session switches made
-- in the app, so this uses the MRU file instead: go to the newest session
-- in it other than this one, and record the jump so the next press returns.
rex.action{
  name        = "last_session",
  title       = "Switch to Last Session",
  description = "Toggle between this session and the one you were in before, like tmux switch-client -l.",
  keywords    = "last previous session toggle switch alternate tmux",
  run         = function(ctx)
    local cur = ctx.session_id
    if cur == nil then error("last_session: no session", 0) end
    local r, err = rex.call("session.list")
    if r == nil then error(err, 0) end
    local alive = {}
    for _, s in ipairs(r.sessions or {}) do alive[s.session_id] = true end
    local target
    for _, id in ipairs(mru_read()) do
      if id ~= cur and alive[id] then target = id; break end
    end
    if target == nil then return end
    mru_push(cur, target)
    rex.client.queue("session.select", { session_id = target })
  end,
}
rex.bind("alt+b", "last_session")
