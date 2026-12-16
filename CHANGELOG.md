# Changelog

## HuntFlag

### 1.3.0
- New setting `AetheryteBlacklist`: aetherytes never to teleport to, separated by `;` (default: The Macarenses Angle, whose exit from the city takes longer than flying from the next aetheryte).
- Debug output names the aetheryte chosen for an in-zone teleport.
- Fixed: emptying a text setting in SND fell back to its default instead of meaning "none".

### 1.2.0
- Re-announcements are now recognised for as long as the run is still travelling or fighting (previously only for 2 minutes after the first announcement).
- A re-announced flag near the mark you're fighting is ignored, even if the mob was pulled away from the original flag.
- Next flag announced mid-fight: the current fight continues with BossMod on until the mark dies. The new run waits for the kill, then carries on as usual (same zone: straight there; other zone: waits for your teleport plugin).
- The fight is tracked even with AutoBossMod off.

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
