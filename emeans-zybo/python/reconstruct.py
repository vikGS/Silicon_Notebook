import numpy as np
import matplotlib.pyplot as plt

IMG_W, IMG_H = 64, 64
NUM_PIXELS = IMG_W * IMG_H

def load_original_pixels(filepath):
    """Loads the original Verilog hex memory file to calculate error metrics."""
    pixels = []
    with open(filepath, "r") as f:
        for line in f:
            clean = line.split("//")[0].strip()
            if clean:
                val = int(clean, 16)
                pixels.append([(val >> 16) & 0xFF, (val >> 8) & 0xFF, val & 0xFF])
    return np.array(pixels[:NUM_PIXELS], dtype=np.float64)

def main():
    # 1. Load the generated hardware targets
    labels = np.loadtxt("golden_labels.txt", dtype=int)
    # usecols=(0, 1, 2) ensures we only parse the R G B integers, ignoring the hex comments
    centroids = np.loadtxt("golden_centroids.txt", dtype=np.uint8, usecols=(0, 1, 2))

    # 2. Map every label to its centroid color and reshape to 2D image
    reconstructed_flat = centroids[labels]
    reconstructed_img = reconstructed_flat.reshape((IMG_H, IMG_W, 3))

    # 3. Calculate Benchmarking Metrics (WCSS, MSE, PSNR)
    original_flat = load_original_pixels("pixels.mem")
    reconstructed_float = reconstructed_flat.astype(np.float64)

    mse = np.mean((original_flat - reconstructed_float) ** 2)
    wcss = np.sum((original_flat - reconstructed_float) ** 2)
    psnr = 10 * np.log10((255 ** 2) / mse) if mse > 0 else float('inf')

    print(f"=== Quantization Metrics ===")
    print(f"  Total WCSS : {wcss:.2f}")
    print(f"  MSE        : {mse:.2f}")
    print(f"  PSNR       : {psnr:.2f} dB")

    # 4. Display and save the result
    plt.figure(figsize=(6, 6))
    plt.imshow(reconstructed_img)
    plt.title(f"e-means Hardware Target (K=4)\nPSNR: {psnr:.2f} dB")
    plt.axis("off")

    out_filename = "reconstructed_target.png"
    plt.savefig(out_filename, bbox_inches='tight', dpi=150)
    print(f"\nSaved image visually verifying the clusters as {out_filename}")
    plt.show()

if __name__ == "__main__":
    main()
