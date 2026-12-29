local gilt = { colors = { "rgba(78b9abff)", "rgba(fad68bff)", "rgba(b47d43ff)", "rgba(ffe9acff)" }, angle = 38 }
local bronze = "rgba(806845bb)"
hl.config({
  general = { gaps_in = 5, gaps_out = 14, border_size = 2,
    col = { active_border = gilt, inactive_border = bronze } },
  group = { col = { border_active = gilt, border_inactive = bronze } },
  decoration = { rounding = 12, dim_inactive = true, dim_strength = 0.09,
    shadow = { enabled = true, range = 24, render_power = 3, color = "rgba(020908cc)" } }
})
hl.animation({leaf="windowsIn", enabled=true, speed=4.6, bezier="easeOutQuint", style="popin 91%"})
hl.animation({leaf="windowsOut", enabled=true, speed=2.8, bezier="easeInOutCubic", style="popin 95%"})
hl.animation({leaf="workspaces", enabled=true, speed=1.8, bezier="easeOutQuint", style="slidefade 8%"})
hl.animation({leaf="layersIn", enabled=true, speed=3.5, bezier="easeOutQuint", style="fade"})
hl.animation({leaf="border", enabled=true, speed=6, bezier="easeOutQuint"})
-- Keep text visible while the marked tile grows out of its stand.
-- The helper supplies a temporary destination in the same batch as
-- the move. This callback changes the animation only, never a window.
local arrival, landing = {}, nil
local function releaseSlide()
  if landing then
    local rule = landing
    landing = nil
    rule:set_enabled(false)
  end
end
local function aboutToLeave(window)
  if not window or not window.workspace then return end
  local source, town
  for _, tag in ipairs(window.tags or {}) do
    local origin, key = tag:match("^westlandsat(%d+)x(%x+)$")
    if origin and #key == 10 then source = tonumber(origin) end
    local id = tag:match("^westlandsreturn(%d+)$")
    if id then town = tonumber(id) end
  end
  if not source or source ~= window.workspace.id or not town or town == source or town < 1 or town > 10 then return end
  if not arrival[town] then
    arrival[town] = hl.workspace_rule({ workspace=tostring(town), animation="slide 1%", enabled=false })
  end
  if landing then return end
  landing = arrival[town]
  landing:set_enabled(true)
  hl.timer(releaseSlide, {timeout=1,type="oneshot"})
end
if hl.timer and hl.workspace_rule then hl.on("window.update_rules", aboutToLeave) end

-- A new terminal may draw as a full tile before the placement helper
-- receives its address. Give that first buffer the stand's dimensions on
-- its own workspace. Only the helper may actually claim or move it away.
local new_leaf = "^org[.]omarchy[.]westlands[.](pen|fire)[0-9a-f]{18}$"
local folding = "westlandsfolding"
hl.window_rule({ match={class=new_leaf,tag=folding}, no_anim=true })
local function even(x)
  return math.floor(x + .5) - (x % 2 == .5 and 1 or 0)
end
local function spread(m)
  for _, layer in ipairs(hl.get_layers({ namespace = "westlands-council" })) do
    if layer.mapped and layer.w > 1 and layer.keyboard_interactivity > 0
        and layer.monitor and layer.monitor.id == m.id then return true end
  end
end
hl.on("window.open", function(win)
  local app = win.class or ""
  local ink = app:match("^org%.omarchy%.westlands%.pen(%x+)$") or app:match("^org%.omarchy%.westlands%.fire(%x+)$")
  if not ink or #ink ~= 18 or app ~= win.initial_class or win.floating or win.group or
     (win.fullscreen or 0) ~= 0 or not win.monitor or not hl.get_layers or not hl.timer then return end
  local m = win.monitor
  if not m.focused or not spread(m) then return end
  local area = m.reserved or {}
  local width, height = even(m.width / m.scale), even(m.height / m.scale)
  if (m.transform or 0) % 2 == 1 then width, height = height, width end
  width = width - (area.left or 0) - (area.right or 0)
  height = height - (area.top or 0) - (area.bottom or 0)
  local wide, tall = even(math.min(width * .78, height * 1.19)), even(height * .66)
  if wide < 400 or tall < 260 then return end
  local x = even(m.x + (area.left or 0) + (width - wide) * .5)
  local y = even(m.y + (area.top or 0) + height * .104)
  local address, pid, origin = win.address, win.pid, win.workspace and win.workspace.id
  -- Removing the tag when claiming the leaf cancels this local fallback.
  -- No helper is needed if the user leaves the book or the helper stops.
  hl.timer(function()
    for _, w in ipairs(hl.get_windows()) do
      if w.address == address and w.pid == pid and w.initial_class == app then
        for _, tag in ipairs(w.tags or {}) do
          if tag == folding then
            -- A deliberate resize or move wins even during this brief turn.
            if w.floating and w.workspace and w.workspace.id == origin and
               math.abs(w.at.x-x)<=2 and math.abs(w.at.y-y)<=2 and
               math.abs(w.size.x-wide)<=2 and math.abs(w.size.y-tall)<=2 then
              hl.dispatch(hl.dsp.window.float({window=w,action="off"}))
            end
            hl.dispatch(hl.dsp.window.tag({window=w,tag="-"..folding}))
            return
          end
        end
      end
    end
  end, {timeout=395,type="oneshot"})
  hl.dispatch(hl.dsp.window.tag({window=win,tag="+"..folding}))
  hl.dispatch(hl.dsp.window.float({window=win,action="on"}))
  hl.dispatch(hl.dsp.window.resize({window=win,x=wide,y=tall,relative=false}))
  hl.dispatch(hl.dsp.window.move({window=win,x=x,y=y,relative=false}))
end)
-- Only while the desk places a client it has just launched. Removing
-- the temporary tag restores ordinary fullscreen and tiling transitions.
hl.window_rule({ match={class=new_leaf,tag="westlandsarriving"}, no_anim=true })
-- The three inscriptions must leave with the wood they belong to.
hl.layer_rule({ match={namespace="^westlands-reading$"}, no_anim=true, animation="none" })
-- Keep the hinged foreground of this one bottom-layer scene above its
-- live view, with neither a compositor fade nor any surface over a window.
hl.layer_rule({ match={namespace="^westlands-arda$"}, order=-20, no_anim=true, animation="none" })
hl.layer_rule({ match={namespace="^westlands-study$"}, order=20, no_anim=true, animation="none" })
local launcher = os.getenv("HOME") .. "/.config/omarchy/themes/lord-of-the-rings/westlands"
local command = "bash '" .. launcher:gsub("'", "'\\''") .. "'"
-- The user's binding file still loads after this theme. Only replace
-- Omarchy's built-in Files routes when the application defaults loaded.
if o.rebind and _G.omarchy_default_bindings ~= false and package.loaded["default.hypr.bindings.applications"] then
  o.rebind("SUPER + SHIFT + F", "File manager • Files • Archives", command .. " files")
  o.rebind("SUPER + ALT + SHIFT + F", "File manager (cwd) • Files in current directory", command .. " files-cwd")
end
o.exec_on_start(command)
local launch = command .. " toggle"
local function summon_council()
  -- Only this version's listening surface can take the direct shortcut.
  -- A stopped shell, older release or plain session uses the normal launcher.
  if hl.get_layers then
    for _, layer in ipairs(hl.get_layers({ namespace = "westlands-council" })) do
      if layer.mapped and layer.namespace == "westlands-council" then
        hl.dispatch(hl.dsp.global("westlands:council"))
        return
      end
    end
  end
  hl.dispatch(hl.dsp.exec_cmd(launch))
end
o.bind_commands[summon_council] = launch
o.bind("SUPER + R", "Arda • Lord of the Rings • Middle Earth Council • apps, agents and workspaces", summon_council)

-- A layer owns the keyboard while there are no windows in the study.
-- Hyprland 0.57 may still consider a client on the previous workspace
-- focused. If that client closes, the default candidate can drag the
-- user out of the drawer. Limit cursor targeting to the unmap itself.
if hl.on and hl.get_layers and hl.get_config and hl.timer then
  hl.on("window.close", function()
    for _, layer in ipairs(hl.get_layers({ namespace = "westlands-drawer" })) do
      if layer.mapped and layer.namespace == "westlands-drawer" then
        local prior = hl.get_config("input.focus_on_close")
        if prior == 0 then
          hl.timer(function()
            if hl.get_config("input.focus_on_close") == 1 then
              hl.config({ input = { focus_on_close = prior } })
            end
          end, { type = "oneshot", timeout = 1 })
          hl.config({ input = { focus_on_close = 1 } })
        end
        return
      end
    end
  end)
end

-- The reader chooses this light explicitly. Leave any other display
-- filter alone. A config reload can return to the user's own colors.
local parchment = os.getenv("HOME") .. "/.local/state/omarchy/westlands/active/desktop/page.frag"
function westlands_reading(on)
  local prior = hl.get_config("decoration.screen_shader")
  if on then
    if prior ~= "" and prior ~= "[[EMPTY]]" then return end
    for _, layer in ipairs(hl.get_layers({ namespace = "westlands-council" })) do
      if layer.mapped and layer.namespace == "westlands-council" then
        hl.config({ decoration = { screen_shader = parchment } })
        return
      end
    end
  elseif prior == parchment then
    hl.config({ decoration = { screen_shader = "" } })
  end
end
-- Also clear our own light if the shell was killed and could not say goodbye.
hl.on("layer.closed", function(layer)
  if layer and layer.namespace == "westlands-council" then westlands_reading(false) end
end)

-- The reading desk uses the compositor's ordinary tile tree. Its margins
-- only apply while every tile is a marked page on its own borrowed workspace.
-- Another tile instantly gets the full work area. Closing it restores the
-- margins. Losing the study restores ordinary tiles until its return.
local pages, currentMargin, marginDue = {}, nil, false
local function margins(id, count, monitor)
  local m = monitor
  local area = m.reserved or {}
  local width, height = even(m.width / m.scale), even(m.height / m.scale)
  if (m.transform or 0) % 2 == 1 then width, height = height, width end
  width = width - (area.left or 0) - (area.right or 0)
  height = height - (area.top or 0) - (area.bottom or 0)
  local key = table.concat({ id, count, width, height }, "-")
  if pages[key] then return pages[key] end
  local gap, wide, tall, y = 0, even(math.min(width * .78, height * 1.19)), even(height * .66), even(height * .104)
  if count == 2 then
    gap = math.max(24, 2 * even(height * .0185))
    wide = 2 * math.floor((math.min(width * .835, height * 1.66) - gap) / 2) + gap
    tall, y = even(height * .683), even(height * .095)
    if wide-gap < 1024 or tall < 405 then return end
  end
  if wide < 400 or tall < 260 then return end
  local x = even((width - wide) * .5)
  -- The two logical pixels of border are outside the drawable area.
  local spec = {
    workspace = ("r[%d-%d]w[t%d]"):format(id,id,count),
    enabled = false,
    gaps_out = { left=x-2, top=y-2, right=width-wide-x-2, bottom=height-tall-y-2 }
  }
  if count == 2 then spec.gaps_in = gap/2 - 2 end
  pages[key] = hl.workspace_rule(spec)
  return pages[key]
end
local function paper(w)
  if w.floating or not w.mapped or w.hidden or w.group or w.pinned or not w.monitor or not w.workspace then return end
  for _, tag in ipairs(w.tags or {}) do
    local id, key = tag:match("^westlandsat(%d+)x(%x+)$")
    if id and #key == 10 and tonumber(id) == w.workspace.id and w.workspace.id >= 1 and w.workspace.id <= 10 then
      return w.workspace.id
    end
  end
end
local function fitPages()
  local slot, count, monitor
  local windows = hl.get_windows()
  for _, w in ipairs(windows) do
    local id = paper(w)
    if id then
      if slot and slot ~= id then return end
      slot, count, monitor = id, (count or 0) + 1, w.monitor
    end
  end
  if not slot or count > 2 then return end
  for _, w in ipairs(windows) do
    if w.mapped and not w.floating and w.workspace and w.workspace.id == slot and paper(w) ~= slot then return end
  end
  local mapped = false
  for _, layer in ipairs(hl.get_layers({ namespace = "westlands-study" })) do
    if layer.mapped and layer.namespace == "westlands-study" then mapped = true end
  end
  if not mapped then return end
  local rule = margins(slot,count,monitor)
  return rule, rule and count == 2 and monitor.active_workspace and
               monitor.active_workspace.id == slot and not monitor.active_workspace.has_fullscreen and slot or nil
end

-- Resize and swap have no socket event on this compositor. Watch only
-- the two visible pages. A change requests a fresh geometry check. No
-- window title, position, address or workspace number is sent over IPC.
local watch, watched, lastDivision
local function division()
  if not watched then return end
  local edges = {}
  for _, w in ipairs(hl.get_windows({ workspace=tostring(watched), floating=false, mapped=true })) do
    if paper(w) == watched then
      edges[#edges+1] = w.address .. "/" .. w.at.x .. "/" .. w.size.x
    end
  end
  if #edges ~= 2 then return end
  table.sort(edges)
  local key = table.concat(edges, ":")
  if lastDivision and lastDivision ~= key then hl.dispatch(hl.dsp.event("westlands-refit")) end
  lastDivision = key
end
local function scheduleMargin()
  if marginDue then return end
  marginDue = true
  hl.timer(function()
    local nextMargin, observing = fitPages()
    if observing ~= watched then
      watched, lastDivision = observing, nil
      watch:set_enabled(watched ~= nil)
    end
    if nextMargin ~= currentMargin then
      if currentMargin then currentMargin:set_enabled(false) end
      currentMargin = nextMargin
      if currentMargin then currentMargin:set_enabled(true) end
    end
    marginDue = false
  end, {timeout=1,type="oneshot"})
end
if hl.timer and hl.workspace_rule and hl.get_layers then
  watch = hl.timer(division, {timeout=113,type="repeat"})
  watch:set_enabled(false)
  local function studyChanged(layer)
    if layer and layer.namespace == "westlands-study" then scheduleMargin() end
  end
  hl.on("layer.opened", studyChanged)
  hl.on("layer.closed", studyChanged)
  for _, event in ipairs({"workspace.active","window.fullscreen","window.update_rules","window.move_to_workspace","window.close","window.open",
                            "config.reloaded","monitor.layout_changed"}) do
    hl.on(event, scheduleMargin)
  end
end
