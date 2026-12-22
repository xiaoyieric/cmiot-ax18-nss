#!/bin/bash
set -euo pipefail
GNUTLS_FILE="./feeds/packages/libs/gnutls/Makefile"
if [ -f "$GNUTLS_FILE" ] && ! grep -q -- "--without-tpm2" "$GNUTLS_FILE"; then
	sed -i '/package.mk/a CONFIGURE_ARGS += --without-tpm2' "$GNUTLS_FILE"
	echo "gnutls TPM2 auto-detect disabled."
fi
IMAGE_MK="./include/image.mk"
if [ "${WRT_UPX:-false}" = "true" ] && [ -f "$IMAGE_MK" ] && ! grep -q "PackRootfs.sh" "$IMAGE_MK"; then
	sed -i '/\$(STAGING_DIR_HOST)\/bin\/mksquashfs4/i \	$(if $(wildcard $(GITHUB_WORKSPACE)/Scripts/PackRootfs.sh),$(GITHUB_WORKSPACE)/Scripts/PackRootfs.sh $(call mkfs_target_dir,$(1)))' "$IMAGE_MK"
	echo "Hooked PackRootfs.sh into include/image.mk for UPX rootfs packing."
fi

# ===== 纯有线：从设备定义的 DEVICE_PACKAGES 负向剥离无线栈 =====
# 说明：.config 里 not-set 无法移除设备强制 DEVICE_PACKAGES，必须用 -包名 负向列表移除。
MK="./target/linux/qualcommax/image/ipq60xx.mk"
WIFI_KMOD="-ath11k-firmware-ipq6018 -kmod-ath11k -kmod-ath11k-ahb -kmod-ath11k-pci -hostapd-common -wpad-openssl"
if [ -f "$MK" ]; then
	# cmiot_ax18 块
	sed -i "/define Device\/cmiot_ax18/,/endef/ s|DEVICE_PACKAGES := ipq-wifi-cmiot_ax18|DEVICE_PACKAGES := -ipq-wifi-cmiot_ax18 $WIFI_KMOD|" "$MK"
	# zn_m2 块（通用机型，一并兜底）
	sed -i "/define Device\/zn_m2/,/endef/ s|DEVICE_PACKAGES := ipq-wifi-zn_m2|DEVICE_PACKAGES := -ipq-wifi-zn_m2 $WIFI_KMOD|" "$MK"
	echo "WiFi stack stripped from cmiot_ax18 / zn_m2 DEVICE_PACKAGES."
else
	echo "WARN: $MK not found, WiFi DEVICE_PACKAGES not patched."
fi
