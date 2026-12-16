# CITY SURVIVAL

An offline, third-person 3D survival game prototype built with **Godot 4** and targeting Android.

## Implemented foundation

- Procedural outdoor map with randomized blockout buildings and trees.
- Third-person CharacterBody3D controller and spring-arm camera.
- Touchscreen movement joystick with corrected forward/backward direction.
- Touch camera-look area and mobile jump button.
- Mobile sprint button and desktop Shift sprint.
- Stamina drain while sprinting and automatic recovery while resting.
- HUD for health, hunger, thirst and stamina.
- Collectible food and water supplies.
- Procedural infected enemies: walkers, crawling infected, fast runners and a heavy mutant.
- Zombie AI that follows the player and deals damage at close range.
- Directional sunlight, procedural sky, ground and basic collision.
- Godot Compatibility renderer for broad Android support.

## Open the project

1. Install Godot 4.8 (or a compatible Godot 4 release).
2. Choose Import and select the repository's project.godot file.
3. Open the project and press F6/F5 to run the main scene.

## Controls

- **PC:** WASD or arrow keys to move, mouse to look, Shift to sprint, Space to jump.
- **Android:** left joystick to move, drag the right side to look, **CORRER** to sprint and **PULAR** to jump.
- Collect red supplies for food and blue supplies for water.

## Next milestones

1. Replace blockout geometry with optimized environment and character assets.
2. Add inventory, crafting and equipment.
3. Expand enemy combat with player weapons, hit reactions, sounds and better 3D character assets.
4. Add save/load and game-over/restart flow.
5. Test performance on Android hardware and export an APK.

The current geometry is a functional prototype, not final art. Visual quality and performance will be improved iteratively for real Android hardware. An Android APK has not yet been built or verified.
