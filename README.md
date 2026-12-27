# Dictator Poof

![Sarv Square](docs/screenshots/sarv.png)

<img src="docs/screenshots/pari.png" alt="Pari at her stall" width="49%"> <img src="docs/screenshots/bakery.png" alt="Choosing pastries" width="49%">

![car](docs/screenshots/image.png)
![car](docs/screenshots/image-1.png)


![fruit store](docs/screenshots/fruit-stall.png)

![Grandmas in persian language](docs/screenshots/image-2.png)

![browser](docs/screenshots/browser.png)
![outside view from home](docs/screenshots/image-3.png)

## Kaveh Lane

<img src="docs/screenshots/lane-firefight.png" alt="Gunfire across Kaveh Lane" width="49%"> <img src="docs/screenshots/cafe-firefight.png" alt="A patrol closes in outside the book café" width="49%">

<img src="docs/screenshots/park-assault.png" alt="Morality police striking a man in the park" width="49%"> <img src="docs/screenshots/park-arrest.png" alt="Officers forcing the group toward the van" width="49%">

## Run

Open `project.godot` in Godot 4.7.2 and press **F5**. To regenerate the models, run `python tools/models.py` with Blender’s `bpy==5.3.1` installed. Playing and packaging use the existing GLBs.

## Build

Extract the matching Godot export templates into `builds/templates/`. From the repository root run

```sh
python tools/package_game.py
```

For custom paths use `python tools/package_game.py "path/to/godot" "path/to/templates"`. The second folder contains `windows_release_x86_64.exe`, `linux_release.x86_64` and `web_nothreads_release.zip`.

Find all three ZIPs in `builds/`. Run `python tools/package_game.py --play` with Node.js installed to open the latest build in your browser. To test **Online duo** locally, open the invite in another browser on the same computer and choose **Online duo** there too. Remote play needs a shared HTTPS host running the server.
