"""Diff aproximado dex vs fuentes AOSP: clases ausentes y metodos/campos sin rastro en el fuente.
Uso: python3 -I aosp_diff.py <src_root> <salida> <dex...>"""
import os, re, sys, subprocess, collections
src, out, dexes = sys.argv[1], sys.argv[2], sys.argv[3:]
idx = collections.defaultdict(list)
for dp, dn, fn in os.walk(src):
    if '/.git' in dp or '/tests' in dp or '/test-' in dp: continue
    for f in fn:
        if f.endswith(('.java', '.aidl')):
            parts = (dp + '/' + f).split('/')
            for k in range(2, 9): idx['/'.join(parts[-k:])].append(dp + '/' + f)
SKIP = re.compile(r'^L(java|javax|dalvik|libcore|sun|jdk|org/(apache|json|xml|w3c|ccil|kxml2)|com/(sun|google/android/(collect|gles|util|mms))|gov/nist|junit)/')
GEN = re.compile(r'(-\$\$Lambda|\$\$ExternalSyntheticLambda|\$\$Lambda|/R(\$[a-z]+)?;$|/BuildConfig;|\$Proxy|\$Stub|/I[A-Z]\w*\$(Default|Stub))')
missing, newm = [], []
srcs = {}
def text(p):
    if p not in srcs: srcs[p] = open(p, errors='ignore').read()
    return srcs[p]
for d in dexes:
    o = subprocess.run(['dexdump', '-f', d], capture_output=True, text=True, errors='ignore').stdout
    cls = None; sect = None; name = None
    for l in o.splitlines():
        m = re.match(r"\s+Class descriptor\s+: '(.*)'", l)
        if m: cls = m[1]; sect = None; continue
        m = re.match(r"\s+(Static fields|Instance fields|Direct methods|Virtual methods)\s+-", l)
        if m: sect = m[1]; continue
        m = re.match(r"\s+name\s+: '(.*)'", l)
        if m and cls and sect:
            n = m[1]
            if n in ('<init>', '<clinit>') or n.startswith(('lambda$', 'access$', '$')) or '$' in n or re.match(r'^(this|val)\$', n): continue
            c = cls[1:-1].split('$')[0]
            if SKIP.match(cls) or GEN.search(cls): continue
            cand = idx.get(c + '.java', []) + idx.get(c + '.aidl', [])
            if not cand:
                missing.append(cls); continue
            if not any(re.search(r'\b' + re.escape(n) + r'\b', text(p)) for p in cand):
                newm.append((cls, sect.split()[0] + '/' + sect.split()[1], n))
missing = sorted(set(missing))
with open(out, 'w') as f:
    f.write('## Clases sin fuente AOSP 11 (%d)\n' % len(missing))
    f.write('\n'.join(missing) + '\n\n')
    f.write('## Miembros sin rastro en el fuente AOSP 11 (%d)\n' % len(newm))
    for c, s, n in sorted(set(newm)): f.write('%s\t%s\t%s\n' % (c, s, n))
print(out, len(missing), len(set(newm)))
