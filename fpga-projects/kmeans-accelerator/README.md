# K-Means Accelerator (FPGA)

So this is a hardware version of K-Means color quantization. Basically it takes an image, picks 4 colors, and squishes the whole image down to just those 4 colors — but done in Verilog instead of software.

Constraints :
Everything's integer math — no floats. Kept it simple: 3 fixed iterations, no fancy "wait till it converges" logic, tested on a tiny 8x8 test image (64 pixels) downscaled from a sample_image using python .

Ran it against a Python "golden model" (same algorithm, same integer math) and compared outputs — RTL matches Python bit-for-bit. Every module has its own testbench, everything passes.

## What's in here

- `rtl/` — the actual Verilog modules (distance calc, min finder, centroid updater, FSM, top module)
- `tb/` — testbenches for each module
- `golden_model/` — the Python reference version
- `data/` — the .mem files (test pixels, expected outputs etc.)
- `results/` — waveform dump + the before/after comparison image



## Not done yet

No actual FPGA board stuff yet (no SD card loading, no pin constraints) — this is simulation only for now. Divider is just a plain `/`, not some optimized circuit, but fine for this scale.