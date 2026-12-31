#!/bin/sh
# Rebuilds models/, sounds/, props/, terrain/ and main.tscn from the downloaded packs (see the credits in README.md).
# PACKS=folder SOUNDS=folder CARDS=folder GODOT=godot BLENDER=blender tools/build.sh
set -e
"$GODOT" --headless --path . --script tools/textures.gd
mkdir -p props/textures
for job in houses furniture fabrics suit; do
	"$BLENDER" -b --python-exit-code 1 -P tools/scans.py -- "$PACKS" "$PWD" $job
done
# The people need the MPFB extension in Blender and the packs of MakeHuman in $PACKS/mh.
export PEOPLE="${PEOPLE:-$PACKS/people}"
"$BLENDER" -b --python-exit-code 1 -P tools/people.py -- "$PACKS" "$PWD" "$PEOPLE"
# The animals: their packs, unzipped, are in $PACKS/oga.
"$BLENDER" -b --disable-autoexec --python-exit-code 1 -P tools/animals.py -- "$PACKS/oga"
"$BLENDER" -b --python-exit-code 1 -P tools/sounds.py -- "$SOUNDS" "$PWD/sounds"
"$GODOT" --headless --path . --import
# Textures seen in 3D: compressed on the GPU and with mipmaps.
sed -i 's/^compress\/mode=.*/compress\/mode=2/; s/^mipmaps\/generate=.*/mipmaps\/generate=true/; s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' models/textures/*.import
sed -i 's/^compress\/normal_map=.*/compress\/normal_map=1/' models/textures/*normal*.import
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --script tools/materials.gd
"$GODOT" --headless --path . --script tools/characters.gd

# The world: plants photographed in Blender, then textures, props and the valley itself.
for job in island rocks; do
	"$BLENDER" -b --python-exit-code 1 -P tools/bake_plants.py -- "$PACKS/phm" "$CARDS" $job
done
# The original .blend files of the trees and plants, with their light versions; -Y: no scripts inside them are run.
for job in fir_a fir_b fir_c young_a young_b young_c broad slim bush floor; do
	"$BLENDER" -b -Y --python-exit-code 1 -P tools/bake_trees.py -- "$PACKS/phb" "$CARDS" $job
done
"$GODOT" --headless --path . --script tools/props.gd -- textures
"$GODOT" --headless --path . --import
sed -i 's/^compress\/mode=.*/compress\/mode=2/; s/^mipmaps\/generate=.*/mipmaps\/generate=true/; s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' props/textures/*.import terrain/textures/*.import
# Not for terrain/: its normals carry the roughness in the alpha channel.
sed -i 's/^compress\/normal_map=.*/compress\/normal_map=1/' props/textures/*normal*.import
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --script tools/props.gd
"$GODOT" --headless --path . --script tools/world.gd
# The picture of the minimap: this one opens a window.
"$GODOT" --path . --script tools/map.gd
"$GODOT" --headless --path . --import
