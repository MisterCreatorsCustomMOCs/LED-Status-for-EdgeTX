# RGBStatus – Status Lights for the RGB LEDs of EdgeTX Radios

**Author:** MisterCreators Custom MOCs · LED Finder **1.1**

Lets the **RGB LEDs of your radio** show its status: connected, weak signal, not connected, or a warning. It runs automatically in the background as soon as the radio is switched on.

Developed on the **Flysky Paladin PL18**. It works on any EdgeTX radio with RGB LEDs.

Included:

| File | Purpose |
|------|---------|
| `SCRIPTS/RGBLED/status.lua` | The status light script (runs in the background) |
| `SCRIPTS/TOOLS/LedFind.lua` | **LED Finder** – a tool to find out how many LEDs your radio has and where they are |

## What the LEDs show

| Colour | Meaning |
|--------|---------|
| 🔵 **Blue, sweeping light** | Not connected to a model – one light moves back and forth, the other LEDs glow dimly |
| 🟢 **Solid green** | Connected, good signal |
| 🟡 **Solid yellow** | Connected, but weak signal |
| 🔴 **Blinking red** | Warning – one of these: |
| | • radio battery low |
| | • model battery low |
| | • signal critical |

Warnings have priority over all other colours. A warning must last **2 seconds** before red is shown, so short voltage drops under full throttle do not make the LEDs flash.

**Where the levels come from:**
- **Weak / critical signal:** the **RSSI alarms** (low / critical) on the model's **telemetry page**. On ExpressLRS / Crossfire the RSSI is the link quality (LQ) in %.
- **Radio battery low:** the **battery warning voltage** in the radio settings.
- **Model battery low:** the per-cell voltage set in the script (default 3.50 V per cell, see below).

## Requirements

- **EdgeTX 2.10 or newer** (the RGB LED functions were added in 2.10)
- A radio with RGB LEDs
- Telemetry from the model for the connection and model battery states

## Installation

### 1. Copy the files

Connect the radio to your PC with USB and choose **USB Storage (SD)**, or use a card reader. Copy the files into the same folders on the SD card:

```
SCRIPTS/RGBLED/status.lua   ->  <SD card>/SCRIPTS/RGBLED/status.lua
SCRIPTS/TOOLS/LedFind.lua   ->  <SD card>/SCRIPTS/TOOLS/LedFind.lua
```

If the folder `SCRIPTS/RGBLED` does not exist yet, create it.

### 2. Start the status lights automatically

Set the script up once as a **Global Function**. Then it runs for every model, every time the radio is switched on.

1. Open the EdgeTX menu (tap the EdgeTX logo, top left).
2. Go to **Radio Setup → Global Functions**.
3. Add a new line:
   - **Switch / Trigger:** `ON` (always active)
   - **Function:** `RGB leds`
   - **Value / Script:** `status`
   - **Enable:** ticked
4. Go back to the main screen – the LEDs show the blue sweep until a model is connected.

**Tips**
- Use a **Global** Function (Radio Setup), not a **Special** Function (Model Setup). A Special Function only works for that one model.
- To switch the lights on and off with a switch, choose a switch (e.g. `SA↓`) as the trigger instead of `ON`. When the function is switched off, the LEDs go dark.
- Only **one** "RGB leds" function should be active at a time, otherwise the scripts overwrite each other.

## Settings

The settings are at the top of `status.lua` in the `CFG` block. Open the file with any text editor (e.g. Notepad), change the values and copy the file to the SD card again.

```lua
local CFG = {
  style       = "bars",
  order       = { 0, 1, 2, 3 },
  bright      = 120,
  modelSensor = "RxBt",
  modelCells  = 0,
  modelWarn   = 3.50,
  critIsRed   = true,
  warnDelay   = 200,
}
```

| Setting | Default | Description |
|---------|---------|-------------|
| `style` | `"bars"` | Effect while not connected: `"bars"` = sweeping light, `"solid"` = all LEDs breathe blue |
| `order` | `{ 0, 1, 2, 3 }` | LED numbers in the order the sweeping light runs through them. Change it to match your radio (see LED Finder) |
| `bright` | `120` | Maximum brightness, `0` – `255` |
| `modelSensor` | `"RxBt"` | Name of the model battery sensor (e.g. `"VFAS"`, `"Cels"`). `""` = no model battery warning |
| `modelCells` | `0` | Number of cells of the model battery. `0` = automatic detection |
| `modelWarn` | `3.50` | Model battery warning voltage **per cell** in V |
| `critIsRed` | `true` | `true` = a critical signal shows red. `false` = only battery warnings show red |
| `warnDelay` | `200` | How long a warning must last before red is shown, in 1/100 s (`200` = 2 s) |

Rules for editing:
- Keep the commas, quotes and brackets, otherwise the script does not load.
- After copying, restart the radio, or switch the Global Function off and on again.

## LED Finder

The LED Finder shows how many LEDs your radio has and lights them **one by one**, so you can see where each LED number is on the radio.

1. Switch off the "RGB leds" Global Function first, otherwise it overwrites the LEDs.
2. Open the EdgeTX menu → **Tools** → **LED Finder**.
3. The screen shows the LED number in large text and the total number of LEDs. The current LED lights up **white**.
4. Controls:
   - **`<` / `>`** – previous / next LED
   - **`Auto`** – step automatically, one LED per second
   - **`X`** (top right) – close the tool (also RTN / EXIT)
   - **`DE` / `EN`** – language, shared with all MisterCreators programs
5. When it closes, all LEDs are switched off. Switch the Global Function on again.

You only need the LED Finder once, to set up `order`.

## Flysky PL18 notes

- The PL18 has **4 LED channels** (LED 0 – 3).
- Every channel drives **three LEDs at the same time:** one on the **left stick**, one on the **right stick** and one segment of the **center strip**.
- This is how the radio is wired, so the sticks and the center strip always show the same colour. A script cannot light them separately.
- The default `order = { 0, 1, 2, 3 }` runs the sweeping light along the center strip. If you want it to run the other way, use `{ 3, 2, 1, 0 }`.

## Troubleshooting

| Problem | Solution |
|---------|----------|
| "RGB leds" not in the function list | EdgeTX is older than 2.10 – update the firmware |
| `status` not in the script list | Check the path `SCRIPTS/RGBLED/status.lua` |
| LED Finder not in Tools | Check the path `SCRIPTS/TOOLS/LedFind.lua` |
| LED Finder: "no RGB LEDs" | The radio or firmware has no RGB LED support |
| LEDs do not change | Global Function enabled and trigger `ON`? No second "RGB leds" function active? |
| Always blue, even when connected | No telemetry from the model – check the receiver |
| Red although the batteries are fine | Check `modelSensor`, `modelCells` and the battery warning voltage in the radio settings. If a critical signal is the cause, check the RSSI alarms, or set `critIsRed = false` |
| Too bright / too dark | Change `bright` |
| Colours look a bit off | LEDs differ slightly – the colour values are near the top of `status.lua` (`BLUE`, `GREEN`, `YELLOW`, `RED`) |

## Related

- **SysInfo / RxTxBatt** – top bar widgets that show the same link and battery status on the screen
