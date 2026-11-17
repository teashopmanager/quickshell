-- hyprland.lua: Hyprland toggles for toggles.sh. Runs inside Hyprland through
-- "hyprctl dispatch", so it can read and change settings live (hl.config).
-- ADD A TOGGLE: add a line to "toggles" and "order" below, then a row in Toggle.qml.
-- After "hyprctl reload" every setting is back to your config, and the
-- toggles show that by themselves (they read the real values).
local function get(k)
  local ok, v = pcall(hl.get_config, k)
  if ok then return v end
end
-- Gaps come back as {top, right, bottom, left}: one number if all equal, else "t r b l".
local function plain(v)
  if type(v) == "table" and v.top ~= nil then
    if v.top == v.right and v.top == v.bottom and v.top == v.left then return v.top end
    return string.format("%d %d %d %d", v.top, v.right, v.bottom, v.left)
  end
  return v
end
-- Booleans may come back as true/false or 1/0.
local function same(a, b)
  if type(b) == "boolean" then return (a == true or a == 1) == b end
  return a == b
end
-- "decoration.blur.enabled", false -> hl.config({ decoration = { blur = { enabled = false } } })
local function set(path, value)
  local parts = {}
  for p in path:gmatch("[^.]+") do parts[#parts + 1] = p end
  local root = {}
  local node = root
  for i = 1, #parts - 1 do node[parts[i]] = {}; node = node[parts[i]] end
  node[parts[#parts]] = value
  -- pcall: a setting this Hyprland version doesn't have is skipped.
  pcall(hl.config, root)
end
-- A toggle is "on" unless every key has its off value.
local function is_on(keys, offs)
  for i, k in ipairs(keys) do
    if not same(plain(get(k)), offs[i]) then return true end
  end
  return false
end
-- Off: remember the current values, set the off values.
-- On:  put the remembered values back (or the defaults after a reload).
_G.qs_saved = _G.qs_saved or {}
local function flip(keys, offs, defaults)
  if is_on(keys, offs) then
    for i, k in ipairs(keys) do _G.qs_saved[k] = plain(get(k)); set(k, offs[i]) end
  else
    for i, k in ipairs(keys) do
      local v = _G.qs_saved[k]
      -- Nothing saved, an empty value ("use the default", which hl.config
      -- won't take) or the off value: use the default for "on".
      if v == nil or v == "" or same(v, offs[i]) then v = defaults[i] end
      set(k, v)
    end
  end
end
-- The Hyprland toggles: name -> keys, off values, defaults for "on".
-- ADD A TOGGLE: add a line here and to "order" below, then a row in Toggle.qml.
local toggles = {
  gaps          = { { "general.gaps_in", "general.gaps_out" }, { 0, 0 }, { 5, 10 } },
  borders       = { { "general.border_size" }, { 0 }, { 2 } },
  rounding      = { { "decoration.rounding" }, { 0 }, { 10 } },
  blur          = { { "decoration.blur.enabled" }, { false }, { true } },
  shadows       = { { "decoration.shadow.enabled" }, { false }, { true } },
  animations    = { { "animations.enabled" }, { false }, { true } },
  dim           = { { "decoration.dim_inactive" }, { false }, { true } },
  transparency  = { { "decoration.active_opacity", "decoration.inactive_opacity" }, { 1, 1 }, { 0.95, 0.85 } },
  snap          = { { "general.snap.enabled" }, { false }, { true } },
  resize        = { { "general.resize_on_border" }, { false }, { true } },
  swallow       = { { "misc.enable_swallow" }, { false }, { true } },
  pseudotile    = { { "dwindle.pseudotile" }, { false }, { true } },
  followmouse   = { { "input.follow_mouse" }, { 0 }, { 1 } },
  naturalscroll = { { "input.touchpad.natural_scroll" }, { false }, { true } },
  dwt           = { { "input.touchpad.disable_while_typing" }, { false }, { true } },
  hidecursor    = { { "cursor.hide_on_key_press" }, { false }, { true } },
  vrr           = { { "misc.vrr" }, { 0 }, { 1 } },
  tearing       = { { "general.allow_tearing" }, { false }, { true } },
  overlay       = { { "debug.overlay" }, { false }, { true } },
  backforth     = { { "binds.workspace_back_and_forth" }, { false }, { true } },
}
-- The order the states are reported in.
local order = { "gaps", "borders", "rounding", "blur", "shadows", "animations", "dim",
  "transparency", "snap", "resize", "swallow", "pseudotile", "followmouse", 
  "naturalscroll", "dwt", "hidecursor", "vrr", "tearing", "overlay", "backforth" }
-- True when every key of a toggle exists in this Hyprland version.
local function exists(keys)
  for _, k in ipairs(keys) do
    if get(k) == nil then return false end
  end
  return true
end
-- Switches one toggle by name ("master" switches the layout).
local function qs_toggle(name)
  if name == "master" then
    set("general.layout", get("general.layout") == "master" and "dwindle" or "master")
  elseif toggles[name] and exists(toggles[name][1]) then
    local t = toggles[name]
    flip(t[1], t[2], t[3])
  end
end
-- Every toggle's state as JSON, e.g. {"gaps":true,...,"master":false}.
-- Toggles whose settings don't exist are left out (they show as off).
local function qs_status()
  local parts = {}
  for _, name in ipairs(order) do
    local t = toggles[name]
    if exists(t[1]) then
      parts[#parts + 1] = '"' .. name .. '":' .. tostring(is_on(t[1], t[2]))
    end
  end
  parts[#parts + 1] = '"master":' .. tostring(get("general.layout") == "master")
  return "{" .. table.concat(parts, ",") .. "}"
end
