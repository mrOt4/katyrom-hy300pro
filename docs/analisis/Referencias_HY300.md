---
tags: [hy300, referencias]
---
# Referencias HY300 / H713

Relacionado: [[HY300Pro]], [[Backup eMMC 2026-11-24]].

## YuujiLab / HY300-H713-Research
https://github.com/lolmam/HY300-H713-Research (muestra el contenido de YuujiLab; confirmar cual es el original). Licencia CC BY-NC-SA 4.0.
- `Firmware/EMMC_DUMPING.md`: volcado sin root leyendo `/dev/block/mmcblk0`. **Funciona en nuestra unidad.**
- `Root/MAGISK_GUIDE.md`: Magisk sobre `boot_a`, flasheo por fastboot. Estado del bootloader bloqueado: no documentado.
- `Firmware/USB_BURN_GUIDE.md`: flasheo por USB (`sunxi_flash write update/update.img firmware`) y anti-rollback.
- `FEL/FEL_RESEARCH.md`: solo carga fes1/u-boot en RAM; **no hay volcado de eMMC por FEL documentado**.
- Sin leer: `Firmware/PARTITION_LAYOUT.md`, `Hardware/UART_FEL.md`, `Root/SYSU.md`, `Recovery/build_super.py`.

## well0nez / magcubic-root
https://github.com/well0nez/magcubic-root (MIT). Fuente de `awimg.py`.
- Root: parchear `boot.fex` con Magisk (armeabi-v7a, "Patch VBMeta Flag"), `awimg.py replace` y flashear por USB, "Local Update" o PhoenixUSBPro en FEL.
- Probado en HY310 (Projector.20250214) y L018 (Projector.20250514), no en HY300.
- Recuperacion por FEL: pinhole de reset + cable A-A, `1f3a:efe8`. PhoenixSuit 1.19 no funciona.

## Firmware con root (AndroidPCTV)
https://androidpctv.com/firmware-magcubic-hy300-allwinner-h713/

## Tenkai OS
Hilo de XDA, ROM debloated Android 11 para L018 (H713); HY300 "experimental". No se pudo leer (403). Pendiente: pegar el primer post a mano.

## Pendiente de verificar
- Restauracion probada desde imagen cruda.
- Root con bootloader `locked` + AVB 2.0.
- Compatibilidad de las ROMs con la build `UI_Veng.projector.20250117`.
