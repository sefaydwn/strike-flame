---
name: godot-mobile-performance
description: >-
  Diagnose Godot 4 Android/mobile FPS freezes, stutters, frame-time spikes,
  CPU/GPU/physics bottlenecks, node and resource leaks, and long-session
  performance regressions. Use for profiling, TDM stress tests, freeze
  investigations, object lifecycle audits, pooling, and performance budgets.
---

# Godot Mobile Performance Diagnostics

Use evidence-first diagnosis. Never label a suspected hotspot as the root cause without a measurement or reproducible test.

## Workflow
1. Reproduce with a fixed scenario: same map, mode, bot count, graphics settings, and duration. Record device, renderer, build, FPS/frame time, and when the stall begins.
2. Classify the symptom: full image freeze, input-only lock, audio continues/stops, crash/ANR, or gradual slowdown. Separate CPU main-thread, render/GPU, physics, audio, memory pressure, and deadlock hypotheses.
3. Inspect Godot Profiler/Monitors and Android logcat around the event. Compare process memory, node/object counts, physics time, render time, audio voices, and frame-time percentiles before and after.
4. Trace allocation and lifetime in hot paths: per-frame/per-shot node creation, timers, signal connections, tweens, raycasts, navigation queries, particles, decals, dropped items, audio players, and round-reset cleanup.
5. Change one measured cause at a time. Prefer bounded pools, concurrency caps, cached references, staggered AI work, and deterministic cleanup. Do not reduce physics tick rate or disable core combat as a first-line workaround.
6. Add a repeatable regression test or stress harness. Run the same scenario for multiple rounds and a sustained TDM soak; verify counts return to baseline after round transitions and match exit.
7. Re-profile on the target Android device. Headless smoke tests prove parsing/logic only; they do not prove GPU, thermal, memory, or device stability.

## Godot / Android checks
- Inspect CPU and GPU frame time independently; a stable FPS counter can hide periodic long frames.
- Track ObjectDB/node counts, RenderingServer resources, active particles, active audio voices, physics bodies, and navigation agents over time.
- Check signal/timer/tween ownership and stale references after respawn, round reset, map change, and scene teardown.
- Avoid unbounded raycasts, path requests, per-frame allocations, and unbounded visual/audio concurrency.
- For GL Compatibility mobile builds, verify actual target-device behavior; editor and headless results are not substitutes.
- Preserve gameplay correctness while optimizing. Every cap needs an explicit overflow policy and cleanup path.

## Reporting
State: reproduction steps, measured evidence, confirmed cause(s), changes, automated checks, and remaining device-only validation. If evidence is unavailable, label the cause unconfirmed.
