# REAL DRIVE

Realistic 3D car driving game for Android, built with Godot 4.4.

## Status: first prototype
- Working: car physics (VehicleBody3D), steering, throttle, brakes, keyboard controls, third-person and first-person cameras.
- Car: the real CarConcept model (Khronos glTF Sample Assets, CC BY 4.0, see `assets/car/LICENSE-CarConcept.md`).
- PLACEHOLDER (not final art): road, sidewalks, buildings, lamps. They are simple boxes.
- Not yet built: touch controls, AI traffic, day/night, rain, garage, highway mode, LOD, occlusion culling, graphics settings.

## Controls (desktop test)
W/Up throttle, S/Down brake (reverse when stopped), A/D or arrows steer, Space handbrake, C toggles camera.

## Tests
`godot --headless --path . -s res://tests/smoke.gd` checks that the car accelerates, steers, brakes and the camera works.

## Android build
The GitHub Actions workflow `.github/workflows/android.yml` runs the tests, exports `REAL-DRIVE.apk`, and verifies its signature.
The APK is signed with the Android debug key, which installs fine for testing but is not for store release.
