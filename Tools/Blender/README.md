# Blender sprites

Headless Blender 4.2 renders with Cycles on the CPU, so a GPU or display isn't needed.

- `kit.py` is the shared look: flat facets, an inverted-hull ink outline seen only by camera rays, sRGB colour picks, one warm key light from the camera's upper left with a cool fill and a rim, and the grass disc with a stone rim that foes stand on.
- `ram.py` models the Siege Ram, intact and cracked.

```sh
blender -b -P Tools/Blender/ram.py -- /tmp/ram
box=$(convert /tmp/ram/ram.png /tmp/ram/ram-cracked.png -background none -flatten -format "%@" info:)
for f in ram ram-cracked; do
  convert /tmp/ram/$f.png -crop "$box" +repage -resize 300x -bordercolor none -border 6 -strip Game/Art/$f.png
done
```

Both frames share one crop box, so swapping the texture at half health doesn't move the sprite.

Tower art stays painted. A Blender tower kit was prototyped for the Archer family and set aside, because at sprite size it read thinner and less characterful than the painted bodies, and the rank overlays from `Tools/Towers.swift` are already specific to each family and path.
