# Tenkai OS: análisis del hilo de XDA

Fuente: las 2 páginas HTML guardadas por el usuario en `tenkaios/` (hilo "Tenkai OS v1.4 … Magcubic L018 (Allwinner H713)", autor FERNASS354). Leído el 2026-11-24. Todo es contenido de un foro: **dato no verificado**, no se ha descargado ni ejecutado nada de lo que enlaza. Relacionado: [[Paso 1 - Limitaciones por software (estatico)]], [[Referencias HY300]].

## Resumen
- Título del hilo: v1.4; el primer mensaje, editado el 2026-09-12, anuncia **v2.0** (Android 11, 505 MB en .7z, imagen de 1,74 GiB, 50 ficheros IMAGEWTY).
- **Objetivo declarado: Magcubic L018** (H713, `sun50iw12p1`). El HY300/HI-300 figura como "experimental/pruebas de la comunidad": arrancaría, pero las funciones específicas (cámara de visión, enfoque motorizado, 4 esquinas automático, evitación de obstáculos) dependen de sensores/motores que el HY300 puede no tener.
- Ya se vio un L018 con otro SoC (`sun50iw15p1`, "Unknown Allwinner") para el que la ROM no sirve; el autor lo desaconseja por riesgo de daño.
- Código **cerrado**: un usuario pidió que fuera open source y no hay respuesta en las páginas.

## Qué quitó (coincide con nuestro análisis)
LuminaOS (launcher), StoreOs_QZ, EventUploadService, UpdateService_L010, ScreenSaverQZ, HTC_Wizard_QZ, HiFileManager, Browser2, Gallery2. Eso respalda que **StoreOS, EventUploadService y UpdateService_L010 se pueden quitar** en esta familia de firmware (en el L018 al menos). OJO: el launcher del L018 es LuminaOS; el nuestro es `HTCLauncherEN_QZ`, que no es lo mismo.

## Qué añadió
Launcher propio "Tenkai Home Hub", teclado oscuro, SmartTube preinstalado, zram, "optimizador de RAM" (`System.gc()`), `persist.sys.bt_mode=source` (ya está en nuestro `prop.default`), opciones de desarrollador desbloqueadas, ADB por interruptor, y **parche de bytecode en `services.jar`** (`FloatingToast.showToast → return-void`) para silenciar los avisos de calibración. Dice haber firmado los componentes con su propio certificado.
- Implicación: `services.jar` es parcheable y los avisos de keystone/foco pasan por `FloatingToast`. Útil para nuestra ROM.
- Las funciones de proyector que cita (keystone por SurfaceFlinger `ISurfaceComposer 1050`, foco con KeyCodes 288/289/290, instalación frontal/trasera/techo) son relevantes: son lo que debemos conservar.

## Método de instalación (lo más importante para nosotros)
- Se instala por **FEL con su herramienta de Windows "Tenkai ROM Studio"** (motor `OpenixCLI` v0.2.4, modo `full_erase`, verify, backend winusb). No usa recovery ni desbloqueo de bootloader: FEL carga FES/U-Boot desde USB y escribe la imagen completa. Esto sugiere que **el bootloader bloqueado y AVB no impiden flashear por FEL**; no está probado en nuestra unidad.
- Un fallo ("Waiting for SRV mode", timeout de U-Boot a los 45 s) se debe a que la imagen genérica trae un `fes1.fex` con parámetros de DRAM de otra placa. La solución del autor es **trasplantar `fes1.fex`, `u-boot.fex`, `sys_config.fex`, `sunxi.dtb` (11 ficheros) del firmware de fábrica de la placa propia** a la imagen de la ROM. Conclusión: **la ROM debe construirse a partir del firmware de nuestra placa, no reutilizar la de otro**.
- Entrada a FEL: pinhole (L018) o **pulsar VOL+ varias veces y luego encender** (un usuario lo confirma; es el método de nuestro CLAUDE.md).
- Otro usuario dice que con firmware original `h713_tuna_p3` es seguro rootear con Tenkai 1.4. Nuestro dispositivo es `adt3`, otra placa.
- "¿Por qué no actualizar por USB?" → respuesta del foro: porque se cambia la imagen de boot y hace falta recovery. (No verificado.)

## Qué podemos reutilizar / qué no
- Sí (ideas): lista de debloat, parche `FloatingToast`, props de BT, ajuste de zram, FEL con `full_erase` y bootloader propio.
- No: los binarios de Tenkai (cerrados, de un tercero, firmados con su clave, para otra placa) ni su flasher de Windows. No los vamos a flashear en el HY300 Pro.
- Para flashear desde Linux hay que ver si `sunxi-fel` basta o si hace falta un cargador FES/IMAGEWTY (por ejemplo una herramienta tipo OpenixCLI de código abierto: **no verificado que lo sea**).

## Riesgos que deja claros
- `full_erase` borra todo el eMMC. Hay que preservar calibraciones/serie/MAC (partición `private`, `Reserve0`, `frp`, `media_data`/oem): ver el backup completo.
- Distintas placas ⇒ distinta DRAM ⇒ un `fes1` equivocado deja el equipo en FEL (recuperable, pero hay que tener a mano el `fes1` de fábrica de nuestra placa: está en `firmware/extraido/` del T08, **pendiente de confirmar que coincide con nuestra placa**).
