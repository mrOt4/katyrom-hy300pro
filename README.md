<p align="center">
  <a href="https://ko-fi.com/mr0ta"><img src="https://storage.ko-fi.com/cdn/kofi3.png?v=3" height="42" alt="Invítame a un café en Ko-fi"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/cabecera-oscuro.png">
    <img src="assets/cabecera-claro.png" width="520" alt="KatyROM-HY300PRO">
  </picture>
</p>

# katyrom-hy300pro

ROM **Android TV 12** para el proyector **Magcubic HY300 Pro** (Allwinner H713, `sun50iw12p1`, 1 GB de RAM, 8 GB), sin el bloatware de fábrica y conservando las funciones del hardware.

> 🤖 **Proyecto asistido por Claude** (Claude Code, de Anthropic): el análisis, los parches, los scripts y la documentación se han hecho con su ayuda, y cada cambio se ha probado a mano en un proyector real.

> [!CAUTION]
> **Instálala solo si sabes recuperar el equipo por FEL, y bajo tu responsabilidad.**
> - Se ha probado en **una sola unidad**.
> - El instalador se ha ensayado sobre una copia del volcado de fábrica en el PC, pero **la instalación desde un proyector de fábrica no se ha probado en un equipo real**. La restauración, tampoco.
> - **Solo para HY300 Pro.** Hay muchos proyectos "HY300" con placas distintas. No la pongas en un HY300 normal, T08, L018, HY310 ni HY320: el instalador no puede distinguirlos todos.
> - Haz antes una **copia completa de la eMMC**.

## Qué trae

| | |
|---|---|
| Base | Android TV 12.1 (AOSP `aosp_tv_arm`, 32 bit), kernel y `vendor` de fábrica |
| Inicio | Launcher propio de estética *cyberpunk* minimalista, con asistente inicial |
| Proyector | Trapecio automático y manual, modo ratón con el mando, tecla *Source* |
| Entradas y salidas | HDMI con sonido, altavoz, salida de 3,5 mm, Bluetooth, WiFi, pendrives FAT32/NTFS/exFAT |
| Vídeo | Decodificación por hardware (H.264, HEVC, VP9, HDR10) |
| Apps | Google Play, SmartTube, VLC, CastBay (AirPlay/DLNA) |
| Depuración | ADB con autorización en pantalla |

## Herramientas necesarias

- Un PC con **Linux** y permisos de administrador.
- **Cable USB-A a USB-A**.
- Algo fino (un clip) para el agujero lateral.
- **Python 3.11 o superior**.
- **`sunxi-fel`** con soporte H713: [well0nez/sunxi-tools, rama `h713`](https://github.com/well0nez/sunxi-tools/tree/h713).
- `lsusb` (usbutils), `lsblk` (util-linux), `xz` y, para compilar `sunxi-fel`: `gcc`, `make`, `libusb`, `zlib` y `dtc`/`libfdt`.
- Unos **20 GB libres** (copia completa, respaldo e imagen).
- Los archivos de la [release](../../releases/latest): la imagen, el U-Boot instalador y `SHA256SUMS`.

```sh
git clone -b h713 https://github.com/well0nez/sunxi-tools.git
make -C sunxi-tools sunxi-fel
```

## Modo FEL

FEL es el modo de arranque de la propia CPU: permite cargar programas en memoria por USB y es también la vía de recuperación.

1. Apaga el proyector y déjalo conectado a la corriente.
2. Conecta el cable **USB-A a USB-A** entre el proyector y el PC.
3. Con un clip, **pulsa el botón que hay dentro del agujero pequeño del lado izquierdo** y, sin soltarlo, **pulsa el botón físico de encendido** del proyector. No uses el mando.
4. Comprueba en el PC:

```sh
lsusb | grep 1f3a:efe8
```

Si aparece, estás en FEL. La pantalla se queda apagada: es normal. Si el PC dice `unable to enumerate`, prueba otro puerto o reinicia el PC.

Para salir sin hacer nada, desenchufa el proyector.

## Instalación

> Lee antes todos los pasos. `instalar` **borra todos los datos** del proyector.

**1. Comprueba las descargas y descomprime la imagen**

```sh
sha256sum -c SHA256SUMS
xz -dk katyrom-hy300pro-1.0-system.img.xz
```

**2. Entra en FEL y convierte la eMMC en un disco USB**

```sh
sudo ./sunxi-tools/sunxi-fel ver          # debe decir soc=00001860(H713)
sudo ./sunxi-tools/sunxi-fel uboot u-boot-installer-h713.bin
```

El ventilador y la lámpara pueden encenderse. En unos segundos aparece un disco nuevo (`1f3a:1010`).

**3. Identifica el disco.** Debe medir exactamente **7818182656** bytes:

```sh
lsblk -bdno NAME,SIZE,TRAN
```

En los pasos siguientes cambia `/dev/sdX` por el tuyo. **Equivocarte de disco puede destruir datos de tu PC.** Si tu escritorio monta particiones del proyector, desmóntalas.

**4. Copia completa (no te la saltes)**

```sh
sudo dd if=/dev/sdX of=emmc-completa.img bs=4M status=progress conv=fsync
```

Guárdala en lugar seguro y **no la compartas**: lleva datos de tu equipo.

**5. Respaldo e instalación**

```sh
sudo python3 -I tools/instalar.py respaldo --disco /dev/sdX --carpeta respaldo
sudo python3 -I tools/instalar.py instalar --disco /dev/sdX --carpeta respaldo --imagen katyrom-hy300pro-1.0-system.img
```

Si el instalador dice `ABORTO`, **para**: tu equipo no es como el esperado. Sigue solo si termina con `RESULTADO: OK`.

**6. Arranca.** Desenchufa el proyector, quita el cable y enciéndelo. El primer arranque tarda más.

### Primer arranque

- Sigue el asistente y conecta el WiFi.
- **Google Play:** el equipo no está certificado. El asistente muestra un número que hay que registrar con tu cuenta en <https://www.google.com/android/uncertified>. Si no aparece, usa el botón **Restablecer servicios de Google** (reinicia y conserva el WiFi).
- **ADB:** activa el *modo PC* en el inicio, conecta el cable y acepta el aviso en pantalla. Tras reiniciar, el puerto vuelve a modo pendrive.

### Actualizar o volver atrás

Entra en FEL, repite los pasos 2 y 3 y usa la **misma carpeta de respaldo**:

```sh
# actualizar conservando datos (solo entre versiones compatibles de KatyROM)
sudo python3 -I tools/instalar.py actualizar --disco /dev/sdX --carpeta respaldo --imagen NUEVA.img
# volver a como estaba antes de instalar
sudo python3 -I tools/instalar.py restaurar --disco /dev/sdX --carpeta respaldo
```

Como último recurso, escribe la copia completa del paso 4: `sudo dd if=emmc-completa.img of=/dev/sdX bs=4M status=progress conv=fsync`.

La instalación no toca el U-Boot, `boot`, `vendor_boot`, `vbmeta`, `vendor` ni el logo de arranque de fábrica.

## Posibles fallos y limitaciones

| Qué | Detalle |
|---|---|
| Colores HDR | HDR10 se ve, pero con colores algo claros |
| Enfoque | Es manual (rueda). El equipo analizado no tiene cámara ni sensor de distancia |
| Trapecio automático | No actúa a partir de 45° de inclinación; sin modos en espejo; poco probado dentro de apps o con imagen reducida |
| Altavoz Bluetooth | Con la entrada HDMI se nota algo de retardo |
| Google | Hay que registrar el equipo como no certificado; el número puede tardar |
| Miracast | No incluido. Para enviar contenido, CastBay |
| Logo y animación | El logo de arranque sigue siendo el de fábrica. Según el equipo, puede verse la animación de fábrica guardada en `media_data` |
| Recovery | Se queda el de fábrica. El recovery propio del proyecto no se distribuye |
| Seguridad | **SELinux permisivo** (como de fábrica) y compilación `userdebug`. No la uses para datos sensibles |
| Calor | Unos 70-75 °C reproduciendo vídeo. Sin pruebas de reproducción muy larga |
| Mando | Probado solo con el mando de serie de una unidad |
| FEL | A veces el PC no lo detecta hasta reiniciarlo |

Si algo falla, abre una *issue* con el modelo, la versión de compilación original y lo que hacías. **No pegues logs sin revisarlos**: suelen llevar número de serie, direcciones MAC y nombres de redes.

La unidad probada traía Android 11 con la compilación `UI_Veng.projector.20250117.194417`.

## Compilar y documentación

- [Cómo compilar la ROM](docs/COMPILAR.md)
- [Análisis y notas del proyector](docs/analisis/README.md): particiones, firmware de fábrica, arranque, HDMI, trapecio, mando, comparativas
- [Créditos](docs/CREDITOS.md)

## Licencia y componentes de terceros

El código y la documentación propios están bajo [GPL-3.0](LICENSE). El launcher deriva de CleanYourTV (MIT, ver [su licencia](launcher/LICENSE-MIT-cleanyourtv.txt)).

**La imagen de la release no es toda de código abierto.** Incluye aplicaciones y servicios de **Google** y componentes de fábrica de **Allwinner** y del fabricante, que pertenecen a sus propietarios, no están cubiertos por la GPL y se retirarán si así lo piden. Android, Google Play y las demás marcas son de sus titulares. Proyecto personal, sin relación con Magcubic, Allwinner ni Google.

## Agradecimientos

Gracias a todos los proyectos que han hecho esto posible: ver [CREDITOS.md](docs/CREDITOS.md).

- [well0nez](https://github.com/well0nez): [sunxi-tools](https://github.com/well0nez/sunxi-tools), [allwinner-h713-linux](https://github.com/well0nez/allwinner-h713-linux) (U-Boot instalador) y [magcubic-root](https://github.com/well0nez/magcubic-root)
- [cstenger/allwinner-h713-mainline](https://github.com/cstenger/allwinner-h713-mainline)
- [shift/sun50iw12p1-research](https://github.com/shift/sun50iw12p1-research)
- [fuxdasec/imagewty-tool](https://github.com/fuxdasec/imagewty-tool)
- [lolmam/HY300-H713-Research](https://github.com/lolmam/HY300-H713-Research) (investigación de YuujiLab)
- [Gathin23/cleanyourtv](https://github.com/Gathin23/cleanyourtv), base del launcher
- [linux-sunxi](https://github.com/linux-sunxi/sunxi-tools) y [Android Open Source Project](https://source.android.com/)
- [SmartTube](https://github.com/yuliskov/SmartTube), [VLC](https://www.videolan.org/vlc/download-android.html), [CastBay en F-Droid](https://f-droid.org/packages/com.weenas.castbay/)
- Tenkai OS y la comunidad de [XDA](https://xdaforums.com/)
