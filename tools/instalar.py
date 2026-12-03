#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Instalador de KatyROM-HY300PRO por FEL + U-Boot "ums" (la eMMC del proyector aparece como disco USB).

La system nueva se escribe en la zona libre de super (restos *-cow y hueco final) y solo cambian los
metadatos LP del slot 0. La system de fabrica no se sobrescribe.

  sudo python3 -I instalar.py respaldo   --disco /dev/sdX --carpeta DIR
  sudo python3 -I instalar.py instalar   --disco /dev/sdX --carpeta DIR --imagen system.img   (borra datos)
  sudo python3 -I instalar.py actualizar --disco /dev/sdX --carpeta DIR --imagen system.img   (conserva datos)
  sudo python3 -I instalar.py restaurar  --disco /dev/sdX --carpeta DIR

AVISO: probado en UNA sola unidad (HY300 Pro) y nunca de principio a fin desde el estado de fabrica
en un proyector real. 'restaurar' tampoco se ha probado en un equipo. Uso bajo tu responsabilidad."""
import argparse
import hashlib
import json
import mmap
import os
import struct
import sys

SIZE = 7818182656        # eMMC de 8 GB del HY300 Pro
SUPER0 = 599040          # sector de inicio de super
SUPER_N = 5242880        # sectores de super
NEW_START = 2708992      # sector (dentro de super) donde empieza la system nueva
LP_AREA = 1 << 20        # primer MiB de super: geometria y metadatos LP
CH = 4 << 20


def exigir(cond, msg):
    if not cond:
        sys.exit('ABORTO: ' + msg)


def sha(b):
    return hashlib.sha256(b).hexdigest()


def sha_fichero(p):
    with open(p, 'rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()


def nuevos_metadatos(area, img_sectors):
    """Devuelve el area LP nueva. Solo cambia el slot 0 (primario y copia)."""
    gm, _ = struct.unpack_from('<II', area, 4096)
    exigir(gm == 0x616c4467, 'geometria LP no encontrada')
    mmax, nslots, _ = struct.unpack_from('<III', area, 4096 + 40)
    p0 = 12288
    b0 = 12288 + mmax * nslots
    meta = area[p0:p0 + mmax]
    magic, _, _, hsz = struct.unpack_from('<IHHI', meta, 0)
    exigir(magic == 0x414c5030, 'cabecera LP no encontrada')
    tsz = struct.unpack_from('<I', meta, 44)[0]
    h = bytearray(meta[:hsz])
    tables = meta[hsz:hsz + tsz]
    h[12:44] = b'\0' * 32
    exigir(sha(bytes(h)) == meta[12:44].hex() and sha(tables) == meta[48:80].hex(), 'checksum LP incorrecto')
    desc = [struct.unpack_from('<III', meta, 80 + 12 * i) for i in range(4)]
    tab = [[tables[o + i * e:o + (i + 1) * e] for i in range(n)] for o, n, e in desc]
    parts, exts = tab[0], tab[1]
    new_p, new_e, nombres = [], [], []
    for p in parts:
        name = p[:36].rstrip(b'\0').decode()
        if name.endswith('-cow'):
            continue
        attr, first, num, group = struct.unpack_from('<IIII', p, 36)
        if name == 'system_a':
            mine = [struct.pack('<QIQI', img_sectors, 0, NEW_START, 0)]
        else:
            mine = exts[first:first + num]
        new_p.append(p[:36] + struct.pack('<IIII', attr, len(new_e), len(mine), group))
        new_e.extend(mine)
        nombres.append(name)
    exigir(nombres == ['system_a', 'vendor_a', 'product_a'],
           'reparto de super distinto del esperado: %s. Esta ROM no es para tu equipo.' % nombres)
    exigir(img_sectors % 8 == 0 and NEW_START + img_sectors <= SUPER_N, 'la imagen no cabe')
    for e in new_e:
        n, _, s, _ = struct.unpack('<QIQI', e)
        if s != NEW_START:
            exigir(s + n <= NEW_START, 'solape con particiones existentes. Esta ROM no es para tu equipo.')
    tab[0], tab[1] = new_p, new_e
    out_t, nd = b'', b''
    for t, (_, _, esz) in zip(tab, desc):
        nd += struct.pack('<III', len(out_t), len(t), esz)
        out_t += b''.join(t)
    h = bytearray(meta[:hsz])
    h[44:48] = struct.pack('<I', len(out_t))
    h[48:80] = hashlib.sha256(out_t).digest()
    h[80:128] = nd
    h[12:44] = b'\0' * 32
    h[12:44] = hashlib.sha256(bytes(h)).digest()
    blob = (bytes(h) + out_t).ljust(max(hsz + tsz, hsz + len(out_t)), b'\0')
    a = bytearray(area)
    for off in (p0, b0):
        a[off:off + len(blob)] = blob
    return bytes(a)


def img_sectors(img):
    n = os.path.getsize(img)
    exigir(n % 4096 == 0, 'tamano de imagen no valido')
    with open(img, 'rb') as f:
        f.seek(1080)
        exigir(f.read(2) == b'\x53\xef', 'la imagen no es ext4 sin comprimir (descomprime el .xz)')
    return n // 512


class Dev:
    def __init__(self, ruta, escribir):
        real = os.path.realpath(ruta)
        with open('/proc/mounts') as f:
            exigir(not any(line.startswith(real) for line in f), 'hay particiones montadas de ' + real)
        flags = (os.O_RDWR | os.O_SYNC) if escribir else os.O_RDONLY
        self.fd = os.open(real, flags | os.O_DIRECT)
        exigir(os.lseek(self.fd, 0, os.SEEK_END) == SIZE, 'el tamano no es el de la eMMC del HY300 Pro')
        h = self.rd(512, 512)
        exigir(h[:8] == b'EFI PART', 'no hay tabla GPT')
        lba = struct.unpack_from('<Q', h, 72)[0]
        n, esz = struct.unpack_from('<II', h, 80)
        ent = self.rd(lba * 512, (n * esz + 511) // 512 * 512)
        self.gpt = {}
        for i in range(n):
            e = ent[i * esz:(i + 1) * esz]
            if e[:16] == b'\0' * 16:
                continue
            a, z = struct.unpack_from('<QQ', e, 32)
            self.gpt[e[56:128].decode('utf-16le').rstrip('\0')] = (a, z - a + 1)
        exigir(self.gpt.get('super') == (SUPER0, SUPER_N), 'la particion super no esta donde se esperaba')
        for p in ('misc', 'metadata', 'UDISK'):
            exigir(p in self.gpt, 'falta la particion ' + p)

    def rd(self, off, n):
        b = mmap.mmap(-1, n)
        exigir(os.preadv(self.fd, [b], off) == n, 'lectura incompleta')
        return bytes(b)

    def wr(self, off, d):
        b = mmap.mmap(-1, len(d))
        b.write(d)
        exigir(os.pwritev(self.fd, [b], off) == len(d), 'escritura incompleta')

    def regiones(self):
        """nombre -> (offset en bytes, longitud): todo lo que la instalacion o el primer arranque tocan"""
        r = {'super_lp': (SUPER0 * 512, LP_AREA),
             'super_hueco': ((SUPER0 + NEW_START) * 512, (SUPER_N - NEW_START) * 512)}
        for p in ('misc', 'metadata', 'media_data', 'Reserve0', 'frp', 'UDISK'):
            if p in self.gpt:
                r[p] = (self.gpt[p][0] * 512, self.gpt[p][1] * 512)
        return r

    def volcar(self, off, ln, ruta):
        h = hashlib.sha256()
        with open(ruta, 'wb') as o:
            for p in range(0, ln, CH):
                d = self.rd(off + p, min(CH, ln - p))
                o.write(d)
                h.update(d)
        return h.hexdigest()

    def hash(self, off, ln):
        h = hashlib.sha256()
        for p in range(0, ln, CH):
            h.update(self.rd(off + p, min(CH, ln - p)))
        return h.hexdigest()

    def escribir(self, off, ruta):
        """escribe un fichero y lo relee"""
        h = hashlib.sha256()
        ln = 0
        with open(ruta, 'rb') as f:
            while d := f.read(CH):
                self.wr(off + ln, d)
                h.update(d)
                ln += len(d)
        return self.hash(off, ln) == h.hexdigest()


def manifiesto(c):
    p = os.path.join(c, 'manifiesto.json')
    exigir(os.path.exists(p), 'no hay respaldo completo en ' + c)
    with open(p) as f:
        return json.load(f)


def confirmar(texto):
    print(texto)
    exigir(input('Escribe SI para continuar: ') == 'SI', 'cancelado')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('modo', choices=['respaldo', 'instalar', 'actualizar', 'restaurar'])
    ap.add_argument('--disco', required=True)
    ap.add_argument('--carpeta', required=True, help='donde se guarda el respaldo de TU equipo')
    ap.add_argument('--imagen', help='system.img sin comprimir')
    a = ap.parse_args()
    c = a.carpeta
    lp_nuevo = os.path.join(c, 'lp_nuevo.img')
    dev = Dev(a.disco, a.modo != 'respaldo')

    def copia(k):
        return os.path.join(c, k + '.img')

    if a.modo == 'respaldo':
        exigir(not os.path.exists(os.path.join(c, 'manifiesto.json')), 'ya hay un respaldo ahi: no se sobrescribe')
        os.makedirs(c, exist_ok=True)
        m = {}
        for k, (off, ln) in dev.regiones().items():
            s = dev.volcar(off, ln, copia(k))
            exigir(sha_fichero(copia(k)) == s, 'respaldo mal escrito: ' + k)
            m[k] = {'off': off, 'len': ln, 'sha256': s}
            print('%-12s %8.1f MiB %s' % (k, ln / 2**20, s[:16]), flush=True)
        with open(os.path.join(c, 'manifiesto.json'), 'w') as f:
            json.dump(m, f, indent=1)
    elif a.modo in ('instalar', 'actualizar'):
        exigir(a.imagen, 'falta --imagen')
        m = manifiesto(c)
        for k in ('super_lp', 'misc'):
            exigir(sha_fichero(copia(k)) == m[k]['sha256'], 'respaldo corrupto: ' + k)
        n = img_sectors(a.imagen)
        with open(copia('super_lp'), 'rb') as f:
            nuevo = nuevos_metadatos(f.read(), n)
        actual = dev.hash(SUPER0 * 512, LP_AREA)
        if a.modo == 'instalar' and not os.path.exists(lp_nuevo):
            exigir(actual == m['super_lp']['sha256'], 'el disco ya no coincide con el respaldo')
        else:
            exigir(os.path.exists(lp_nuevo) and actual in (sha_fichero(lp_nuevo), m['super_lp']['sha256']),
                   'super no coincide con el respaldo ni con una instalacion anterior')
        confirmar('Se va a escribir en %s.%s' % (
            a.disco, ' SE BORRAN LOS DATOS DEL PROYECTOR.' if a.modo == 'instalar' else ''))
        if a.modo == 'instalar' and dev.hash(m['misc']['off'], m['misc']['len']) != m['misc']['sha256']:
            exigir(dev.escribir(m['misc']['off'], copia('misc')), 'fallo al devolver misc')
        exigir(dev.escribir((SUPER0 + NEW_START) * 512, a.imagen), 'la system no se releyo igual')
        print('system escrita y releida', flush=True)
        if a.modo == 'instalar':
            for k in ('metadata', 'UDISK'):
                off, ln = dev.regiones()[k]
                z = ln if k == 'metadata' else 8 << 20
                for p in range(0, z, CH):
                    dev.wr(off + p, b'\0' * min(CH, z - p))
                print('%s puesto a cero (%d MiB): se formatea al arrancar' % (k, z >> 20))
        with open(lp_nuevo, 'wb') as f:
            f.write(nuevo)
        exigir(dev.escribir(SUPER0 * 512, lp_nuevo), 'los metadatos LP no se releyeron igual')
        print('metadatos LP escritos y releidos')
    else:
        m = manifiesto(c)
        for k, v in m.items():
            exigir(sha_fichero(copia(k)) == v['sha256'], 'respaldo corrupto: ' + k)
        confirmar('Se va a devolver %s al respaldo.' % a.disco)
        # los metadatos LP al final: hasta entonces el sistema no cambia de definicion
        for k in sorted(m, key=lambda k: k == 'super_lp'):
            v = m[k]
            if dev.hash(v['off'], v['len']) == v['sha256']:
                print('%-12s ya igual' % k, flush=True)
                continue
            exigir(dev.escribir(v['off'], copia(k)), 'fallo al restaurar ' + k)
            print('%-12s restaurada y verificada' % k, flush=True)
    os.fsync(dev.fd)
    os.close(dev.fd)
    print('RESULTADO: OK')


if __name__ == '__main__':
    main()
