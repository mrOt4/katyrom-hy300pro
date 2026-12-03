# KatyROM-HY300PRO (2026-12-03)

Estado general anterior: [[Estado y pendientes - 2026-11-27]]. Base: Android 12 TV (`aosp_tv_arm`).

## Hecho en esta ronda
- **Vídeo** (clips de 1 min, decodificador hardware): H.264 1080p ~69 °C, HEVC 1080p ~70 °C, HEVC 4K ~73 °C, HEVC HDR10 ~75 °C, VP9 ~73 °C. Sin probar: colores HDR en la pared y reproducción larga.
- **Pendrives:** FAT32, NTFS y exFAT reconocidos.
- **Google Play:** funciona tras registrar el número en google.com/android/uncertified. El launcher tiene una pantalla de registro con el número, un QR y el enlace.
- **SmartTube** preinstalado y **limpiador** en el launcher (Jellyfin reproduce bien).
- **Enfoque:** es manual (rueda). No hay cámara ni sensor de distancia; mover el motor no cambió la imagen.
- **Trapecio automático:** mismas cuentas que fábrica (semiángulos 29,1971 / 17,3443, focal 1500), sensor `/sys/devices/platform/prj343x/sensor_angle`. Servicio en primer plano del launcher, activado por defecto; se apaga al mover una esquina a mano. Repintado con SurfaceFlinger 1004. Probado inclinando: la imagen queda rectangular. No actúa con |ángulo| >= 45. Sin modos en espejo.
- **Logo y animación:** «Katy» en Allura, resto en Poppins, logo de Allwinner (marca registrada) abajo a la derecha. Quitados los pelos sueltos de los fotogramas.
- **Nombre** «KatyROM-HY300PRO» en Número de compilación.
- **Claves de firma propias** en `<claves>` (sin contraseña; el usuario hizo copia). Apps HDMI de fábrica refirmadas con `tools/aosp12_build/firmar_fabrica.sh`.

## Imagen del paso 1
`firmware/a12_test/system_a12tv_claves.img`, sha256 `ce3be295807c347c5059395b3ea1c2febd06c397c7d8bb33ced1dcae50588c41`. Conserva el diagnóstico.

- Verificación en PC: 0 fallos, `e2fsck` OK, simulación OK. Con claves de prueba solo quedan los `CtsShim` presigned.
- **Flasheada el 2026-12-03** por FEL con `a12_prueba.py reintentar` (borra datos): `RESULTADO: OK`, 299 s. Registro en `logs/claves_20261203/flash/`.
- Primer arranque comprobado: ver abajo.
- Vuelta atrás: `system_a12tv_gplay.img` (también borra datos).
- Nota: si FEL no enumera (`usb1-port1: unable to enumerate`), reiniciar el PC lo arregló.

## Compilar (ahora necesita las claves)
```fish
podman run --rm --name hy300-aosp12-tv --network=none -v $PWD/aosp12:/src -v <claves>:/src/device/hy300/claves:ro -v $PWD/tools/aosp12_build:/scripts:ro hy300-aosp12 bash /scripts/build_tv.sh > logs/aosp12_build_tv.log 2>&1
```
El launcher instalado por ADB se firma con `<claves>/platform`.

## Pendiente
- [x] Primer arranque: animación, asistente, WiFi, Bluetooth, HDMI, audio y trapecio OK.
- [ ] Opciones de desarrollador y tecla Home: causa = el sistema no se marcaba como configurado. Corregido en launcher 3.4-hy300.15 (sin instalar).
- [ ] Teclas source (133) y ratón (232): source abre HDMI; servicio propio `hy300_irmouse` para el ratón. Imagen `system_a12tv_botones.img` (sha256 `efe32baac2710e44b99f7426939350fc4e45e8008b5a5302fa5cf18a44980ea6`), verificada en PC, sin flashear.
- [x] Número de Google: ya aparece (tardó en asignarlo).
- [ ] Asistente con el estilo del inicio (hecho en .15, falta verlo).
- [x] Con la .15 por ADB: Home y opciones de desarrollador funcionan. Play (cuenta y app) y SmartTube (imagen y sonido) OK.
- [x] Tecla de trapecio (código 134 → BUTTON_16) abre el ajuste. Launcher 3.4-hy300.17.
- [ ] Imagen actual `system_a12tv_botones2.img` (sha256 `16adc263a3dcdd21ac67c701cf64835759c14cef4c7e0d2242347fa9bd49789e`), verificada y **flasheada el 2026-12-03** junto con el logo fijo (resultado OK; falta comprobar en el equipo). Sustituye a `..._botones.img`. Log: `logs/botones_20261203/flash/actualizar.log`.
- [ ] Trapecio automático dentro de una app y con imagen reducida.
- [x] Salida de auriculares (3,5 mm): funciona (confirmado por el usuario).
- [ ] Colores HDR en la pared, después del próximo flasheo.
- [ ] Paso 2: quitar diagnóstico y clave ADB (conservar la lógica USB de `hy300_diag.rc`).
- [x] Logo fijo nuevo grabado en bootloader_a/b.
- [ ] SELinux sigue permisivo: tratar aparte.
- [ ] Restauración completa sin probar; U-Boot propio.

## Comprobado tras flashear botones2 (2026-12-03)
- Logo, trapecio, modo ratón y el resto: OK (usuario).
- Source fallaba («no disponible»): usaba ACTION_VIEW; ahora abre el reproductor de fábrica (`input_direct`). Launcher 3.4-hy300.18 instalado por ADB: Source OK en inicio y apps.
- La .18 ya está en `tools/aosp12_build/hy300/launcher/`; la imagen flasheada aún lleva la .17: entra en el paso 2.
- Pendiente: colores HDR en la pared; paso 2.
- HDR10 (clip 720p en VLC, 2026-12-03): en la pared se ve normal, colores algo claros (usuario). Copia del clip borrada del proyector.

## Optimizacion: primera medicion (2026-12-03)
Arranque en frio (am start -W, mediana de 5, ms), antes -> despues de `cmd package compile -m speed`: launcher 690->675, Ajustes 672->622, VLC 1054->1089, SmartTube 1093->1021, Play 2190->2228, HDMI 559->551. Mejora minima. Datos usados: +200 MB. awtvinputservice no se puede compilar. Animaciones puestas a 0,5 en el equipo. Logs: logs/opt_20261203/. Launcher .19 instalado (titulo Bienvenido, falta verlo).

## Imagen final (2026-12-03)
`firmware/a12_test/system_a12tv_final.img`, sha256 `bf9b4e638a4a2e73fc25d5002a676a1f917d753c84dc7f65837356896ce49702`. Sin diagnóstico ni clave ADB, `ro.adb.secure=1` (antes 0), sin MultiDisplayProvider, launcher .20 (animaciones 0,5 al primer arranque). Verificación: 2 «fallos» esperados (archivos de diagnóstico ausentes), e2fsck y simulación OK. Se flasheará borrando datos. Vuelta atrás: `system_a12tv_botones2.img`. Logs: `logs/final_20261203/`.
- FLASHEADA 2026-12-03 con `a12_prueba.py reintentar` (datos borrados): RESULTADO OK. Pendiente comprobar primer arranque.
- Registro Google tras la imagen final: sin numero. Primer check-in rechazado (21:58, reloj sin ajustar, causa no confirmada). Forzado con broadcast (tambien con root, luego unroot): RESCHEDULED (espera de reintento, backoff_stage 1). Pendiente: dejar encendido con WiFi y revisar.
- RESUELTO: tras `pm clear` de com.google.android.gsf y gms y reinicio, el numero aparece. Era la espera de reintento tras un primer check-in fallido (causa del fallo no confirmada). Si le pasa a un usuario: borrar datos de Servicios de Google Play y Framework, o esperar.

## Siguiente ronda (2026-12-03 noche)
- Launcher 3.4-hy300.21: boton «Restablecer servicios de Google» en el asistente (borra GSF y GMS y reinicia). Compilado, sin instalar.
- SELinux: permisivo por `androidboot.selinux=permissive` (vendor_boot). 334 `avc denied` en este arranque (platform_app/system_server->sysfs, surfaceflinger, multi_ir_vendor, mediacodec, hal_audio...). Resumen en logs/selinux_20261203/avc.log (privado). No forzar sin probar antes con `setenforce 1`.
- SELinux: el usuario decide dejarlo permisivo. Cambios revertidos (reglas sin usar en tools/aosp12_build/hy300/sepolicy). Hallazgo: en estricto fallan trapecio (props), vigilancia del ventilador y modo PC.
- Launcher .22 (aviso bajo el numero de Google), en tools; sin instalar.

## Version 1.0 (2026-12-03)
`firmware/a12_test/system_a12tv_v1.0.img`, sha256 `8b4de8cc0ec182489745d06828025c802d286eefea75ab5b49a76a0f7ab95955`. Lleva launcher 3.4-hy300.22 (boton y aviso de Google), nombre «KatyROM-HY300PRO 1.0», `ro.adb.secure=1`, sin diagnostico; SELinux permisivo (decision del usuario). Verificacion PC: 2 «fallos» esperados (diagnostico ausente), e2fsck y simulacion OK.
- FLASHEADA 2026-12-03 de cero (`a12_prueba.py reintentar`, borra datos): RESULTADO OK, 300 s. Logs: `logs/v1.0_20261203/`. Vuelta atras: `system_a12tv_final.img` (tambien borra datos).
- [ ] Comprobar primer arranque de la 1.0.
- [ ] Antes de publicar en git: licencias (Google y blobs de Allwinner), no incluir claves, logs ni datos personales; ROM userdebug y SELinux permisivo; scripts de flasheo solo probados en esta unidad; restauracion completa sin probar.
