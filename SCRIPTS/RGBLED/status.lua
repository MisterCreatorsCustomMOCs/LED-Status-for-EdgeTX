-- status: RGB LED status script for EdgeTX (special function "RGB leds")
-- Author: MisterCreators Custom MOCs
--
--   blue   not connected to the model      (bars: light sweeps back and forth, solid: breathing)
--   green  connected, good signal          (solid)
--   yellow connected, weak signal          (solid, below the telemetry RSSI "low" alarm)
--   red    warning, blinking               (radio battery low, model battery low or signal critical)
--
-- Setup: Special functions (radio or model) -> "RGB leds" -> script "status", switch ON.
-- The weak / critical signal levels are the RSSI alarms set on the model's telemetry page.
--
-- PL18: the radio has 4 LED channels. Every channel drives one LED on each stick and one
-- segment of the center strip together, so all three show the same pattern.

local CFG = {
  style       = "bars", -- not connected: "bars" = sweeping light, "solid" = all LEDs breathing
  order       = { 0, 1, 2, 3 }, -- LED numbers from the first to the last segment of the sweep
  bright      = 120,    -- maximum LED brightness, 0 .. 255
  modelSensor = "RxBt", -- model battery sensor name (e.g. "RxBt", "VFAS", "Cels"), "" = no check
  modelCells  = 0,      -- model cell count, 0 = auto detect
  modelWarn   = 3.50,   -- model battery warning per cell in V
  critIsRed   = true,   -- critical signal counts as a warning (red)
  warnDelay   = 200,    -- a warning must last this long before red shows (1/100 s)
}

local N = LED_STRIP_LENGTH or 0

local BLUE   = { 0, 60, 255 }
local GREEN  = { 0, 255, 0 }
local YELLOW = { 255, 170, 0 }
local RED    = { 255, 0, 0 }

local txWarn = 6.6
local modelCells = 0
local lowTx, lowModel = false, false
local warnSince = nil
local stopped = false

-- frame buffer: wanted and last applied color per LED
local want, last = {}, {}

local function clearFrame()
  for i = 0, N - 1 do want[i] = { 0, 0, 0 } end
end

local function put(i, c, f)
  if i == nil or i < 0 or i >= N then return end
  local k = CFG.bright / 255 * (f or 1)
  want[i] = { math.floor(c[1] * k), math.floor(c[2] * k), math.floor(c[3] * k) }
end

local function putAll(c, f)
  for i = 0, N - 1 do put(i, c, f) end
end

local function flush()
  local changed = false
  for i = 0, N - 1 do
    local w, l = want[i], last[i]
    if not l or w[1] ~= l[1] or w[2] ~= l[2] or w[3] ~= l[3] then
      setRGBLedColor(i, w[1], w[2], w[3])
      last[i] = w
      changed = true
    end
  end
  if changed then applyRGBLedColors() end
end

local function init()
  local gs = getGeneralSettings and getGeneralSettings()
  if gs and gs.battWarn and gs.battWarn > 0 then txWarn = gs.battWarn end
end

-- radio battery below the "battery warning" voltage of the radio setup (0.1 V hysteresis)
local function txLow()
  local v = getValue("tx-voltage")
  if type(v) ~= "number" or v <= 0 then return false end
  lowTx = v < txWarn + (lowTx and 0.1 or 0)
  return lowTx
end

-- model battery per cell below CFG.modelWarn (0.1 V hysteresis)
local function modelLow()
  if CFG.modelSensor == "" then return false end
  local v = getValue(CFG.modelSensor)
  local n
  if type(v) == "table" then
    local sum = 0
    n = 0
    for _, c in pairs(v) do
      sum = sum + c
      n = n + 1
    end
    v = sum
  end
  if type(v) ~= "number" or v <= 0 then
    modelCells = 0 -- re-detect after reconnect / battery swap
    lowModel = false
    return false
  end

  local cells = CFG.modelCells
  if cells == 0 then
    if n and n > 0 then
      cells = n
    else
      if modelCells == 0 then modelCells = math.max(1, math.ceil(v / 4.23)) end
      cells = modelCells
    end
  end

  lowModel = v / cells < CFG.modelWarn + (lowModel and 0.1 or 0)
  return lowModel
end

-- searching: one light sweeping back and forth, the others glowing dim
local function drawSearch(now)
  local segs = #CFG.order
  local period = math.max(1, 2 * (segs - 1))
  local p = math.floor(now / 25) % period
  local pos = (p < segs) and p or (period - p)
  for s = 1, segs do
    put(CFG.order[s], BLUE, (s - 1 == pos) and 1 or 0.08)
  end
end

local function run()
  stopped = false
  if N == 0 then return end

  local now = getTime()
  local rssi, low, crit = getRSSI()
  rssi = rssi or 0
  if not low or low <= 0 then low = 45 end
  if not crit or crit <= 0 then crit = 42 end
  local linked = rssi > 0

  -- warnings, delayed so short voltage dips under load do not flash red
  local warn = txLow()
  if linked then
    warn = modelLow() or warn
    if CFG.critIsRed and rssi < crit then warn = true end
  end
  if warn then
    warnSince = warnSince or now
  else
    warnSince = nil
  end

  clearFrame()
  if warnSince and now - warnSince >= CFG.warnDelay then
    -- red blink on all LEDs: 0.4 s on, 0.2 s off
    if now % 60 < 40 then putAll(RED) end
  elseif not linked then
    if CFG.style == "bars" then
      drawSearch(now)
    else
      putAll(BLUE, 0.15 + 0.85 * (0.5 - 0.5 * math.cos(2 * math.pi * (now % 300) / 300)))
    end
  else
    putAll((rssi < low) and YELLOW or GREEN)
  end
  flush()
end

-- special function switched off: turn the LEDs off once
local function background()
  if not stopped and N > 0 then
    stopped = true
    last = {}
    clearFrame()
    flush()
  end
end

return { init = init, run = run, background = background }
