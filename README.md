# astiamod-e1000e

Intel e1000e Ethernet driver module for Astia. The module matches the Intel
82574L and I219 PCI functions, brings up the controller, and registers its
netdev with the Astia network stack.

## Building

Standalone against an Astia kernel checkout:

    ASTIA_KERNEL_SOURCE_DIR=../astiakrn ./build.sh

Host unit tests:

    ASTIA_KERNEL_SOURCE_DIR=../astiakrn tests/host.sh

The module depends on `eth`, `ip`, `udp`, and `tcp`.
