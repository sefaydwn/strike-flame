# Incoming map assets

This folder is the intake reference for the two candidate maps. GitHub's browser upload limit may reject large binary files; do not waste time repeatedly retrying oversized uploads.

## If the files exceed GitHub's limit

Upload the original files to Google Drive (or another cloud file host) and share a viewer link that allows access to anyone with the link. Send the folder link in the chat. Do not send passwords or private account credentials. The link must expose the actual files for download; if access is blocked, change the share permission.

## What to include

- Both original map files, without renaming or converting them.
- All companion files and folders: textures, materials, .bin files, and any archive contents required by the map.
- The completed SOURCE_TEMPLATE.txt with source URL, author, license and intended engine.

Preferred formats are .glb or .gltf, but leave any other extension unchanged. In particular, do not assume .glp is glTF; its actual format must be identified first.

A map in this folder or a shared drive link is not automatically active in the game. It must pass format, license, topology, collision, navigation and Android performance checks before being wrapped as the playable maps/dust_ii scene.
