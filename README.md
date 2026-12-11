# arm64-mcs-sim

Mixed-Criticality Robot Simulation on ARM64 with Real-Time Control and Embedded Linux.

## Layout

- `linux/` — Yocto build for the `mcs-linux` distro / `mcs-image` (an initramfs
  image that includes the `bao-ipc` kernel module). The custom layer lives in
  `linux/layers/meta-mcs`.
- `rtos/` — FreeRTOS-over-Bao guest (`qemu-aarch64-virt`) and its cross toolchain.
- `hypervisor/` — Bao hypervisor, U-Boot and TF-A build, the guest configuration
  (`config/config.c`, `config/linux.dts`) and the QEMU launch script.
- `simulation/`, `application/`, `docs/`, `resources/`, `scripts/` — reserved.

## Usage

```sh
make setup        # clone and configure the Yocto layers
make build        # build Linux image, FreeRTOS guest and hypervisor images
make run          # build (if needed) and start QEMU: Bao + Linux + FreeRTOS
make lint         # shellcheck the scripts
make clean        # remove build outputs
make distclean    # also remove cloned dependencies and caches
```

In the QEMU run, the Linux guest is reachable via the forwarded port
`tcp:127.0.0.1:5555 -> guest:22` (see `hypervisor/run.sh`); the FreeRTOS
console is attached to a virtio-serial pty. Quit QEMU with `Ctrl-A x`.
