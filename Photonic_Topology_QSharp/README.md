# Photonic Topology Lab | Q#

A flat, English-language research sandbox: hollow-core optics, MicroLED/MOSAIC-inspired data links, quantum transduction, and a separate topological terminal model. Physics and gates are Q#; Python loads code, samples the circuits, and writes telemetry. No credentials are required for the local workflow.

## Run on Windows

From the extracted folder in PowerShell, with a supported Python installation:

```powershell
py -m pip install -r requirements.txt
py run.py test --full
py run.py demo --shots 1024 --out run.ndjson
py run.py qir --out braid.ll
```

`python` can replace `py` on other operating systems. The tests and the Base-profile QIR compilation were exercised locally with QDK 1.35.0. The ZIP has a single project directory with no nested directories. The launcher reads the `.qs` modules in dependency order, so it does not need a nested `src` project layout. No job is submitted by any bundled command. The fixed seed is used with successive QDK evaluations, not re-seeded batched shots.

## What each layer means

| File | Implemented model | Important limit |
|---|---|---|
| `Optics.qs` | Periodic 1D Yee update for normalized Maxwell fields; harmonic waves and interference; Snell and Fresnel s/p coefficients; symmetric glass wall interference and near-grazing resonance; capillary phase and group index; group velocity, delay, loss, Gaussian pulse broadening and coupling. | The 1D grid and the slab/capillary models cannot replace an electromagnetic eigenmode solution of a real microstructured cross-section. A supplied dB/km parameter, not the ray diagnostic, drives the link budget. |
| `Mosaic.qs` | Parallel classical MicroLED lanes, one-pole emitter response, optical crosstalk, OOK threshold model, raw and payload throughput, energy per bit, IID frame survival. | The published MOSAIC prototype uses multicore imaging fiber, not the modeled telecom hollow-core segment. Energy, BER, and loss parameters here are illustrative, not MOSAIC measurements. Gross prototype-scale rate is used only as a throughput reference. |
| `QuantumLink.qs` | Bose occupation; both added-noise references; ideal converter cooperativity/efficiency; dark eigenvector; three-mode digital STIRAP; dual-rail single-excitation pure-loss circuit and phase error. | The loss circuit does not simulate a thermal boson bath or a full transducer. The dephasing expression assumes a plus state and exponential coherence decay. Converter formula is on resonance in the linearized beam-splitter model. |
| `Topology.qs` | Open Kitaev-chain Jordan-Wigner evolution; bulk BdG dispersion and class-D invariant; splitting and activated error; Dirac-type continuum reduction, mass wall and localization; SSH photonic analogue; Majorana braid words in the even-parity subspace. | A bare hollow-core fiber does not host superconducting Majorana zero modes. The architecture puts hypothetical topological modules at the optical terminals, separated from the optical link by transduction. The SSH edge state is an optical analogue, not a fermionic MZM. |
| `Platform.qs` | Integrates and reports separate fiber, classical, communication, and terminal metrics. The demo uses the modeled conditional survival to parameterize a Q# dual-rail circuit. | No physical Majorana-to-photon transducer, syndrome extraction, real transport hardware, or end-to-end entanglement demonstration is claimed. |
| `Regression.qs` | 7,200 generated numerical assertions across 20 formula families, with distinct analytic inputs and expected values. The launcher adds 32 targeted checks. | Analytic cross-checks verify software behavior against equations, not real devices. The large part of the Q# source is executable regression coverage, not additional physics logic. |

## Equation map from the preceding analysis

| Eq. | Q# location | Convention |
|---|---|---|
| 1 | `Optics.Delay` | L times n_g over c. |
| 2 | `Optics.DelayGain` | Relative propagation gain, not whole-application gain. |
| 3 | `Optics.PathDelay` | Add transceiver, switch, protocol, queue, and serialization times. |
| 4 | `Optics.DbTransmission`, `Optics.OpticalPower` | Power uses 10^(-A/10), not the amplitude factor. |
| 5 | `Mosaic.GrossRate`, `Mosaic.PayloadRate` | Lanes times line rate, with separate payload efficiencies. |
| 6 | `QuantumLink.ThermalOccupation` | Equilibrium Bose occupation; no pump heating assumption. |
| 7 | `QuantumLink.TransduceInputRef`, `TransduceOutputRef` | Output-referred noise equals efficiency times input-referred noise. |
| 8 | `QuantumLink.DarkVector`, `DarkPassageShot` | Resonant ideal dark state; finite-time digital passage can populate the middle mode. |
| 9 | `Topology.BilinearOnOccupation`, `FermionParity` | For c=(gamma_0+i gamma_1)/2, i gamma_0 gamma_1=2n-1; (-1)^n=1-2n. |
| 10 | `Topology.KitaevBulk`, `KitaevStep` | Open spinless p-wave chain; gapped nontrivial bulk for abs(mu)<2t and nonzero pairing. |
| 11 | `Topology.SplittingEnvelope`, `SignedSplitting` | Energy splitting envelope, optionally oscillatory; not a probability. |
| 12 | `Topology.ThermalActivation`, `ErrorDuring` | Boltzmann suppression and a separate Poisson rate-times-duration model. |
| 13 | `Mosaic.Amdahl` | Local speedup is an input, not measured. |
| 14 | `QuantumLink.LinkHeuristic` | Reported next to conditional success and fidelity, never treated as a verified probability. |

## Physical reading of the demo

`FiberReport` uses a gas index of 1.00027 at 1550 nm, capillary radius 15 um and length 1 km. It computes a phase index slightly below one, a group index above one and a propagation delay near 3.339 us. A phase velocity greater than c in this approximation is not a superluminal signal. The capillary model treats the gas index as constant when differentiating beta. Real dispersion and scattering, confinement, bend, absorption, splices and transitions require calibration. The example's 1.25 dB includes a supplied propagation coefficient and separate fixed losses. The wall reflectance is a diagnostic at one wavelength and polarization, not the measured path transmission.

The 1D Yee solver uses a periodic homogeneous grid and impedance-normalized H; its unitless Courant number is c_medium*dt/dx. It is an instructional Maxwell solver, not a full 3D antiresonant fiber model. The planar wall model sums coherent reflection from two interfaces; it is distinct from total internal reflection in a conventional high-index core. Gaussian overlap for a wire bond assumes matched Gaussian modes and lateral misalignment only. The MicroLED receiver example deliberately uses only a few photons per one-bit: raw payload availability does not imply application goodput when the toy detector's frame survival is poor. FEC overhead is modeled as a rate factor, not a simulated decoder.

The effective relativistic form is H(q)=hbar*v*q*sigma_y+m*sigma_z, giving E^2=(hbar*v*q)^2+m^2. Here q is wave number and m is a signed gap in joules, not a rest mass in kilograms; v is the BdG velocity, not c. The continuum model applies near a gap closing, retaining only the local linear and mass terms. A sign-changing m gives an exponentially localized idealized domain-wall envelope. In this example the terminal superconducting length scale is independent of the optical fiber length.

The braid test starts in encoded |00>, applies a word and an inverse reference word, and measures the two occupation bits. The matching word always returns `00`; changing the order gives a mixture of `00` and `11` while keeping even parity. It is a witness of order dependence of the chosen gate representation, not a claim that a physical exchange occurred. `DualRailShot` returns signal rail 0, signal rail 1, environment rail 0, environment rail 1 in that order. `DarkPassageShot` returns microwave, mechanical, optical occupations in that order. Success rates and fidelity are distinct; the dark-state, pure-loss, and dephasing models are not silently combined into a single channel estimate.

## Azure integration

- **Azure Quantum:** `run.py qir` compiles `Photonic.Topology.BraidAzureKernel()` to the Base profile. Use a configured target compatible with Base QIR; supported gates, quotas, and costs are provider-dependent. See Microsoft Learn for submission using `workspace.get_targets(...)` and `target.submit(program, ...)`. The optical models remain local classical Q# functions. This project did not authenticate or submit a job and does not require a hardware device to reproduce local simulation.
- **Azure Data Explorer:** `run.py demo` writes one JSON object per line with explicit SI units in field names, plus a run ID and evidence type. `AzureDataExplorer.kql` contains optional table setup and an example query. Create the table/mapping only in an authorized workspace; ingest the NDJSON as `multijson` with the provided mapping using your normal ingestion workflow. No uploads, cloud schema changes, or workspace operations are done by the launcher.

## References and provenance

- Architecture scope: Pedrosa Guimarães, A. (2026), *MSFT-Toward a Photonic and Topological Infrastructure for AI and Quantum Networks*, Zenodo, DOI: https://doi.org/10.5281/zenodo.25640377 (user-supplied citation and equation summary; neither article text nor original repository code is reproduced).
- MOSAIC prototype: https://doi.org/10.1145/3718958.3750510
- Anti-resonant grazing guiding and effective-index discussion: https://www.leibniz-ipht.de/en/departments/fiber-photonics/research/guiding-light-in-anti-resonant-hollow-core-fibers/
- Hollow-core measurements and finite attenuation: https://doi.org/10.1038/s41467-020-19910-7
- Kitaev boundary modes: https://arxiv.org/abs/cond-mat/0010440
- Digital braiding comparison: https://arxiv.org/abs/2503.15405
- QDK simulation and submission: https://learn.microsoft.com/en-us/azure/quantum/install-qdk-quantum-simulators and https://learn.microsoft.com/en-us/azure/quantum/how-to-submit-jobs-python
