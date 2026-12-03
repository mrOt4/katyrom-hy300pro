import sys, glob, re
import xml.etree.ElementTree as ET
V='<proyecto>/firmware/actual_sistema/vendor/etc/vintf/'
def parse_manifest():
    have={}  # (format,name) -> set((maj,min)), 
    files=[V+'manifest.xml']+sorted(glob.glob(V+'manifest/*.xml'))
    for f in files:
        try: r=ET.parse(f).getroot()
        except Exception as e: continue
        for h in r.iter('hal'):
            fmt=h.get('format','hidl'); n=h.findtext('name')
            vs=have.setdefault((fmt,n),set())
            for v in h.findall('version'):
                a,b=v.text.split('.'); vs.add((int(a),int(b)))
            for q in h.findall('fqname'):
                m=re.match(r'@(\d+)\.(\d+)::',q.text or '')
                if m: vs.add((int(m[1]),int(m[2])))
            if fmt=='aidl':
                for q in h.findall('version'): pass
                vs.add((1,0))
    return have
def parse_matrix(p):
    r=ET.parse(p).getroot(); out=[]
    for h in r.iter('hal'):
        fmt=h.get('format','hidl'); opt=h.get('optional','false')=='true'
        n=h.findtext('name'); rng=[]
        for v in h.findall('version'):
            t=v.text.strip().split('-')[0]
            a=tuple(map(int,t.split('.')))+(0,)
            rng.append((a[0],a[1],a[1]))
        out.append((fmt,n,opt,rng))
    return out
have=parse_manifest()
for p in sys.argv[1:]:
    print('==',p)
    for fmt,n,opt,rng in parse_matrix(p):
        if opt: continue
        hv=have.get((fmt,n))
        ok=False
        if hv is not None:
            ok=any(a==maj and mi>=lo for (maj,mi) in hv for (a,lo,hi) in rng) or (fmt=='aidl' and bool(hv))
        if not ok: print('  FALTA (obligatorio):',fmt,n,[f'{a}.{lo}-{hi}' for a,lo,hi in rng],'vendor tiene:',sorted(hv) if hv else None)
