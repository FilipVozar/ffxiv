# Changelog

## HuntFlag

### 1.1.0
- Settings moved to SND macro configs, so they're editable in the SND settings panel and survive GitHub updates.
- Version number printed in the debug output.

### 1.0.0
- Initial release:
  - Re-announced flags are ignored.
  - Waits until you're on the flag's map, then picks between flying directly and teleporting within the map first.
  - Terrain-following straight-line flights with stuck recovery, and a seamless hand-over to vnavmesh at 800 yalms.
  - Auto-targets the A rank at the flag; BossMod presets turn on for the fight and off afterwards.
  - Learns teleport time and flying speed from your trips.
