# Character model upload folder

Upload the character model into this folder on GitHub, then tell Claude it is ready.

## How to upload
1. Open the repo on GitHub and go to `godot/assets/characters/incoming/`.
2. Click **Add file > Upload files** and drop the file in.
3. Commit the upload to `main`.

## Limits
- GitHub's web upload accepts files up to **25 MB** per file. Larger files need to be shrunk first.
- Prefer a single **.glb** file, which contains the mesh, textures and animations.
- If the model has separate textures, upload them in the same folder and keep the same names.

## Before uploading (recommended)
- Textures at 2048 px or smaller, saved as JPEG where there is no transparency.
- About 30,000 to 50,000 triangles for the whole character, so it runs on phones.
- No unused objects, materials, cameras or lights.

Do not upload keystores, exported builds or anything you don't have the licence to use in a published game.
