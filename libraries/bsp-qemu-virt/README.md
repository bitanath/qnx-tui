# qemu-virt BSP (vendored)

Source for the QNX aarch64 board used by the dev-loop guest: a **startup** for QEMU's
`virt` machine plus the tiny `Q-Boot` IPL that loads the IFS.

Upstream: <https://github.com/joexue/qemu-virt> (MIT, Copyright (c) 2024 Joe Xue).
Vendored because the QNX 8.0 SDP ships **no** aarch64 QEMU startup — `mkqnximage
--arch=aarch64le` asks for `startup-qemu-virt`, which exists in no repository, and the only
aarch64 startup in the SDP (`startup-armv8_fm`) targets the ARM Foundation Model, not `virt`.

Only the sources are kept (`install/`, object files and dependency files are excluded).

## Changes qnx-tui makes to the vendored tree

1. **`src/hardware/startup/boards/qemu-virt/smp.c` — SMP implemented.**
   Upstream's `board_smp_start()` returned success without starting anything, so any
   `-smp > 1` made QNX abort with `** CPU N PE is not awake` → `CPU N start failure`.
   It now uses QNX's own PSCI support (`fdt_psci_configure`, `psci_cpu_id`,
   `psci_cpu_on`), which QEMU `virt` advertises in the device tree. The guest boots with N
   processors under `-accel tcg,thread=multi`.

2. **`src/hardware/startup/lib/aarch64/gic_v3.c` — callout promotion guarded.**
   `gic_v3_initialize()` promotes itself to the memory-mapped GICC callouts whenever
   `ID_AA64PFR0_EL1.GIC == 0`. It now only does so when a GICC base address is actually
   known, since the assert that follows requires one. (On QEMU `virt` + GICv3 there is no
   memory-mapped GICC at all, so the previous behaviour asserted.)

## Building

```
source <sdp>/qnxsdp-env.sh
make                      # -> install/aarch64le/boot/sys/startup-qemu-virt
```

The resulting startup is installed into the SDP's `aarch64le/boot/sys/`, and the IFS is then
built with `mkifs` (see the repository `README.rst`, "Guest image", for the full recipe).

## HVF works — but only with a QEMU patch

`-accel hvf -cpu host -smp 8` runs this guest at near-native speed, but only with the local
QEMU patch `qemu-hvf-isv0.patch` at the repository root (applied by
`scripts/build-qemu-hvf.sh`). Without it, QEMU aborts during GICv3 bring-up:

```
Assertion failed: (isv), function hvf_vcpu_exec, file hvf.c, line 1915
```

Cause: Apple's Hypervisor.framework reports data aborts on MMIO with **no instruction
syndrome** (`ESR_EL2.ISV == 0`) when the access is made by a post/pre-indexed load or store,
a load/store pair, or a SIMD access. QNX's MMIO helpers (e.g. `out32s()`) compile to
post-indexed stores, so the first GIC distributor write trips it. The patch makes QEMU decode
the faulting instruction and emulate the access itself. See `qemu-hvf-isv0.patch` and the
repository `README.rst` ("Distribute") for the build and distribution flow.
