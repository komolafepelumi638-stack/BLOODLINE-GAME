# BLOODLINE
**Survive. Fight. Explore. Dominate.**

An original Android-focused 3D action game project inspired by open-world exploration and competitive shooter modes.

## Current prototype
- Godot 4 mobile-renderer 3D arena and third-person player
- Keyboard and touchscreen movement, sprinting and jumping
- Hitscan rifle and sidearm with ammo, reserve magazines and reloads
- First-person and over-the-shoulder aim views, recoil and muzzle flash
- Health and damage for the player and a pursuing, attacking enemy
- Touchscreen fire, aim, reload, weapon switch and view controls
- Generated lightweight shot sound and short-lived hit effects

## Run
Open this folder in Godot 4 and press Play. Keyboard controls: WASD or arrow keys to move, Shift to sprint, Space to jump, left mouse to shoot, right mouse to aim, R to reload, Q to switch weapons, and V to toggle first-person view. On touchscreen devices, use the on-screen movement and combat controls.

Android export still requires a configured Godot Android export template and Android SDK/JDK.

## Android performance target
The prototype keeps the 8 GB Android target light with the mobile renderer, primitive low-poly models, one active enemy, hitscan raycasts, short-lived hit effects, and a tiny generated shot sound instead of large audio or texture assets.

## Roadmap
- [x] Initial 3D project foundation
- [x] Basic player movement prototype
- [x] Mobile joystick and combat touch controls
- [x] Weapon, aiming and hitscan shooting system
- [x] Enemy AI and health/damage
- [ ] Camera look controls
- [ ] Vehicle prototype
- [ ] Small open-world test map
- [ ] Offline game modes
- [ ] Online multiplayer infrastructure

This is an original project. It is not affiliated with or endorsed by Activision, Krafton, Garena, or Rockstar Games.
