# K-Means Colour Quantization Accelerator

Hardware K-Means palette reduction in Verilog on a Digilent Basys 3 (Artix-7). A Python host sends a 64×64 image over UART; the FPGA returns four palette colours and the cluster of every pixel, and the host rebuilds the 4-colour image.

![HDL: Verilog](https://img.shields.io/badge/HDL-Verilog-blue) ![Board: Basys 3](https://img.shields.io/badge/board-Basys%203-orange) ![Tool: Vivado](https://img.shields.io/badge/tool-Vivado-red)

<p align="center">
  <img src="docs/gradient.png" width="640" alt="Gradient test: input (left), FPGA output (right)"><br>
  <em>Gradient test: 64×64 input (left) and the 4-colour result from the FPGA (right).</em>
</p>

## How it works

```mermaid
flowchart LR
    subgraph PC["Host PC (Python)"]
        A["Resize to 64x64 RGB"]
        H["Rebuild 4-colour image"]
    end
    subgraph FPGA["Basys 3 (Artix-7)"]
        R["UART RX"] --> M[("Pixel BRAM")]
        M --> K["K-Means core: distance, nearest, accumulate, update"]
        K --> T["UART TX"]
    end
    A -- "12,288 bytes" --> R
    T -- "4,108 bytes" --> H
```

In each iteration every pixel goes to its nearest of four centroids (Manhattan distance), the colours in each cluster are summed, and each centroid is recomputed as sum ÷ count using integer division. An empty cluster keeps its old centroid.

## Specs

| | |
|---|---|
| Board | Digilent Basys 3 (Artix-7 XC7A35T) |
| Image | 64×64, 24-bit RGB |
| Algorithm | K = 4, Manhattan distance, integer arithmetic <!-- verify: metric in final RTL --> |
| Link | UART, 115,200 baud |
| Resources | 1,217 LUT (5.85%), 1,381 FF (3.32%), 3.5 BRAM (7.00%), 6 I/O |
| Power | 0.105 W total (0.072 W static, 0.033 W dynamic) |

## UART protocol

| Direction | Bytes | Content |
|---|---|---|
| PC → FPGA | 12,288 | 4,096 pixels × (R, G, B), row-major |
| FPGA → PC | 12 | 4 centroids × (R, G, B) <!-- verify: centroids sent before cluster IDs --> |
| FPGA → PC | 4,096 | Cluster ID (0 to 3) of each pixel |

LD1 lights when all pixels are received; LD0 lights when K-Means has finished.

## Results

<p align="center">
  <img src="docs/landscape.png" width="640" alt="Landscape test: input (left), 4-colour output (right)"><br>
  <em>Landscape test: input (left) and 4-colour output from the Python reference model (right).</em>
</p>

## Verification

- **Simulation:** ModelSim self-checking testbench against a Python golden model (64-pixel image, 5 iterations). All cluster IDs and all centroids matched.
- **Hardware:** 64×64 images sent over UART on the Basys 3; the 4-colour image was rebuilt from the FPGA's reply.
- **Open item:** the board's output is not yet compared automatically against the golden model.

## Run

1. In Vivado, create a project for part `xc7a35tcpg236-1`, add `rtl/` and `constraints/`, build the bitstream and program the board.
2. Set the COM port and image path in `sw/kmeans_uart_host.py` and run it.

## Limitations

- No frame header or checksum: one dropped byte shifts every later pixel.
- Transfer-bound: UART transfer takes far longer than the on-chip computation.

## Files

```text
rtl/           Verilog sources
tb/            testbenches
sw/            host script, golden model
constraints/   basys3.xdc
docs/          images
```
