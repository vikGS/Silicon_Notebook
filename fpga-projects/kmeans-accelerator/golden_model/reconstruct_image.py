"""
reconstruct_image.py
Rebuilds the quantized image from cluster assignments + final centroids,
for both the Python golden model and the Verilog simulation output, and
saves a side-by-side PNG comparison. If they're pixel-identical (which they
should be - hardware matches golden), the images will look identical.
"""
from PIL import Image

# --- Golden model result (from kmeans_golden.py) ---
golden_assignments = [0,0,0,0, 1,1,1,1, 2,2,2,2, 3,3,3,3]
golden_centroids = [(11,11,11), (200,20,23), (21,202,20), (21,21,197)]

# --- RTL simulation result (from tb_kmeans_top.v console output - copied here) ---
rtl_assignments = [0,0,0,0, 1,1,1,1, 2,2,2,2, 3,3,3,3]
rtl_centroids = [(11,11,11), (200,20,23), (21,202,20), (21,21,197)]

GRID = 4  # 4x4 test image
SCALE = 40  # upscale each pixel for visibility


def build_image(assignments, centroids):
    img = Image.new("RGB", (GRID, GRID))
    for i, cluster in enumerate(assignments):
        x, y = i % GRID, i // GRID
        img.putpixel((x, y), centroids[cluster])
    return img.resize((GRID * SCALE, GRID * SCALE), Image.NEAREST)


golden_img = build_image(golden_assignments, golden_centroids)
rtl_img = build_image(rtl_assignments, rtl_centroids)

combined = Image.new("RGB", (GRID * SCALE * 2 + 20, GRID * SCALE), "white")
combined.paste(golden_img, (0, 0))
combined.paste(rtl_img, (GRID * SCALE + 20, 0))
combined.save("golden_vs_rtl_comparison.png")

match = (golden_assignments == rtl_assignments) and (golden_centroids == rtl_centroids)
print(f"Golden vs RTL match: {match}")
print("Saved golden_vs_rtl_comparison.png (left=Python golden, right=RTL simulation)")
