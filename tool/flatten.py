"""Removes the alpha channel from store art and iOS icons; both stores refuse it. Run after tool/art.dart and tool/shots.dart."""
from concurrent.futures import ProcessPoolExecutor
from glob import glob
from PIL import Image

def flat(path):
    Image.open(path).convert("RGB").save(path, optimize=True)

if __name__ == "__main__":
    files = [f for f in glob("store/**/*.png", recursive=True) + glob("ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png") + glob("docs/img/*.png") if "docs" not in f or f.endswith(("day.png", "night.png", "share.png"))]
    with ProcessPoolExecutor(3) as pool:
        list(pool.map(flat, files))
