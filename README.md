<p align="center"><img alt="FO:Z — Field Outpost Zero" src="branding/foz-icon.png" width="200"></p>

# Field Outpost: Zero

## SDR Bugout Box ("Fozzie")

A portable, self-contained software-defined radio (SDR) platform built into a small plastic case, a grab-and-go rig that can receive (and eventually transmit) across a wide range of frequencies, with its own display, input, and power — no laptop required.

## More Details

Build a rugged, portable SDR station inside a small plastic enclosure:

- **Self-contained** — display, keyboard/pointer input, and compute all in the case
- **Battery-capable** — usable off-grid / in the field
- **Upgradeable** — start with an inexpensive RTL-SDR, move to higher-bandwidth hardware later without rebuilding
- **Multi-radio** — SDR reception plus LoRa (Heltec V3) and GPIO for external hardware
- **Printable internals** — custom 3D-printed brackets and cradles to mount everything inside the case

Primary use cases: general wideband monitoring, ADS-B aircraft tracking, weather satellite decoding, ham radio waterfall/spectrum display, and experimentation.

## Hardware

### Compute: Orange Pi 4 Pro

Chosen over Raspberry Pi on price/performance grounds. Key specs:

| Component | Specification |
|---|---|
| SoC | Allwinner A733 (12nm) |
| CPU | 2× Cortex-A76 @ 2.0 GHz + 6× Cortex-A55 @ 1.8 GHz |
| Coprocessor | RISC-V XuanTie E902 real-time core |
| GPU | Imagination BXM-4-64 (OpenGL ES 3.2, Vulkan 1.2, OpenCL 3.0) |
| NPU | 3 TOPS (INT8/INT16/FP16/BF16) |
| RAM | 4 GB LPDDR5 (board supports up to 16 GB) |
| Storage | M.2 NVMe (PCIe 3.0 ×1), microSD, eMMC socket |
| Connectivity | Wi-Fi 6, Bluetooth 5.4, 1× Gigabit Ethernet (PoE HAT ready) |
| USB | 1× USB 3.0 Type-A, 3× USB 2.0 Type-A |
| Power | Dedicated USB-C port — **power only**, no data/OTG |
| Display out | HDMI 2.0, 4-lane MIPI DSI |

**Notes and gotchas:**

- The USB-C port is power-only. Data OTG and bootloader flashing go through the top USB 3.0 Type-A port.
- The A733 runs hot under sustained multi-threaded load; it will throttle around 90 °C without a heatsink or fan.
- Idle draw is roughly 3–4 W headless; rarely spikes past 8 W under load.
- Mainstream Linux GPU driver support for the Imagination BXM GPU is still maturing, so CPU video decoding can be sluggish for 4K desktop media playback. Not a concern for SDR work.
- **4 GB RAM is the baseline.** Fine for headless SDR, DSP pipelines, and lightweight desktop use. It will bottleneck with a heavy browser session or large media indexing.

### SDR: RTL-SDR (starting point)

Starting with an RTL-SDR dongle (~$20–30 USD for an RTL-SDR Blog V3/V4) as a cost-effective entry point. The Orange Pi 4 Pro is overkill for an RTL-SDR, which is intentional — it leaves headroom for the upgrade path.

**Planned upgrade path** (unplug dongle, plug in new device, install drivers):

| Device | Approx. price (USD) | Why |
|---|---|---|
| RTL-SDR Blog V3/V4 | $20–30 | Entry point, huge software ecosystem |
| Airspy Mini | ~$100 | Higher sample rate, better dynamic range |
| SDRplay RSP1A | ~$110 | Wideband, good sensitivity |
| Airspy R2 | ~$170 | Up to 10 MHz bandwidth |
| SDRplay RSPdx | ~$220 | High dynamic range, wideband |
| HackRF One | $300–350 | 1 MHz–6 GHz, half-duplex TX/RX |
| LimeSDR Mini | $300–350 | 10 MHz–3.5 GHz, up to 30.72 MHz bandwidth |

### LoRa: Heltec V3

ESP32-S3 + LoRa module. Connects either over USB (registers as `/dev/ttyACM0` or `/dev/ttyUSB0` via CP210x/CDC-ACM) or wired to the board's UART2 expansion pins to free up a USB port. Intended for Meshtastic or custom serial packet work.

### Display and input

- **Display (decided, GLE-131):** a 10.1" 1024x600 panel, label ZSX101-B50001-H8, 234 x 143 x 3 mm, with a 52 x 45 x 5 mm HDMI driver board (mini HDMI in, micro-USB 5 V power, 60 mm ribbon to the panel). Both from AliExpress; keep them together as a set, because the ribbon pinout is panel-specific.
- Display connects over HDMI for simplicity; a bare MIPI DSI ribbon panel would need manual device-tree work on Allwinner under Armbian/Ubuntu
- **Keyboard/touchpad:** still to be chosen; the plan is to stow it in the base on a shelf above the electronics

### Storage

- microSD for initial bring-up (simplest way to test the board)
- eMMC module or M.2 NVMe SSD as the eventual primary boot device — both are significantly faster than the SD interface

## Software

### OS choice

Targeting **Armbian** or **official Debian 12 (Bookworm)** with a lightweight desktop (XFCE or LXQt).

| Option | Verdict |
|---|---|
| Official Debian 12 / Ubuntu 24.04 | Stable, vendor drivers baked in, good out-of-box hardware support |
| Armbian | Preferred for power users — clean core, `armbian-config` simplifies enabling UART/SPI/I2C/PWM via device-tree overlays |
| Android | Not recommended — poor support for custom DSP, raw serial, and GPIO |

### SDR software

- **SDR++** or **GQRX** for GUI waterfall/spectrum
- **CubicSDR** as a lightweight alternative
- **GNU Radio** for DSP flowgraphs (needs the quad-core ARM64 headroom)
- **rtl_tcp** / SDR++ Server for headless operation
- **dump1090** for ADS-B, **rtl_433** for ISM-band devices

### Known setup steps

Blacklist the kernel DVB-T driver so it doesn't claim the RTL2832U chip:

```bash
echo "blacklist dvb_usb_rtl28xxu" | sudo tee /etc/modprobe.d/blacklist-dvb.conf
```

For an RTL-SDR Blog V4, the stock `librtlsdr` in apt repos won't recognise it — build the updated drivers:

```bash
sudo apt-get install libusb-1.0-0-dev git cmake build-essential
git clone https://github.com/rtlsdrblog/rtl-sdr-blog
cd rtl-sdr-blog && mkdir build && cd build
cmake ../ -DINSTALL_UDEV_RULES=ON
make && sudo make install
sudo ldconfig
```

(A standard V3 or generic dongle works with plain `sudo apt install rtl-sdr`.)

Add a udev rule (`/etc/udev/rules.d/20-rtlsdr.rules`) so SDR apps can access the raw IQ stream without root.

### GPIO

Use `gpiod` rather than legacy wiringPi:

```bash
sudo apt install gpiod python3-gpiod
```

Provides clean, non-root access to `/dev/gpiochip*` for reading switches, triggering relays, or driving status LEDs from Python.

### GPIO header and Raspberry Pi HAT compatibility

The board has a **40-pin header laid out to match the Raspberry Pi pinout** — same physical pitch, same positions for power, ground, and the common buses. It exposes GPIO, UART, I²C, SPI, and PWM. Many Raspberry Pi HATs will physically seat on it.

**"Raspberry Pi compatible" is not the same as "plug and play."** The caveats:

| Issue | Detail |
|---|---|
| Software, not pins | Pi HATs are driven by `RPi.GPIO` / `gpiozero` with Pi-specific device-tree overlays. On Allwinner you're on a different device tree with different bus numbering. Expect to enable I²C/SPI/UART manually and repoint code at the correct bus (e.g. `/dev/i2c-2` instead of `/dev/i2c-1`). |
| Alternate functions differ | The 40 pins are laid out the same, but which SoC peripheral lands on which pin is **not guaranteed to match**. A HAT using SPI0 chip-select on pin 24 may find that pin wired to a different controller. This is the failure mode that looks fine until one peripheral doesn't respond. |
| No HAT EEPROM | The official HAT spec includes an ID EEPROM the Pi reads to auto-load the right overlay. The Orange Pi does not implement this — no auto-detection, no auto-configuration. |
| Physical mounting | The header's position relative to the mounting holes is **not** the Pi standard. HATs with standoffs or that expect to sit flush will not line up; use a ribbon cable or adapter board. |
| Power | Do not power the board through the 5 V header pins — use the USB-C port. HATs drawing significant current from the header may brown out. |

**Likely outcomes by HAT type:**

| HAT type | Likely outcome |
|---|---|
| Simple I²C sensor breakouts | Usually works; may need bus renumbering |
| SPI displays | Often works; verify the chip-select pin |
| PoE HATs | Reported working on some Orange Pi boards when the pinout aligns |
| Audio / I²S HATs | Frequently problematic — prefer generic I²S components |
| Anything with a HAT EEPROM | No auto-config; manual setup required |
| Mechanically-mounted HATs | Won't align; needs a ribbon cable |

**Naming caution:** the Orange Pi 4 Pro is easy to confuse with the **Orange Pi 4 LTS** (RK3399, 26-pin header) and the **Orange Pi Zero 4** (split 26+13 pin header). Verify any documentation or forum post is actually about the 4 Pro.

## Power and RF considerations

- **Power supply:** the board needs a solid **5 V / 3 A+** supply. Cheap supplies brown out when an SDR dongle and an HDMI touch interface are both drawing current.
- **USB current:** RTL-SDR dongles draw up to 300 mA and run hot. Use a **powered USB hub** if running multiple peripherals alongside the SDR.
- **RF noise / EMI:** SBC power supplies and HDMI lines radiate interference across HF/VHF. Keep the dongle on a short, shielded USB extension away from the board and HDMI cable rather than plugged directly into a board port.
- **Battery:** not yet specified — open question.

## Enclosure and printable mounting system

A modular set of brackets, shims and faceplates for building the kit into a
Pelican-style case without drilling the base. Everything is parametric
OpenSCAD (`parts/`), with ready-to-print STLs at default sizes (`stl/`) and
renders (`preview/contact_sheet.png`).

### Tolerances reference

| Application | Recommended clearance | Technique |
|---|---|---|
| Board base / pocket fits | +0.3 to +0.4 mm total | Room for board edge variation without binding |
| M3 machine screw holes | 3.3–3.4 mm diameter | FDM internal holes print undersized |
| Heat-set threaded inserts | Match insert outer diameter exactly | Plastic melts into the brass knurling |
| First layer compensation | 0.5 mm × 45° chamfer on bottom edges | Prevents elephant's foot reducing tolerances |
| Component entry guides | 1.0 mm chamfers on internal slots | Smooth sliding of PCBs and displays |

## Build diagrams

Two diagrams show the whole build. Dashed boxes are parts that aren't decided yet, labelled with their task.

**System wiring** shows what plugs into what, with the voltage on every link, plus a rough 5 V power budget:

![System wiring](docs/diagrams/build_system.png)

**Layout** is a to-scale top-down view of the base and the opened lid, with each printed part on the 20 mm grid. It's a starting layout: everything bolts down anywhere on the grid.

![Layout](docs/diagrams/build_layout.png)

Both come from `docs/diagrams/build_diagram.py`. Run it after changing part sizes, then make the PNGs with `rsvg-convert -z 1.5 -o build_system.png build_system.svg` (same for `build_layout`).

## How it fits together

**The case inside (measured).** The lid and base have the same inside shape.
There's a flat floor of 224 x 192 mm with R6 corners, then a 10 mm tall
"ramp" (a fillet) up to vertical walls of 242 x 214 mm with R12 corners. These
numbers are the `CASE_*` constants in `bugout.scad`, and every part that
depends on the case reads them from there. Anything lower than 10 mm must fit
the floor outline. Above that, you get the full wall outline.

**Base: a 20 mm grid.** `base_plate` covers the floor: 222 x 190 mm (1 mm
clearance each side), R5 corners, an 11 x 9 grid with an M3 nut captured under
every hole. It prints as two dovetailed halves, 101 and 121 mm wide. It sticks
down with VHB tape. The ramp all round stops it sliding, so the `wall_jack`s and
`wedges` aren't needed, and the case keeps its seal. (`base_tile` is still
there for a nut and screw fit test, or for a different case.) Every bracket has a slotted "grid foot", so it bolts down
anywhere with M3 x 10 screws and slides up to one cell for fine adjustment.

| Part | What it holds |
|---|---|
| `board_tray` | Orange Pi on raised standoffs, vented underneath |
| `strap_cradle` | Anker pack, open at the port end, with a velcro strap under and over it |
| `dongle_clip` | RTL-SDR, snap fit plus a cable-tie slot |
| `faceplate` + `faceplate_post` | Swappable connector panels, N x 20 mm wide and 40 mm tall (60 won't fit under the lid) |
| `shims` | 1 to 5 mm spacers (wall wedges and jacks are spares now that the ramp locates the base plate) |

**Faceplates.** Two posts bolt to the grid and a faceplate screws to their
faces into captive nuts. Start with blanks, then add cutouts in the
`CUTOUTS` list as parts arrive. The file lists hole sizes for SMA, BNC,
USB-C, DC jack, GX12 aviation, toggle switch and 3.5 mm jack.

**Lid** (same inside shape as the base, 27 mm deep inside). See
`preview/lid_assembly.png`.

- `lid_plate` is the same plate as the base, 4 mm thick instead of 5 and without grip grooves. It's VHB'd to the lid floor and prints as two dovetailed halves, so it fits a 220 mm bed.
- `lid_display` is the screen module for the 10.1" panel (GLE-131). The panel is 234 mm wide and the lid floor only 224, so it can't sit on the floor. A 6.5 mm `riser` bolts to the lid grid and lifts the panel's back 0.5 mm above the ramp. The panel sits on double-sided foam tape, and a 240 x 156 mm `bezel` (1 mm off each side wall, FO:Z badge on the bottom border) covers its black border. There's only 3 mm of bezel beside the panel, so the four M3 x 8 screws go through the bottom frame into captive M3 nuts in the riser, and the top edge is held by the tape. The nuts slide into slots in the riser's hinge edge, so they can go in after the riser is bolted down. The face is 17 mm above the lid floor, leaving 10 mm to the rim. The bezel is too wide for a 220 mm bed, so it prints in two pieces (158 and 82 mm), each with two screws.
- The **driver board sits in the strip between the bezel and the hinge** on its `driver_tray` (part of `lid_display.scad`), centred on the panel ribbon, which runs flat through a slot under the bezel's bottom lip. Its mini HDMI and micro-USB face the hinge with only about 9.5 mm to the wall, so use a 90-degree micro-USB lead and a flat FFC ("FPV") mini-HDMI kit or a 90-degree adapter; straight plugs won't fit. The flat HDMI lead then crosses the hinge to the Pi.
- `lid_antenna` covers weatherproof SMA bulkheads. **Decided: the base** (`WALL_SIDE = "base"`): 38 mm of flat wall above the ramp, short pigtails, nothing crosses the hinge, and the radio works with the lid shut. `WALL_FACE` picks the wall. **Decided: an end wall** (`WALL_FACE = "end"`, template test-fitted: all three holes on flat plastic): folding antennas stand up beside the open lid at any lid angle. The lid stops at about 90° (`LID_OPEN_DEG`). **Back wall, between the hinges** (110 x 35 mm clear): fine with the lid shut, but the open lid swings down behind the back wall and hits antennas folded up there, so fold them flat before opening (see `docs/diagrams/antenna_option_c_back_vs_end.png`). The front is too crowded. Hole centres sit 29 mm above the inside floor, 19 mm below the wall's top edge; the drill template's TOP edge butts against that edge, so no measuring. **Buying jacks:** SMA female bulkhead with O-ring and D-flat, thread at least 12 mm (listed panel thickness 8 mm or more) to clamp the 5 mm wall + 3 mm backer; set `THREAD_L` to check. Fit the O-ring outside and keep dust caps on when not in use.

## Before printing: measure these

The defaults are placeholders, so set these at the top of each file:

1. ~~**Case interior** floor, ramp, walls and corner radii~~ Done (2026-11-26). See the `CASE_*` constants in `bugout.scad`.
   Inside depths are done too: lid 27 mm, base 50 mm with a 2 mm lip (`LID_DEPTH_IN`, `BASE_DEPTH_IN`, `BASE_RIM_LIP`). Everything in the base has to stay under 48 mm above the floor, which is 43 mm above the base plate. `faceplate` and `strap_cradle` echo a check for this, and 60 mm faceplates are too tall. Wall thickness at the rim is 5 mm (`CASE_WALL_T`).
   (`radius_gauge` is kept for re-checking corners: push tabs into the inside corner. The right one sits flat on both walls with no gap at the curve.)
2. ~~**Orange Pi 4 Pro mounting holes**~~ Done (2026-11-26). Measured at 58 x 49 mm, the same as the Raspberry Pi pattern, so `board_tray` is ready to print. Only the hole-to-short-edge offset (`HOLE_X0`) is still the Pi value, and it only moves the board within the tray margin.
3. ~~**LCD panel** and **driver board**~~ Done (2026-11-29, GLE-131). Still worth checking: the driver board's hole size (`DRV_HOLE_D`, set for M2 self-tappers).
4. **Anker pack** length x width x thickness (`strap_cradle.scad`).
5. **RTL-SDR** width and height if it isn't a Blog v4 (`dongle_clip.scad`).

## Printing

- PETG or ASA. PLA softens in a closed case in the sun. TPU for wedges and jack pads.
- 0.2 mm layers, 4 walls, 30-40% infill. Every part prints flat as rendered, with no supports.
- Print one `base_tile` and one `shims` spacer set first to check that nuts press in and M3 screws slide in the slots. Adjust `M3_NUT_AF` / `M3_CLEAR` in `bugout.scad` if they don't.

## Hardware

- M3 x 10 socket screws and M3 nuts: about 1 per grid hole you use, so a bag of 100 of each.
- 4 more M3 nuts and 4 M3 x 8 screws for the display bezel (the nuts are captive in the riser).
- M2 x 4-6 self-tappers for the display driver board (check its hole size).
- Double-sided foam tape (about 1.5 mm, matching `FOAM` in `lid_display.scad`) under the display panel and under the bezel's top and bottom lips.
- 90-degree micro-USB lead, and a flat FFC mini-HDMI to HDMI kit (or a 90-degree mini-HDMI adapter) for the display driver.
- M2.5 x 6 self-tappers for board standoffs.
- VHB tape, 20-25 mm velcro strap, 1-2 mm craft foam.
- **Sticking the plates to the case:** Gorilla Glue didn't hold the lid plate. If the case is polypropylene (most Pelican-style cases are), most glues and standard VHB grip it poorly. Use a VHB tape rated for low-surface-energy plastics (3M's "LSE" acrylic tapes), or prime the case first (3M Primer 94). Clean both faces with isopropyl alcohol, press hard for 30 seconds, and leave it 24 hours before loading it.
- SMA bulkhead jacks with O-rings and dust caps, RG316 SMA pigtails.

## Regenerating STLs

```
openscad -o stl/lid_plate_left.stl   -D HALF=0 parts/lid_plate.scad
openscad -o stl/lid_plate_right.stl  -D HALF=1 parts/lid_plate.scad
openscad -o stl/base_plate_left.stl  -D HALF=0 parts/base_plate.scad
openscad -o stl/base_plate_right.stl -D HALF=1 parts/base_plate.scad
openscad -o stl/board_tray.stl parts/board_tray.scad
openscad -o stl/lid_display_riser.stl       -D 'PART="riser"'       parts/lid_display.scad
openscad -o stl/lid_display_bezel_left.stl  -D 'PART="bezel_left"'  parts/lid_display.scad
openscad -o stl/lid_display_bezel_right.stl -D 'PART="bezel_right"' parts/lid_display.scad
openscad -o stl/driver_tray.stl             -D 'PART="driver_tray"' parts/lid_display.scad
openscad -o stl/faceplate.stl -D 'PART="plate"' parts/faceplate.scad
```

---

# Current status

- [x] Orange Pi 4 Pro received
- [x] OS image downloaded (`Orangepi4pro_1.1.0_debian_trixie_desktop_xfce_linux6.6.98.7z`) and extracted
- [x] Image checksum verified (SHA-256 OK)
- [x] microSD card acquired (32 GB minimum, 64 GB preferred; A2-rated for better random I/O)
- [x] Image flashed to card
- [x] First boot and HDMI output confirmed
- [x] Display sourced and fitted on the lid plate (GLE-131); bezel tape and plate VHB on order
- [ ] Keyboard/touchpad: new case and base shelf (GLE-201)
- [ ] RTL-SDR dongle acquired and working
- [ ] Heltec V3 integrated
- [ ] Case internals designed and printed
- [ ] Battery/power solution designed

## Open questions

- Keyboard/touchpad model (display decided: 10.1" panel, GLE-131), and the base shelf to stow it on
- Battery solution: capacity, chemistry, charging, and how it integrates with the 5 V/3 A requirement
- Boot device: microSD, eMMC module, or NVMe? (NVMe is fastest but adds cost and heat)
- Antenna strategy: what to mount, where, and how to route the feed
- Whether to add a powered USB hub inside the case or rely on the board's ports
- Cooling: heatsink vs. small fan, and how it fits the enclosure
- 4 GB vs. 8 GB RAM — is 4 GB enough long-term for the desktop use case?

## Notes

- Australian pricing carries a significant premium over USD. Local options worth checking: Core Electronics, Element14 Australia, Jaycar, Altronics, Officeworks (for storage). Watch for EOFY and Black Friday sales.
- Hardkernel ships internationally; compare landed cost (including import duties/GST) against local resellers.
