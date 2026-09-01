"""
image_to_mem.py
Takes a real image, downsamples it, and produces every file the Verilog
testbenches need: pixels.mem, centroids_init.mem, expected_output.mem,
expected_centroids_final.txt - plus a before/after preview PNG.

This replaces the hand-picked synthetic test pixels with real photo data.
Usage:
    python3 image_to_mem.py <image_path> [--size WxH] [--k 4] [--iters 5]
"""
import sys
import argparse
from PIL import Image


def integer_kmeans(pixels, K, num_iterations, centroids):
    """Same integer-only, Manhattan-distance K-Means as kmeans_golden.py."""
    def manhattan(p, c):
        return abs(p[0]-c[0]) + abs(p[1]-c[1]) + abs(p[2]-c[2])

    assignments = [0] * len(pixels)
    for it in range(num_iterations):
        for i, p in enumerate(pixels):
            dists = [manhattan(p, c) for c in centroids]
            assignments[i] = dists.index(min(dists))

        sums = [[0, 0, 0] for _ in range(K)]
        counts = [0] * K
        for i, p in enumerate(pixels):
            k = assignments[i]
            sums[k][0] += p[0]; sums[k][1] += p[1]; sums[k][2] += p[2]
            counts[k] += 1

        centroids = [
            centroids[k] if counts[k] == 0 else
            (sums[k][0]//counts[k], sums[k][1]//counts[k], sums[k][2]//counts[k])
            for k in range(K)
        ]
    return assignments, centroids


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("image_path")
    ap.add_argument("--size", default="8x8", help="downsample target, e.g. 8x8 (default), 16x16")
    ap.add_argument("--k", type=int, default=4)
    ap.add_argument("--iters", type=int, default=5)
    args = ap.parse_args()

    w, h = (int(x) for x in args.size.lower().split("x"))
    num_pixels = w * h
    K = args.k

    img = Image.open(args.image_path).convert("RGB")
    # BOX filter averages each block of source pixels rather than picking one -
    # gives a more representative downsample than NEAREST for real photos.
    small = img.resize((w, h), Image.BOX)
    pixels = list(small.getdata())  # row-major, matches pixel_addr ordering in kmeans_top.v

    # Deterministic initial centroids: K pixels evenly spaced through the list,
    # NOT random - hardware and software must start identical every run.
    step = max(1, num_pixels // K)
    init_centroids = [pixels[min(i * step, num_pixels - 1)] for i in range(K)]

    assignments, final_centroids = integer_kmeans(pixels, K, args.iters, init_centroids)

    with open("pixels.mem", "w") as f:
        for p in pixels:
            f.write(f"{(p[0]<<16)|(p[1]<<8)|p[2]:06x}\n")

    with open("centroids_init.mem", "w") as f:
        for c in init_centroids:
            f.write(f"{(c[0]<<16)|(c[1]<<8)|c[2]:06x}\n")

    with open("expected_output.mem", "w") as f:
        for a in assignments:
            f.write(f"{a:01x}\n")

    with open("expected_centroids_final.txt", "w") as f:
        for c in final_centroids:
            f.write(f"{c[0]} {c[1]} {c[2]}\n")

    # visual preview: original (resized for viewing) vs quantized result
    quantized = Image.new("RGB", (w, h))
    for i, a in enumerate(assignments):
        quantized.putpixel((i % w, i // w), final_centroids[a])

    preview_scale = 240 // max(w, h)
    orig_preview = small.resize((w*preview_scale, h*preview_scale), Image.NEAREST)
    quant_preview = quantized.resize((w*preview_scale, h*preview_scale), Image.NEAREST)
    combined = Image.new("RGB", (orig_preview.width*2 + 20, orig_preview.height), "white")
    combined.paste(orig_preview, (0, 0))
    combined.paste(quant_preview, (orig_preview.width + 20, 0))
    combined.save("real_image_before_after.png")

    print(f"Image: {args.image_path} -> downsampled to {w}x{h} = {num_pixels} pixels")
    print(f"K={K}, iterations={args.iters}")
    print(f"Initial centroids: {init_centroids}")
    print(f"Final centroids:   {final_centroids}")
    print(f"\nExported: pixels.mem, centroids_init.mem, expected_output.mem, expected_centroids_final.txt")
    print(f"Preview saved: real_image_before_after.png")
    print(f"\n>>> Use these Verilog parameters for this run:")
    print(f">>> NUM_PIXELS={num_pixels}, ADDR_WIDTH={max(1,(num_pixels-1).bit_length())}, NUM_ITERATIONS={args.iters}")


if __name__ == "__main__":
    main()
