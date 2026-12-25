# ADR-002: Custom Raycast `RigidBody3D` (`VehicleRig3D`) Over Jolt `VehicleBody3D`

- **Status:** Accepted
- **Context:** Godot 4.7.2's Jolt wrapper does not expose native Jolt `VehicleConstraint` / `WheeledVehicleController`. `VehicleBody3D` carries documented freeze-while-compressed `NaN` transform hazards and opaque suspension tuning.
- **Decision:** Implement **`VehicleRig3D`** as a custom 4-raycast `RigidBody3D` at `120 Hz` effective substep (`2 × 60 Hz`), porting `fuji-drift/src/driving.ts` (MIT) slip curve (`tanh`), friction circle, surface grips (`1.87 / 1.73 / 1.55`), rear-biased AWD (`0.625 → 0.705`), handbrake (`85%` rear cut), and scrape scrub. Swap parked/streamed cars to `StaticBody3D` proxies instead of freezing mid-compression.
- **Consequences:** Deterministic wet-asphalt noir drift feel, zero `VehicleBody3D` freeze-`NaN` risk, testable headless via `gdUnit4`.
