# Installing and upgrading

Check the files first: `sha256sum -c sha256sums --ignore-missing`.

## Upgrade from OpenWrt

1. Save a backup: LuCI, *System -> Backup / Flash Firmware*, or
   `sysupgrade -b /tmp/backup.tar.gz`, and copy it off the router.
2. Flash the `sysupgrade.bin` file in LuCI, or:

   ```sh
   scp -O *-squashfs-sysupgrade.bin root@192.168.1.1:/tmp/sysupgrade.bin
   ssh root@192.168.1.1 sysupgrade -v /tmp/sysupgrade.bin
   ```

Settings are kept. Packages you added yourself are not.

## First install from TP-Link firmware

Stock units only flash TP-Link's signed firmware, so the first install goes through
U-Boot and TFTP. It needs a serial (UART) connection to the board. The UART pinout
is not documented here.

1. Connect to the serial console at 115200 8N1. Set up a TFTP server at
   `192.168.1.10`, on a machine connected to **LAN1**, and put the
   `initramfs-uImage.itb` file in it.
2. Interrupt autoboot and load the initramfs image:

   ```
   setenv ipaddr 192.168.1.1
   setenv serverip 192.168.1.10
   tftpboot openwrt-qualcommax-ipq50xx-tplink_archer-ax53-v2-initramfs-uImage.itb
   bootm
   ```

   Do not run `saveenv`.
3. OpenWrt now runs from RAM. From the PC, copy the sysupgrade image over and flash it:

   ```sh
   scp -O openwrt-qualcommax-ipq50xx-tplink_archer-ax53-v2-squashfs-sysupgrade.bin root@192.168.1.1:/tmp/
   ssh root@192.168.1.1 sysupgrade -n /tmp/openwrt-qualcommax-ipq50xx-tplink_archer-ax53-v2-squashfs-sysupgrade.bin
   ```

## Going back

The router has two system slots. An upgrade writes the one that is not running
and leaves the other as it was.

- If the new image **fails to load**, the boot loader tries the other slot.
- If it loads and then **crashes or cannot be reached**, nothing switches back on
  its own. Use the serial console and the initramfs above.
- If it runs but you want the previous version, check which slot is active and
  select the other one:

  ```sh
  fw_printenv -n tp_boot_idx     # 0 = rootfs, 1 = rootfs_1
  fw_setenv tp_boot_idx 1        # the number that is not active now
  reboot
  ```

  This only works while the other slot still holds a working OpenWrt.

## Hardware notes

- The device tree is based on the Archer AX55 v1, without USB: the AX53 v2 has no
  USB port.
- Stock U-Boot only autoboots an image with the configuration `config@mp03.3`.
- An upgrade writes the slot that is not running, then updates `tp_boot_idx` in
  `0:APPSBLENV`.
- Radio calibration comes from `0:ART`, at `0x1000` for 2.4 GHz and `0x26800` for
  5 GHz. The MAC addresses are set from the label MAC, with offsets -2 and -1.
