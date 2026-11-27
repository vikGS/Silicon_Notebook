import sys, time
import serial
from PIL import Image

COM_PORT   = sys.argv[1] if len(sys.argv) > 1 else 'COM19'   # python kmeans_uart_host.py COM19
BAUD_RATE  = 115200
IMG_SIZE   = 64                           # must match IMG_PIXELS = IMG_SIZE**2 in basys3_master_top.v
TOTAL_PIXELS = IMG_SIZE * IMG_SIZE
RX_EXPECTED  = 12 + TOTAL_PIXELS          # 4 centroids x 3 bytes + 64 cluster ids = 76


def main():
    print(f"Loading and resizing image to {IMG_SIZE}x{IMG_SIZE}...")
    img = Image.open('sample_photo.png').convert('RGB').resize((IMG_SIZE, IMG_SIZE))
    pixels = list(img.get_flattened_data()) if hasattr(img, 'get_flattened_data') else list(img.getdata())

    tx_buffer = bytearray()
    for r, g, b in pixels:
        tx_buffer += bytes((r, g, b))

    print(f"Connecting to {COM_PORT} at {BAUD_RATE} baud...")
    with serial.Serial(COM_PORT, BAUD_RATE, timeout=1) as ser:
        time.sleep(1)
        ser.reset_input_buffer()
        print(f"Sending {len(tx_buffer)} bytes to FPGA...")
        ser.write(tx_buffer)
        ser.flush()
        print("Waiting for results (LD1 = all pixels received, LD0 = K-means finished)...")

        rx_buffer = bytearray()
        start = time.time()
        while len(rx_buffer) < RX_EXPECTED and time.time() - start < 20:
            rx_buffer += ser.read(RX_EXPECTED - len(rx_buffer))

    if len(rx_buffer) != RX_EXPECTED:
        print(f"[TIMEOUT] Only received {len(rx_buffer)} of {RX_EXPECTED} bytes.")
        print("Press BTNC (reset) on the board, check LD1/LD0, and retry.")
        sys.exit(1)        # don't try to reconstruct from partial data

    print(f"All {RX_EXPECTED} bytes received.")
    centroids = []
    for i in range(4):
        r, g, b = rx_buffer[3*i], rx_buffer[3*i+1], rx_buffer[3*i+2]
        centroids.append((r, g, b))
        print(f"Centroid {i}: ({r}, {g}, {b})")

    cluster_ids = rx_buffer[12:]
    out_pixels = [centroids[c if c < 4 else 0] for c in cluster_ids]
    out_img = Image.new('RGB', (IMG_SIZE, IMG_SIZE))
    out_img.putdata(out_pixels)
    out_img.resize((512, 512), Image.NEAREST).save('real_image.png')
    print("Done! Saved real_image.png")


if __name__ == '__main__':
    main()
