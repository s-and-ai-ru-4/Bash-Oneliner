# R01-T023 - Rebuild lspci -n from sysfs

## Objective
Investigate the source of PCI device information and reproduce
the numeric device listing using Bash.

## Environment
GitHub Codespaces running Linux with five virtual PCI devices.

## Hardware investigation

The lspci and lspci -n commands detected five PCI devices.

The kernel exposes PCI information through:
/sys/bus/pci/devices/

For device 0000:00:00.0 the observed attributes were:
- Vendor: 0x8086
- Device: 0x7192
- Class: 0x060000
- Revision: 0x03

## Implementation

The pci_from_sys.sh script reads vendor and device files
directly from sysfs without calling lspci.

It removes the hexadecimal prefix and formats each record
as slot vendor:device.

## PCI database

The strace experiment identified:
/usr/share/misc/pci.ids

The database translates numerical IDs into readable names.

## Automated validation

The checker compares sorted PCI listings from the custom
script and lspci -n.

All five devices matched.
Exit code: 0.
ShellCheck: PASS.

## README changes

Added lspci -nn to display device names and numeric IDs.
Documented sysfs and pci.ids as the data sources.

## Conclusion

PCI device information can be obtained directly from
the Linux kernel through sysfs without using lspci.

## Sysfs trace evidence

openat(AT_FDCWD, "/sys/bus/pci/devices/0000:00:07.1/config", O_RDONLY) = 3
openat(AT_FDCWD, "/sys/bus/pci/devices/0000:00:07.1/vendor", O_RDONLY) = 4
openat(AT_FDCWD, "/sys/bus/pci/devices/0000:00:07.1/device", O_RDONLY) = 4
openat(AT_FDCWD, "/sys/bus/pci/devices/0000:00:07.1/class", O_RDONLY) = 4
openat(AT_FDCWD, "/sys/bus/pci/devices/0000:00:07.1/revision", O_RDONLY) = 4
openat(AT_FDCWD, "/sys/bus/pci/devices/0000:00:07.1/subsystem_vendor", O_RDONLY) = 4
openat(AT_FDCWD, "/sys/bus/pci/devices/0000:00:07.1/subsystem_device", O_RDONLY) = 4
openat(AT_FDCWD, "/sys/bus/pci/devices/0000:00:07.3/config", O_RDONLY) = 3
openat(AT_FDCWD, "/sys/bus/pci/devices/0000:00:07.3/vendor", O_RDONLY) = 4
openat(AT_FDCWD, "/sys/bus/pci/devices/0000:00:07.3/device", O_RDONLY) = 4

## PCI database trace evidence

openat(AT_FDCWD, "/usr/share/misc/pci.ids.gz", O_RDONLY) = -1 ENOENT (No such file or directory)
openat(AT_FDCWD, "/usr/share/misc/pci.ids", O_RDONLY) = 4

## Manual vendor lookup

8086  Intel Corporation

Vendor ID 8086 maps to Intel Corporation.

## Automated results

PASS: PCI listings match
Devices verified: 5

## System details

Linux 6.8.0-1070-azure x86_64
GNU bash, version 5.2.21(1)-release (x86_64-pc-linux-gnu)
