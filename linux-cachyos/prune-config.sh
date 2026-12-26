#!/usr/bin/env bash
# Prune unused kernel subsystems and drivers for a desktop Ryzen AM5 system
# while preserving boot, storage, filesystem, networking, audio, USB, input,
# virtualization, and hardware-replacement fallbacks.
#
# Run from the root of the unpacked kernel source tree:
#   bash ../prune-config.sh [path/to/.config]
set -euo pipefail

cfg_file="${1:-.config}"

if [[ ! -x scripts/config ]]; then
    echo "ERROR: scripts/config not found or not executable (run from kernel source root)" >&2
    exit 1
fi

if [[ ! -f "$cfg_file" ]]; then
    echo "ERROR: config file not found: $cfg_file" >&2
    exit 1
fi

disable_opts=(
    # 1. Non-AMD & legacy/server GPUs
    #    Keep: DRM_AMDGPU, DRM_SIMPLEDRM, FB_EFI, FB_VESA,
    #          DRM_VIRTIO_GPU, DRM_QXL, DRM_BOCHS, DRM_VKMS
    DRM_NOUVEAU
    DRM_I915
    DRM_XE
    DRM_RADEON
    DRM_VMWGFX
    DRM_AST
    DRM_MGAG200
    DRM_GMA500
    DRM_UDL
    DRM_CIRRUS_QEMU

    # 2. Unused Media subsystems
    #    Keep: MEDIA_SUPPORT, MEDIA_CAMERA_SUPPORT, MEDIA_USB_SUPPORT, USB_VIDEO_CLASS (UVC webcams)
    MEDIA_ANALOG_TV_SUPPORT
    MEDIA_DIGITAL_TV_SUPPORT
    MEDIA_RADIO_SUPPORT
    MEDIA_PCI_SUPPORT
    MEDIA_PLATFORM_DRIVERS
    V4L_PLATFORM_DRIVERS
    USB_GSPCA
    DVB_CORE
    MEDIA_TUNER

    # 3. Unused Audio subsystems
    #    Keep: SND_HDA_INTEL (+ HDA codecs), SND_USB_AUDIO, SND_SEQ, SND_HRTIMER
    SND_SOC
    SND_FIREWIRE
    SND_PCMCIA
    SND_SPI
    SOUNDWIRE
    SLIMBUS

    # 4. Unused Hardware / Bus / Embedded Subsystems
    IIO
    INFINIBAND
    NET_DSA
    CAN
    NFC
    PCCARD
    PCMCIA
    FIREWIRE
    PARPORT
    FPGA
    W1
    STAGING
    ACCESSIBILITY
    SPEAKUP
    MOST
    WWAN
    IEEE802154
    6LOWPAN
    USB_GADGET

    # 5. Unused Network Protocols
    BATMAN_ADV
    OPENVSWITCH
    PHONET
    HSR
    MPLS
    CEPH_LIB
    IP_VS
    BRIDGE_NF_EBTABLES

    # 6. Unused Ethernet Vendors
    #    Keep: INTEL, REALTEK, AQUANTIA, BROADCOM, MARVELL, ATHEROS, QUALCOMM, AMD, ASIX
    NET_VENDOR_3COM
    NET_VENDOR_8390
    NET_VENDOR_ADAPTEC
    NET_VENDOR_ADI
    NET_VENDOR_AGERE
    NET_VENDOR_ALACRITECH
    NET_VENDOR_ALIBABA
    NET_VENDOR_AMAZON
    NET_VENDOR_ARC
    NET_VENDOR_BROCADE
    NET_VENDOR_CADENCE
    NET_VENDOR_CAVIUM
    NET_VENDOR_CHELSIO
    NET_VENDOR_CISCO
    NET_VENDOR_CORTINA
    NET_VENDOR_DAVICOM
    NET_VENDOR_DEC
    NET_VENDOR_DLINK
    NET_VENDOR_EMULEX
    NET_VENDOR_ENGLEDER
    NET_VENDOR_EZCHIP
    NET_VENDOR_FUNGIBLE
    NET_VENDOR_GOOGLE
    NET_VENDOR_HISILICON
    NET_VENDOR_HUAWEI
    NET_VENDOR_I825XX
    NET_VENDOR_LITEX
    NET_VENDOR_MELLANOX
    NET_VENDOR_META
    NET_VENDOR_MICREL
    NET_VENDOR_MICROCHIP
    NET_VENDOR_MICROSEMI
    NET_VENDOR_MICROSOFT
    NET_VENDOR_MUCSE
    NET_VENDOR_MYRI
    NET_VENDOR_NATSEMI
    NET_VENDOR_NETRONOME
    NET_VENDOR_NI
    NET_VENDOR_NVIDIA
    NET_VENDOR_OKI
    NET_VENDOR_PENSANDO
    NET_VENDOR_QLOGIC
    NET_VENDOR_RDC
    NET_VENDOR_RENESAS
    NET_VENDOR_ROCKER
    NET_VENDOR_SAMSUNG
    NET_VENDOR_SEEQ
    NET_VENDOR_SILAN
    NET_VENDOR_SIS
    NET_VENDOR_SMSC
    NET_VENDOR_SOCIONEXT
    NET_VENDOR_SOLARFLARE
    NET_VENDOR_STMICRO
    NET_VENDOR_SUN
    NET_VENDOR_SYNOPSYS
    NET_VENDOR_TEHUTI
    NET_VENDOR_TI
    NET_VENDOR_VERTEXCOM
    NET_VENDOR_VIA
    NET_VENDOR_WANGXUN
    NET_VENDOR_WIZNET
    NET_VENDOR_XILINX
    NET_VENDOR_XIRCOM
    NET_VENDOR_ZTE

    # 7. Unused WLAN Vendors
    #    Keep: ATH (with QRTR/QRTR_MHI/MHI_BUS), INTEL, MEDIATEK, REALTEK, BROADCOM
    WLAN_VENDOR_ADMTEK
    WLAN_VENDOR_ATMEL
    WLAN_VENDOR_INTERSIL
    WLAN_VENDOR_MARVELL
    WLAN_VENDOR_MICROCHIP
    WLAN_VENDOR_MORSEMICRO
    WLAN_VENDOR_NXP
    WLAN_VENDOR_PURELIFI
    WLAN_VENDOR_QUANTENNA
    WLAN_VENDOR_RALINK
    WLAN_VENDOR_RSI
    WLAN_VENDOR_SILABS
    WLAN_VENDOR_ST
    WLAN_VENDOR_TI
    WLAN_VENDOR_ZYDAS

    # 8. Non-desktop / Laptop / Vendor Platforms
    #    Keep: ASUS_WMI, ASUS_ARMOURY, SENSORS_ASUS_EC, SENSORS_K10TEMP, SENSORS_SPD5118
    CHROME_PLATFORMS
    SURFACE_PLATFORMS
    MELLANOX_PLATFORM
    MACINTOSH_DRIVERS
    X86_PLATFORM_DRIVERS_DELL
    X86_PLATFORM_DRIVERS_HP
    THINKPAD_ACPI
    IDEAPAD_LAPTOP

    # 9. Enterprise SCSI/RAID HBAs & Legacy Parallel PATA
    SCSI_FC_ATTRS
    SCSI_ISCSI_ATTRS
    SCSI_SAS_ATTRS
    SCSI_MPT3SAS
    MEGARAID_NEWGEN
    MEGARAID_SAS
    FUSION
    PATA_PARPORT

    # 10. Exotic / Obsolete Filesystems
    OCFS2_FS
    GFS2_FS
    CEPH_FS
    AFS_FS
    CODA_FS
    ORANGEFS_FS
    JFS_FS
    NILFS2_FS
    MINIX_FS
    HFS_FS
    HFSPLUS_FS
    BEFS_FS
    OMFS_FS
    ROMFS_FS
    UFS_FS

    # 11. Touchscreen & legacy IDE/PATA
    INPUT_TOUCHSCREEN
    ATA_SFF

    # 12. Embedded I2C/SPI buses, PMIC regulators, & non-CMOS RTCs
    #     Keep: RTC_DRV_CMOS
    RTC_I2C_AND_SPI
    SPI
    REGULATOR

    # 13. Embedded camera sensors & MIPI LCD panels
    #     Keep: USB_VIDEO_CLASS (UVC webcams), DP/HDMI/EDID desktop outputs
    VIDEO_CAMERA_SENSOR
    DRM_PANEL

    # 14. Intel chipset-only platform/telemetry/pinctrl drivers
    #     Keep: IGC, IWLWIFI, BT_INTEL, PINCTRL_AMD
    INTEL_MEI
    INTEL_TH
    INTEL_ISH_HID
    PINCTRL_INTEL
    MFD_INTEL_LPSS

    # 15. Unused network teaming
    NET_TEAM
)

enable_opts=(
    # Filter media drivers so standalone embedded I2C decoders/tuners are not built,
    # while preserving MEDIA_CAMERA_SUPPORT + MEDIA_USB_SUPPORT + USB_VIDEO_CLASS.
    MEDIA_SUPPORT_FILTER
    MEDIA_SUBDRV_AUTOSELECT
)

args=(--file "$cfg_file")
for opt in "${disable_opts[@]}"; do
    args+=(-d "$opt")
done
for opt in "${enable_opts[@]}"; do
    args+=(-e "$opt")
done

scripts/config "${args[@]}"
