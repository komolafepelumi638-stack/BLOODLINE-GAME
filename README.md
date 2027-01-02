# BLOODLINE
**Survive. Fight. Explore. Dominate.**

An original Android-focused 3D action game project inspired by open-world exploration and competitive shooter modes.

## Current prototype
- Godot 4 mobile-renderer open world with hilly terrain, dirt roads, forest and settlements
- Keyboard and touchscreen movement, sprinting and jumping
- Hitscan rifle and sidearm with ammo, reserve magazines and reloads
- First-person and over-the-shoulder aim views, recoil and muzzle flash
- Enterable settlement buildings, an abandoned ruin and reusable low-poly cover, tree and rock scenes
- Patrolling enemies with line-of-sight detection, pursuit, attack and existing health/damage integration
- Ammo, health and weapon pickups plus a settlement-clear mission with completion/failure states
- Touchscreen movement, fire, aim, reload, weapon switch and view controls
- Generated lightweight shot sound and short-lived hit effects

## Run
Open this folder in Godot 4 and press Play. Keyboard controls: WASD or arrow keys to move, Shift to sprint, Space to jump, left mouse to shoot, right mouse to aim, R to reload, Q to switch weapons, and V to toggle first-person view. Enter the marked settlement to start its mission, then eliminate its defenders. Pickups are collected by walking over them. On touchscreen devices, use the on-screen movement and combat controls.

Android export still requires a configured Godot Android export template and Android SDK/JDK.

## Android APK delivery
The `Android APK` GitHub Actions workflow exports a Godot 4.2.2 ARM64 debug APK, verifies its package ID and signature, and publishes it as the `bloodline-android-debug-apk` workflow artifact. Start it from the repository's Actions tab or push a game/project change to `main`. This APK is debug-signed for testing and is not a Play Store release; a production release needs a private signing key.

## Android performance target
The prototype targets 8 GB Android devices with the mobile renderer, a deterministic low-poly terrain mesh, reusable primitive geometry, distance-based visibility culling, disabled real-time environment shadows, a small patrol group, hitscan raycasts, short-lived hit effects and a tiny generated shot sound instead of large audio or texture assets.

## Roadmap
- [x] Initial 3D project foundation
- [x] Basic player movement prototype
- [x] Mobile joystick and combat touch controls
- [x] Weapon, aiming and hitscan shooting system
- [x] Enemy AI and health/damage
- [x] Hilly open-world test map, explorable settlement and patrols
- [x] Pickups and a basic settlement-clear mission
- [ ] Camera look controls
- [ ] Vehicle prototype
- [ ] Offline game modes
- [ ] Online multiplayer infrastructure

This is an original project. It is not affiliated with or endorsed by Activision, Krafton, Garena, or Rockstar Games.
