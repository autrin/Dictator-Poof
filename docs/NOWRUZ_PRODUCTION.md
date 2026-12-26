# Nowruz production plan

Use the trip from the family garden to Bahar’s counter as the reference for the rest of the neighborhood. Open the Nowruz preview and select **Bakery Ride** to review pacing or **Bakery Arrival** to work on the encounter.

## Next playable changes, in order

1. **Make the passenger seat convincing.** Build the family sedan as a reusable scene. Start with the view from the back seat. Model the seat backs, dashboard, mirror, window frames and door trim at real scale. Keep the passenger anchors, wheel pivots and collider separate from imported art. Check sight lines during both turns.
2. **Give the family physical actions.** Replace the current boarding transition with walk, reach, open, sit and close animations. Start with the sister. Keep her gaze, scarf and pastry box attachments working before applying the rig to anyone else. Ensure a blocked door can recover after the player steps away.
3. **Let the player read the encounter.** Stage the van approaching within sight of the passenger window. Let the sister notice first. Use the opening door, footsteps and her change of posture to direct attention. Keep the translated objective and a visual cue for players with audio off. Test whether someone new can identify who to approach without coaching.
4. **Give one block a daily routine.** Connect the café, pastry counter and apartments with short visits and idle actions. Give walkers a reason to stop. Preserve a clear route around the patrol and a quiet area where players can linger. Add another block only after this one plays well.

## Ownership and saves

- Keep chapter decisions and objectives in Nowruz. Let NowruzLife sequence movement and signal arrivals. Keep path geometry in FamilyDrive and decorative activity in Neighborhood. Ambient walkers must never gate story progress.
- Move the car builder out of the chapter when introducing the sedan scene. Give the scene a small interface for seat transforms, wheel travel and lights. Keep story references out of the imported model.
- Treat each interaction as available, active, completed or interrupted. Define who controls movement, camera, input and prompts in each phase. Test pause, restart and continue during transitions.
- Store stable actor roles and story facts. Add defaults for older saves. Rebuild disposable scenery and decorative movement on load. If route samples change, test continuing from existing saves before changing their format.

## Art and performance

Use Blender for source models and export GLB to Godot. Keep a one-metre reference cube, a person and the actual player camera in the review scene. Check pivot placement, normals, collision, texture scale and material response in morning light and at night. Record source, license, edits and attribution for outside assets.

For a generator trial, use one rooftop cooler with a grille, feet and duct. Compare the model at street distance and from the closest reachable view. Count cleanup time, triangles, materials, texture memory and import issues. Reuse the best approved prop across buildings. Reserve custom modeling and animation time for faces, hands and the car interior.

Measure the same ride in a release build at a fixed resolution on the intended minimum hardware. Record frame times, draw calls, memory and loading time before and after each change. A 60 FPS target allows about 16.7 ms per frame. Check the worst turns and the evening light switch. Split large scenery batches by block if visibility culling becomes a constraint.

## Review before merging

Run the chapter, preview, profile and localization tests. Play in English and Persian. Compare fixed views from the garden, passenger seat, counter and gate. Verify no pedestrian blocks the family, the car clears the wall, the gift stays in hand and the player gets control back after arrival.
