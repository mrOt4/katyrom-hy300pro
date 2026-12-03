import sys,re
def load(p):
    d={}
    for l in open(p,errors='ignore'):
        l=l.strip()
        m=re.match(r'(CONFIG_\w+)=(.*)',l)
        if m: d[m[1]]=m[2]; continue
        m=re.match(r'# (CONFIG_\w+) is not set',l)
        if m: d[m[1]]='n'
    return d
dev=load(sys.argv[1])
for p in sys.argv[2:]:
    req=load(p); miss=[]
    for k,v in req.items():
        have=dev.get(k,'n')
        if have!=v and not (v=='y' and have=='m' and False): miss.append((k,v,have))
    print('==',p,'requisitos',len(req),'incumplidos',len(miss))
    for k,v,h in sorted(miss): print('  ',k,'pide',v,'tiene',h)
