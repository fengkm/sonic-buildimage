# UfiSpace Platform Patch and Build Guide for SONiC

This document outlines the file list, manual patching workflow, and build instructions for integrating UfiSpace platform-specific code onto a SONiC community branch.

---

## 1. File List

### UfiSpace Platform Codes

| Path | Description |
| :--- | :--- |
| `device/ufispace/` | UfiSpace device configuration files |
| `files/ufi/` | UfiSpace patch files for specific features |
| `platform/broadcom/platform-modules-ufispace.mk` | Broadcom platform module build configuration (`.mk`) |
| `platform/broadcom/platform-modules-ufispace.dep` | Broadcom platform module dependency configuration (`.dep`) |
| `platform/broadcom/sonic-platform-modules-ufispace/` | UfiSpace platform driver and module source code |

### Common Code Changes (Optional, if needed)

> **Note:** These files are not UfiSpace-specific and only need to be modified if required.

| Path | Description |
| :--- | :--- |
| `platform/broadcom/one-image.mk` | Required if the platform you need is not in `one-image.mk` |
| `build_debian.sh` | Code changes to support for VROC feature |
| `files/initramfs-tools/mount_efivarfs` | Code changes to support for VROC feature |
| `installer/default_platform.conf` | Code changes to support for VROC feature |

---

## 2. How to Manually Patch UfiSpace Platforms to a Community Specific Branch

### Proposed Workflow

Below is an example using target branch `202611`. The common naming rule for UfiSpace branches is `ufi-${COMMUNITY_BRANCH_NAME}-dev`:

```bash
# Target branch: 202611
COMMUNITY_BRANCH_NAME="202611"
UFISPACE_BRANCH_NAME="ufi-202611-dev"
```

### Step 0: Clone the repositories

Clone both the community and UfiSpace `sonic-buildimage` repositories to your local directory:

```bash
git clone https://github.com/sonic-net/sonic-buildimage.git -b ${COMMUNITY_BRANCH_NAME} community-sonic
git clone https://github.com/ufispace-dev/sonic-buildimage.git -b ${UFISPACE_BRANCH_NAME} ufispace-sonic
```

### Step 1: Update device configuration files (Mandatory)

Remove the existing `device/ufispace/` directory from the community branch and copy the device configuration files from the UfiSpace branch:

```bash
rm -rf community-sonic/device/ufispace/
cp -rf ufispace-sonic/device/ufispace community-sonic/device/
```

### Step 2: Update platform module files (Mandatory)

Remove the existing `sonic-platform-modules-ufispace/` directory from the community branch and copy the UfiSpace platform modules along with the `.mk` and `.dep` files:

```bash
rm -rf community-sonic/platform/broadcom/sonic-platform-modules-ufispace/
cp -rf ufispace-sonic/platform/broadcom/sonic-platform-modules-ufispace/ community-sonic/platform/broadcom/
cp -rf ufispace-sonic/platform/broadcom/platform-modules-ufispace.* community-sonic/platform/broadcom/
```

### Step 3: Add VROC support (Optional)

> **Note:** Required only if VROC is enabled.

```bash
cp -f ufispace-sonic/build_debian.sh community-sonic/
cp -f ufispace-sonic/files/initramfs-tools/mount_efivarfs community-sonic/files/initramfs-tools/
cp -f ufispace-sonic/installer/default_platform.conf community-sonic/installer/
```

### Step 4: Update `one_image.mk` (Optional)

> **Note:** Required if the platform is unsupported in the public community GitHub branch.

```bash
cp -rf ufispace-sonic/platform/broadcom/one_image.mk community-sonic/platform/broadcom/
```

### Step 5: Add UfiSpace patch files for specific features (Optional)

> **Note:** Required only if you need additional features.

```bash
cp -rf ufispace-sonic/files/ufi community-sonic/files/
```

---

## 3. How to Build `sonic-buildimage`

Run the following commands inside `community-sonic` to initialize, configure, and build the Broadcom target image:

```bash
cd community-sonic
make init
make PLATFORM=broadcom configure
make SONIC_BUILD_JOBS=4 BUILD_SKIP_TEST=y target/sonic-broadcom.bin
```

---

## 4. How to Build with UFI-SAI

> **Note:** Ensure Step 5 has been completed so that `files/ufi/` is present in `community-sonic/`.

Copy the UFI-SAI patch files into `platform/broadcom/`, then initialize, configure, and build the Broadcom target image:

```bash
cd community-sonic
cp -rf files/ufi/patch/platform/broadcom/* platform/broadcom/
make init
make PLATFORM=broadcom configure
make SONIC_BUILD_JOBS=4 BUILD_SKIP_TEST=y target/sonic-broadcom.bin
```

---

## 5. How to Build with Inband ZTP Feature

> **Note:** Ensure Step 5 has been completed so that `files/ufi/` is present in `community-sonic/`.

Initialize the repository, apply the Inband ZTP patch script, then configure and build the Broadcom target image:

```bash
cd community-sonic
make init
./files/ufi/patch/ztp/apply_ztp_patch.sh
make PLATFORM=broadcom configure
make SONIC_BUILD_JOBS=4 BUILD_SKIP_TEST=y target/sonic-broadcom.bin
```
