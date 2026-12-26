# Dictator Poof
![Game Screenshot](docs/screenshots/kaveh-lane.png)
**Nowruz. A garden, a family, and the first visit of the year.**
![Morality Police Screenshot](docs/screenshots/morality%20police.png)
![Shahnameh Bookshop and Women Life Freedom Screenshot](docs/screenshots/Shahnameh%20bookshop%20and%20woman%20life%20freedom.png)

A first-person resistance game set in a fictional Iranian neighborhood.
The opening follows a family through Nowruz: wake up, open the garden blinds,
stop for pastries, face a morality patrol with your sister, and gather at your
grandparents' home for Sal Tahvil, lunch, and Hokm. The book café serves coffee
at outdoor tables and carries four real Persian literary titles with original
cover designs and short descriptions. Story text supports English and Persian.

Ramadan is reserved for a later chapter. The Nowruz café serves during the day.
The family walks to the car and into the houses; trips use a moving back-seat
view. A marked patrol van arrives and two uniformed officers approach before
the bakery confrontation. Relatives eat at the table while a cook works at
the counter. Interiors include original patterned carpets, tilework, curtains,
ceramics, and chandeliers. At Grandma’s Hokm table, choose trump from five
cards, then play a partnership hand with your cousin across from you. Each
relative lays down a card in turn. The winning card is edged in gold before
you collect the trick. Three optional album pictures follow the visit from
the family Haft-Seen to Bahar’s counter and Grandma’s tea table. Collect all
three to read Grandma’s inscription.

After the dinner visit, read your cousin’s note on the blue **Kaveh Lane** gate
across the street. Collect the pistol case and enter the original armed mission,
including the guards with your face pictures. You can stay with family or at the
café until you choose to leave. **Kaveh Lane / Night Mission** on the title screen
also starts that mission directly.

Restore the three amber power boxes, then return to the speaker beside the
rug near your starting point. Each restored box lights nearby homes and heals
25 health. Evade or fight the patrols. After winning, choose **Join your
friends** to explore the lit street, or **Replay the night** to start again.

The north passage leads to a private courtyard house. Guests dance, share wine,
and joke together. Speak with the host to hear why the gathering must stay
private. A patrol entering the house breaks up the party.

## Play

Import `project.godot` into **Godot 4.7.2 Standard**, then press **F5**.
No .NET SDK or export is needed.

Enter your name and choose **Wake up** to start the visit or **Kaveh Lane /
Night Mission** to play the lane directly. On your next visit, choose your
name and **Continue playing**. **New profile** starts a separate game.
The game saves locally every five seconds during play, on pause, on normal
exit and at story milestones. It keeps the previous save as a backup.
Continue restores your position and view, the family’s journey, your pastry
box or Hokm hand, and progress in the lane. After a defeat, retry returns to
your last living save. Save files live in Godot’s `user://profiles/` folder.
The F6 chapter previews run independently of player profiles.

To start partway through Nowruz in the Godot editor, open
`scenes/nowruz_preview.tscn`, select **NowruzPreview** in the Scene dock,
and choose **Start At** in the Inspector. Press **F6** (Run Current Scene).
Choose **Wake Up**, **Bakery Ride**, **Bakery Arrival**, **Visit Grandma**, or **Family Lunch**.
**Bakery Ride** starts beside the car as the family walks out. Look around
from the back seat during the ride. **Bakery Arrival** skips the drive.
At lunch, the family is eating and you can walk to the card table to play Hokm.
Restarting the story in this preview returns to the selected moment.
The existing `scenes/grandmas_visit.tscn` shortcut still opens at Grandma’s door.

To play only Hokm in the Godot editor, open `scenes/hokm.tscn` in the
FileSystem dock and press **F6** (Run Current Scene). Choose trump and play
with the mouse. **F2** switches language and **F8** stops the run.

For the Nowruz bakery, open `scenes/pastry_shop.tscn` and press **F6**.
Click the trays to pack four pastries. You can put the last one back before
wrapping the box. In the story, your sister carries it to Grandma’s. Press
**E** beside the tea table to offer what you picked.

| Control | Action |
| --- | --- |
| WASD / mouse | Move / look |
| Shift / Ctrl / Space | Sprint / crouch / jump |
| E | Advance nearby story interactions, browse books, order coffee, sit or speak |
| F | Drink water in the family chapter |
| C | Photograph a nearby album subject when its prompt appears |
| J | Open or close the family album. Unfilled pages give clues |
| Mouse / left click | Choose trump and play legal cards at the Hokm table |
| Left click / R | Fire / reload in the night mission |
| H | Holster or draw the gun in the night mission |
| F2 | Switch between English and Persian during play |
| Esc | Pause / resume |

Entering the lane starts a short flourish followed by looping background music.
Adjust it with **Music volume**; **Sound** mutes music and effects.
See [music credit](docs/MUSIC.md).

The menu offers language, sound, music volume, blood, and sensitivity settings. The neighborhood is
still a stylized prototype with procedural characters and geometry.
It is not a finished realistic city or a completed historical campaign.

## Contribute

To contribute, fork this repository, create a branch in your fork, and submit
a pull request to this repository. Collaborators with write access may create
a branch here directly. See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

Example contribution: add another graffiti slogan.
Open `scenes/graffiti_wall.tscn`, duplicate the **Slogan** node, and give the
new node a descriptive name. Edit its **Text** in the Inspector, then adjust
its position and font size so both slogans fit on the wall without overlapping.
Keep the Persian language and right-to-left settings, and enter Persian text
in reading order; do not reverse it. You can write in other languages, as well. Save, open `scenes/graffiti_preview.tscn`,
and press **F6** to check the result. Include the slogan's meaning and any
historical source in your pull request.

The family chapter lives in [nowruz.gd](scripts/nowruz.gd), with shared
[café](scripts/book_cafe.gd), [furniture](scripts/domestic_props.gd), and
[Hokm rules](scripts/hokm_rules.gd). The night neighborhood is built in
[world.gd](scripts/world.gd). [Nowruz choreography](scripts/nowruz_life.gd)
coordinates arrivals; [actor motion](scripts/actor_motion.gd) follows authored
routes with swept collision. The two encounters share [patrol art](scripts/patrol_visual.gd).
Mission state lives in [game.gd](scripts/game.gd),
movement in [player.gd](scripts/player.gd), and patrol behavior in
[guard.gd](scripts/guard.gd). See [the party house notes](docs/PARTY_HOUSE.md)
for the new scene and reusable character model.

## [docs/Iran WORLDBUILDING.md](docs/IRAN%20WORLDBUILDING.md)

Use **[docs/Iran WORLDBUILDING.md](docs/IRAN%20WORLDBUILDING.md)** as the greatest source of inspiration and ideas for this project.

[Story and creative direction](docs/STORY.md) · [Iran references](docs/RESEARCH.md)

## License and project identity

Original source code is licensed under [GPL-3.0-or-later](LICENSE). The
project was founded and is directed by **Autrin Hakimi**. Original documentation
and procedural art use the same license unless otherwise identified. Preserve
applicable copyright, license, and warranty notices when redistributing; see
[NOTICE](NOTICE) for scope and distribution requirements, including the
mandatory preservation of copyright and author attribution under GPLv3
section 7(b). Separate releases under different names are allowed, but must
retain credit for Autrin Hakimi and contributors in their accompanying notices.
Avoid implying official
endorsement of modified releases; see [TRADEMARKS.md](TRADEMARKS.md).
Contributors are welcome and credited in [CONTRIBUTORS.md](CONTRIBUTORS.md).
For optional reuse credit, see [CITATION.cff](CITATION.cff).

## Checks

With Godot on PATH:

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 60 --script tests/nowruz.gd
godot --headless --path . --fixed-fps 60 --script tests/nowruz_preview.gd
godot --headless --path . --fixed-fps 60 --script tests/smoke.gd
godot --headless --path . --fixed-fps 60 --script tests/profiles.gd
```

Tested on Windows with Godot 4.7.2: integration checks cover the family story,
Hokm, café interactions, language switching, collision, and the night mission.
Rendered views were inspected on an RTX 4070 Laptop GPU.
A full manual playthrough and performance benchmark remain to be done.

## Credits

Original code and procedural art: [GPL-3.0-or-later](LICENSE).
The three album illustrations have [artwork and license notes](assets/album/README.md).
Bundled Persian font: [Vazirmatn, SIL OFL 1.1](assets/fonts/vazirmatn/OFL.txt),
by the Vazirmatn Project Authors. [Source and credits](assets/fonts/vazirmatn/README.md).
The existing face image in `assets/textures/faces/` is separate from these
original assets; its provenance/license needs recording before distribution.
See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the asset inventory
and release requirements, including Godot engine attribution for exported games.
