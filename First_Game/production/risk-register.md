# *Vespera Port* — Risk Register (AO, Legal, License & Technical)

| ID | Category | Severity | Risk Description | Mitigation / Gate |
|---|---|---|---|---|
| R-01 | Storefronts | Critical | Steam/Epic/consoles prohibit or ban explicit AO + crime themes | Plan direct self-hosted installers + specialized adult storefronts; zero mainstream revenue assumption |
| R-02 | Payments | Critical | Visa/Mastercard/Stripe/PayPal ban explicit adult transactions | High-risk adult-friendly merchant processors + direct crypto/voucher rails; segregate merchant entity |
| R-03 | Legal Red Lines | Zero-Tolerance | Any minor/CSAE, non-consensual sexual violence, or actionable illegal blueprints creates global criminal liability | Hard lock: consenting 18+ adults only (26–56 named cast), zero sexual-violence depictions, purely fictional cyber/economy verbs, counsel audit pre-launch |
| R-04 | Age-Gating & Records | High | US state laws, UK OSA, EU DSA/DE indexing, 2257-equivalent recordkeeping if photoreal talent is hired | Regional age-gate, signed performer releases/ID records, AI disclosure log |
| R-05 | Repo Licenses | Blocker | `motionbricks/assets/motions` bars obscene/violent/illegal use; `humanoit` MetaHuman/`SAFE-Hair`/`Nano Banana`/`Stocking Tears` barred | Automated CI sweep (`tools/validation/check_provenance.py`) + `docs/asset-provenance.tsv` deny list |
| R-06 | Trademark IP | High | `fuji-drift` `r34.glb` models Nissan Skyline GT-R BNR34 (`SKYLINE` emblems) | Mandatory Blender de-brand & remodel before shipping (`assets/art/vehicles/`) |
| R-07 | Disk Space | High | `C:\` has `~52.2 GB` free (floor **`≥ 15 GB`**); Phase 3–4 + `ACE-Step` (`~10 GB`) exceed capacity | Sparse-checkout kept repo at `25.7 MB`; budget external SSD / archive before Phase 3 |
| R-08 | VRAM / GPU | High | Photoreal 3rd-person city on RTX 3050 6 GB Laptop | Baked `LightmapGI`, BC7/ORM, 3-ring `100 m` cell streaming, `≤ 4.8 GB` hard VRAM cap |
| R-09 | Missing Toolchain | Medium | No C++/MSVC/CMake/WinSDK; Blender exe missing in `Blender 5.1` folder | Pure GDScript + prebuilt zips only; reinstall Blender before Phase 1/2 |
| R-10 | Scope Creep | High | 3rd-person open world + 6 wards + 28 interiors is ambitious for indie/solo | Strictly gate Phase 2 VS (`2×2` blocks, 4 interiors) and preserve 4-ward ship fallback |
