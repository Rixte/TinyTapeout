<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

# Huss Huss Huss (Burger Version)

A VGA-based pixel-art animation inspired by the "HUSS HUSS HUSS" burger-wrapping meme. The design displays a burger being wrapped in paper, accompanied by the text "HUSS HUSS HUSS".

## How it works

The design uses Verilog to generate a 640×480 VGA display with 2-bit RGB colour channels.

A horizontal and vertical synchronisation generator (`hvsync_generator`) tracks the current pixel coordinates and produces the VGA timing signals.

The animation consists of several stages:

1. **Burger Display:** A pixel-art burger consisting of buns, lettuce, cheese, and a patty appears on wrapping paper.
2. **Left Fold:** The left side of the wrapping paper moves inward.
3. **Right Fold:** The right side of the wrapping paper moves inward.
4. **Bottom Fold:** The bottom section of the paper folds upward.
5. **Top Fold:** The top section folds downward to complete the wrapping.
6. **Final Seal:** A red seal appears on the completed wrapper.

The text "HUSS HUSS HUSS" is displayed above the animation using a custom 5×7 pixel font.

The graphics are generated directly from pixel coordinates using combinational Verilog logic, without requiring external memory or image files.

An internal frame counter advances with each VGA refresh, controlling the wrapping sequence. The animation repeats automatically after approximately 3 seconds at a 60 Hz refresh rate.

## How to test

The design can be tested using the TinyTapeout VGA Playground or a compatible VGA display setup.

### Using the VGA Playground

1. Open the TinyTapeout VGA Playground.
2. Load the project's Verilog source files, including `project.v` and `hvsync_generator.v`.
3. Set the top-level module to the module defined in `project.v`.
4. Run the simulation.
5. Observe the animated burger-wrapping sequence.

### Expected behaviour

- A dark blue background appears with a grey countertop.
- A pixel-art burger is displayed on wrapping paper.
- The paper progressively folds around the burger.
- A red seal appears when wrapping is complete.
- The text "HUSS HUSS HUSS" remains visible above the animation.
- The animation automatically restarts and repeats.

No user input is required.

### Testing on hardware

Connect a compatible VGA output adapter, such as the TinyVGA PMOD, to the TinyTapeout board.

The design uses the following output pins:

| Pin | Signal |
|-----|--------|
| `uo[0]` | Red bit 0 |
| `uo[1]` | Green bit 0 |
| `uo[2]` | Blue bit 0 |
| `uo[3]` | Vertical sync |
| `uo[4]` | Red bit 1 |
| `uo[5]` | Green bit 1 |
| `uo[6]` | Blue bit 1 |
| `uo[7]` | Horizontal sync |

The design requires a 25.175 MHz clock for its intended VGA timing.

## External hardware

- TinyTapeout-compatible board
- TinyVGA PMOD or equivalent VGA output interface
- VGA-compatible monitor

No additional switches, buttons, or sensors are required.
