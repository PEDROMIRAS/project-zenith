#!/bin/sh
# Rebuilds models/ and sounds/ from the downloaded packs (see the credits in README.md).
# PACKS=folder SOUNDS=folder GODOT=godot tools/build.sh
set -e
"$GODOT" --headless --path . --script tools/textures.gd
"$GODOT" --headless --path . --script tools/sounds.gd
"$GODOT" --headless --path . --import
# Textures seen in 3D: compressed on the GPU and with mipmaps.
sed -i 's/^compress\/mode=.*/compress\/mode=2/; s/^mipmaps\/generate=.*/mipmaps\/generate=true/; s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' models/textures/*.import
sed -i 's/^compress\/normal_map=.*/compress\/normal_map=1/' models/textures/*normal*.import
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --script tools/materials.gd
"$GODOT" --headless --path . --script tools/characters.gd
