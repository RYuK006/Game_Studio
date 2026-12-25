# *Vespera Port* — Sound Bible

- **Audio Middleware:** Native Godot `4.7.2` `AudioBus` routing (`Master`, `SFX`, `Music_Radio`, `Ambience`, `VO`, `OS_UI`) + `AudioEffectReverb` zone overrides. Skip FMOD/Wwise licensing cost for VS.
- **Godot 4.7 Spatial Rule:** Every `AudioStreamPlayer3D` responding to interior/exterior reverb zones **must explicitly set `area_mask = 1`** (Godot 4.7 changed the default from `1` to `0`).
- **Music & Car Radio:** Offline `ACE-Step-1.5` (Tier 2: 2B `turbo` DiT, LM off, INT8 + offload via `uv` Python `3.11/3.12`) exported to loop-trimmed OGG Vorbis (q6, 44.1 kHz). Log every prompt/seed in `docs/ai-asset-log.md`.
- **SFX & Vehicles:** CC0 foley (Freesound CC0 filter / Sonniss GDC bundles) + RPM engine loops inspired by `fuji-drift/src/motor.js` resonance frequencies (`shell 84 Hz`, `collector 184 Hz`, `wastegate 2860 Hz`).
- **Voice Acting:** Open-source local TTS placeholders for VS **only** (never ship placeholders); budgeted consenting-adult human VO with informed-consent / anti-AI-cloning riders in Phase 4.
