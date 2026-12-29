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

The TP-Link web page only accepts signed firmware, so this needs a serial (UART)
connection to the board, at 115200 8N1.

1. Set the PC to `192.168.1.10`, connect it to **LAN1**, and serve the
   `initramfs-uImage.itb` file over TFTP.
2. Interrupt the boot on the serial console, then:

   ```sh
   setenv ipaddr 192.168.1.1
   setenv serverip 192.168.1.10
   tftpboot openwrt-qualcommax-ipq50xx-tplink_archer-ax53-v2-initramfs-uImage.itb
   bootm
   ```

   Do not run `saveenv`.
3. OpenWrt now runs from RAM. Install it with the `sysupgrade.bin` file as above,
   adding `-n` so no settings are carried over.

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
