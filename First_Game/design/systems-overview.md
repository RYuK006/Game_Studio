# *Vespera Port* — Systems Overview

> **Canonical Time Ratio:** `1 real sec = 1 in-game min` · `PlatformSim` ticks every `5 real sec = 5 in-game min`.  
> **Fiction Guardrail:** All terminal verbs, subnet graphs, and ledger routing rules are abstract game systems — zero real-world hacking, malware, phishing, or laundering blueprints.

## 1. Loop 1 — The Platform (`PlatformSim`, `LedgerService`)
- **5 Node Tiers:** Safehouse Mini-Rig (`20` cap), Server Bunker Rack (`60`/rack ×4), Garage Proxy Relay (`15`), Colocation Cage (`120`, Act I+), Offshore Dock Relay (`200`, Act II+).
- **Coupled Metrics:** `bandwidth_used/cap`, `uptime_pct` (`< 0.85` churn), `thermal_load` (linked to Bunker breaker power), `latency_ms`, `rack_integrity`.
- **Disruptions:** Viral traffic surges, hostile **"Blackout Wave"** capacity floods (rate-limit / reroute / jammer counters), **Gateway Seizure Countdowns** (`2–15m`).
- **Policy × Heat Matrix:**
  - `CONSERVATIVE` — `1.0×` rev · `+0.2` heat/hr · low paranoia
  - `PERMISSIVE` — `1.8×` rev · `+1.4` heat/hr · moderate paranoia
  - `SYNDICATE_COERCED` — `3.0×` rev · `+3.2` heat/hr · severe paranoia
  - `WHISTLEBLOWER_SABOTAGE` — `0.4×` rev · `−2.0` heat/hr · Plea Leverage boost
- **Fictional 3-Bucket Ledger:** `VSP-Fiat` (street cash, raid-seizable), `Hot Ledger` (traceable, freezable at Heat T5), `Cold Hardware Wallet` (physical prop, freeze-immune, raid-seizable → Evidence Lockup). Abstract front-company shell-routing trades time + fee (`5–20%`) vs. Audit Flags.
- **Doxxing & Paranoia (`0–100`):** Doxx `60` = warnings; `85` = Raid Timer (`10–30` in-game min). Paranoia bands: `low (0–34)`, `strained (35–69)`, `spiraling (70–100, diegetic UI glitches & ADS sway)`.

## 2. Loop 2 — Hacking & Cyber-Warfare (Tactile Hybrid)
- **Diegetic `SubViewport` OS:** Single active focus viewport (`1024×640` laptop / `512×896` phone / `1280×720` bunker wall); idle monitors throttled (`1–4 Hz` / shaders). Mouse/controller node graph + optional CLI.
- **9 Fictional Verbs:** `scan`, `ping`, `route`, `mask`, `hijack`, `trip`, `pull`, `scrub`, `abort`.
- **Leverage & CCTV:** Intel flags unlock `[LEVERAGE: ...]` dialogue choices. Single recycled `512×288` CCTV `SubViewport` supports tagging & 20–45s feed loops.
- **Physical 3rd-Person Sabotage:** Wi-Fi proximity drops (`6–10 m`), fuse boxes (power/darkness/cooling trade-off), signal jammers (`25–45s`), air-gapped hardware dongles.

## 3. Loop 3 — Living Open-World Sandbox
- **World & AI:** 24h coastal rain/neon cycle, 20–40 named NPC schedules, pooled `NavigationServer3D` crowd bubble (`60–90 m`, `24–36` active rigs in VS), 4 vendors (Fence, Mechanic, Hardware Broker, Info Broker) with heat-scaled markups.
- **Vehicles (`VehicleRig3D`):** Custom 4-raycast `RigidBody3D` at `120 Hz` substep porting `fuji-drift/src/driving.ts` math (`tanh` slip, friction circle, grips `1.87/1.73/1.55`, AWD `0.625 → 0.705`, handbrake `85%` cut, scrape scrub). Static proxy swap when parked/unloaded.
- **Combat, Safehouses & 5-Tier Heat:** High-lethality tactical cover noir (3–5 pistol shots lethal). `Burn Protocol` wipes local evidence & locks safehouse. Heat: **T1 `Local PD` → T2 `Cyber Task Force` → T3 `Syndicate Hit Squads` → T4 `Joint Task Force` → T5 `Federal Raid`**.

## 4. Non-Reload Capture State Machine
`ActiveFreeRoam → AssetSeizure → Interrogation (Civic Spire, dynamic exhibits) → HoldOut (→ playable 15–25 min PrisonEscapeArc) / PleaDeal / BribeOut`. Seized Cold Wallets enter `evidence_lockup` (recoverable via later heist).

```mermaid
flowchart LR
    L1["Loop 1: Platform"] -->|"funds gear/bribes"| L3["Loop 3: Sandbox"]
    L1 -->|"policy/coercion"| P["Pressure: Heat / Paranoia / Raid"]
    L2["Loop 2: Hacking"] -->|"scrubs trace / migrates"| L1
    L2 -->|"locks/lights/tags"| L3
    L3 -->|"physical sabotage / dongles"| L2
    L3 -->|"gunfire / witnesses"| P
    P -->|"floods / seizures"| L1
    P -->|"phantom UI / sway"| L2
    P -->|"squads / Raid -> Capture FSM"| L3
```
