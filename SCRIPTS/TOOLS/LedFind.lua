-- TNS|LED Finder|TNE
-- LED Finder: lights the RGB LEDs of the radio one by one and shows the LED number,
-- so you can see which number belongs to which stick / position on the radio.
-- Author: MisterCreators Custom MOCs
--
-- Run it from SYS -> Tools -> "LED Finder".
-- Turn off any "RGB leds" special function first, otherwise it overwrites the LEDs.
--
-- Touch:  tap "<" / ">"  previous / next LED, tap "Auto" to step automatically, "X" = quit
-- Keys:   PREV / NEXT    previous / next LED, ENTER = auto, EXIT / RTN = quit
-- Language: tap "DE" / "EN" (shared with the other MisterCreators programs)
--
-- Version 1.1

local N = LED_STRIP_LENGTH or 0
local AUTO_TICKS = 100 -- 1 s per LED in auto mode

local LANG_FILE = "/SCRIPTS/mclang.txt"
local lang = "en"
local DE = {
  ["This radio reports no RGB LEDs"] = "Diese Funke meldet keine RGB-LEDs",
  ["%d LEDs"] = "%d LEDs",
  ["Note where the white LED is lit"] = "Merk dir, wo die weiße LED leuchtet",
}
local function T(s) return lang == "de" and DE[s] or s end

local function loadLang()
  for _, p in ipairs({ LANG_FILE, "/SCRIPTS/TOOLS/BrickConnect/config.txt" }) do
    local f = io.open(p, "r")
    if f then
      local l = string.match(io.read(f, 64) or "", "lang=(%a%a)")
      io.close(f)
      if l == "de" or l == "en" then lang = l; return end
    end
  end
  if getGeneralSettings then
    local ok, gs = pcall(getGeneralSettings)
    if ok and gs and type(gs.language) == "string" and string.lower(string.sub(gs.language, 1, 2)) == "de" then
      lang = "de"
    end
  end
end

local function saveLang()
  local f = io.open(LANG_FILE, "w")
  if f then io.write(f, "lang=" .. lang .. "\n"); io.close(f) end
end

local idx = 0
local auto = false
local lastStep = 0

local COL_BG   = lcd.RGB(20, 20, 30)
local COL_TEXT = lcd.RGB(255, 255, 255)
local COL_DIM  = lcd.RGB(150, 150, 160)
local COL_BTN  = lcd.RGB(50, 60, 90)
local COL_ON   = lcd.RGB(0, 150, 60)

local function setAll(r, g, b)
  for i = 0, N - 1 do
    setRGBLedColor(i, r, g, b)
  end
  applyRGBLedColors()
end

local function show()
  for i = 0, N - 1 do
    if i == idx then
      setRGBLedColor(i, 255, 255, 255)
    else
      setRGBLedColor(i, 0, 0, 0)
    end
  end
  applyRGBLedColors()
end

local function step(d)
  if N == 0 then return end
  idx = (idx + d) % N
  show()
end

-- button geometry, computed from the screen size
local function buttons()
  local bw, bh = 90, 60
  local y = LCD_H - bh - 20
  return {
    prev = { x = 20, y = y, w = bw, h = bh, text = "<" },
    auto = { x = math.floor((LCD_W - bw) / 2), y = y, w = bw, h = bh, text = "Auto" },
    next = { x = LCD_W - bw - 20, y = y, w = bw, h = bh, text = ">" },
    close = { x = LCD_W - 50, y = 0, w = 50, h = 44, text = "X" },
    lang = { x = 190, y = 4, w = 56, h = 36, text = string.upper(lang) },
  }
end

local function hit(b, x, y)
  return x >= b.x and x < b.x + b.w and y >= b.y and y < b.y + b.h
end

local function drawButton(b, active)
  lcd.drawFilledRectangle(b.x, b.y, b.w, b.h, active and COL_ON or COL_BTN)
  lcd.drawText(b.x + math.floor(b.w / 2), b.y + math.floor(b.h / 2) - 12, b.text, MIDSIZE + CENTER + COL_TEXT)
end

local function init()
  loadLang()
  if N > 0 then show() end
  lastStep = getTime()
end

local function run(event, touchState)
  local b = buttons()

  local quit = (event == EVT_VIRTUAL_EXIT) or (EVT_EXIT_BREAK and event == EVT_EXIT_BREAK)
  if event == EVT_TOUCH_TAP and touchState and hit(b.close, touchState.x, touchState.y) then
    quit = true
  end
  if quit then
    if N > 0 then setAll(0, 0, 0) end
    return 1
  end

  if event == EVT_TOUCH_TAP and touchState and hit(b.lang, touchState.x, touchState.y) then
    lang = (lang == "de") and "en" or "de"
    saveLang()
    b = buttons()
  end

  if N > 0 then
    if event == EVT_VIRTUAL_NEXT then step(1)
    elseif event == EVT_VIRTUAL_PREV then step(-1)
    elseif event == EVT_VIRTUAL_ENTER then auto = not auto
    elseif event == EVT_TOUCH_TAP and touchState then
      if hit(b.prev, touchState.x, touchState.y) then step(-1)
      elseif hit(b.next, touchState.x, touchState.y) then step(1)
      elseif hit(b.auto, touchState.x, touchState.y) then auto = not auto
      end
    end

    local now = getTime()
    if auto and now - lastStep >= AUTO_TICKS then
      step(1)
    end
    if not auto or now - lastStep >= AUTO_TICKS then lastStep = now end
  end

  lcd.clear(COL_BG)
  lcd.drawText(10, 8, "LED Finder", MIDSIZE + COL_TEXT)
  drawButton(b.close, false)
  drawButton(b.lang, false)

  if N == 0 then
    lcd.drawText(10, 60, T("This radio reports no RGB LEDs"), COL_TEXT)
    lcd.drawText(10, 90, "(LED_STRIP_LENGTH = 0)", COL_DIM)
    return 0
  end

  lcd.drawText(LCD_W - 60, 14, string.format(T("%d LEDs"), N), RIGHT + COL_DIM)
  lcd.drawText(math.floor(LCD_W / 2), 60, string.format("LED %d", idx), XXLSIZE + CENTER + COL_TEXT)
  lcd.drawText(math.floor(LCD_W / 2), 150, T("Note where the white LED is lit"), CENTER + COL_DIM)

  drawButton(b.prev, false)
  drawButton(b.auto, auto)
  drawButton(b.next, false)
  return 0
end

return { init = init, run = run }
