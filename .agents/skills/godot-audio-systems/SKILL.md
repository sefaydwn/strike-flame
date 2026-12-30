---
name: godot-audio-systems
description: >-
  Implement, audit, and improve Godot game audio: weapon reload/fire SFX,
  sample-to-event mapping, AudioStreamPlayer pooling, AudioBus routing,
  spatial attenuation, concurrency limits, mix balance, and sound asset QA.
  Use when sounds are wrong, repetitive, harsh, clipped, too loud, or costly.
---

# Godot Audio Systems

Treat audio quality as source selection + event mapping + playback behavior + mix. A volume adjustment cannot repair a bad recording or incorrect event mapping.

## Audit before editing
1. Trace each gameplay event to its AudioManager key, stream resource, bus, player type, volume, pitch, and call site.
2. Build a compact event-to-file inventory for weapon fire, magazine out/in, bolt, pump, footsteps, impacts, UI, and ambience.
3. Check source duration, sample rate, channels, peak/clipping, silence, and whether the sound actually matches the event. Listen to candidate samples when possible; filenames alone are not proof.
4. Preserve provenance and license records for any replacement asset. Never silently download or commit unclear-license sounds.

## Runtime design
- Route categories through named buses (Master, SFX, UI, Ambience, Music); expose settings as dB values and keep master headroom below clipping.
- Reuse a bounded pool of AudioStreamPlayer / AudioStreamPlayer2D / AudioStreamPlayer3D nodes for frequent one-shots.
- Cap simultaneous copies of repetitive events; define priority/voice-stealing behavior so critical reload, hit, and objective cues remain audible.
- Use AudioStreamPlayer3D with intentional attenuation and max distance for world events; use 2D playback only for genuinely non-positional cues.
- Apply subtle pitch/volume variation only across compatible samples. Do not randomize reload mechanism sounds so much that timing or weapon identity changes.
- Keep reload phases synchronized with animation and weapon state. Distinguish magazine removal, insertion, bolt release, and pump action; do not play all phases for every weapon.
- Prevent duplicate event triggers during animation transitions, reload cancellation, weapon switching, and round reset.

## Validation
- Verify every weapon family and reload type in a repeatable test matrix.
- Check peak levels and bus headroom; listen at normal phone speaker and headphone levels.
- Test rapid fire / TDM concurrency for clipping, voice exhaustion, and frame-time spikes.
- Confirm pools return to baseline after scene changes and that audio settings persist.
- Do not claim audio is fixed until the actual replacement/mapping has been inspected and playback tested.
