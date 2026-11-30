# Incoming map assets

Upload the two map files into this folder.

Preferred format: `.glb` (binary glTF). If the files are actually `.glp`, leave their extensions unchanged and include any companion files/folders that came with them.

Before uploading, check each file size:
- GitHub web uploads are generally limited to 25 MiB per file.
- Git's normal file limit is 100 MiB; larger files need Git LFS or another asset hosting route.

Please also add a small `SOURCE.txt` file with:
- Original download page or repository URL
- Asset author
- License (if shown)
- Whether each map is intended for Godot / Unity / Unreal

Do not rename or convert the source files. Once uploaded, the map files and their companion textures/materials can be inspected and then copied into the game's production asset paths if compatible.

This folder is an intake area only; files here are not automatically active in the game.
