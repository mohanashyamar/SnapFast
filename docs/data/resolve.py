import json,re
idx=json.load(open('/tmp/fdc/idx.json'))
idx['WATER']=dict(src='-',desc='Water',kcal=0,p=0,c=0,f=0,portions=[])
pri={'FNDDS':0,'CoFID':1,'SR':2,'-':0}
def find(q):
    if q.startswith('id:'): return q[3:]
    q=q[2:].lower(); ws=[w for w in re.split(r'[ ,]+',q) if w]
    ex=[i for i,v in idx.items() if v['desc'].lower()==q]
    if ex: return sorted(ex,key=lambda i:pri[idx[i]['src']])[0]
    st=[i for i,v in idx.items() if v['desc'].lower().startswith(q)]
    if st: return sorted(st,key=lambda i:(pri[idx[i]['src']],len(idx[i]['desc'])))[0]
    h=[i for i,v in idx.items() if all(w in v['desc'].lower() for w in ws)]
    return sorted(h,key=lambda i:(pri[idx[i]['src']],len(idx[i]['desc'])))[0] if h else None
alias=dict(l.strip().split('=',1) for l in open('/tmp/cz/alias.txt') if '=' in l)
out=[];miss=[]
for l in open('/tmp/cz/spec.txt'):
    if l.startswith('#') or not l.strip(): continue
    cu,key,en,nat,src,g=l.rstrip('\n').split('|'); g=float(g)
    if src.startswith('r:'):
        parts=[]; ok=True
        for t in src[2:].split(';'):
            a,w=t.split('*'); i=find(alias[a]) if a in alias else find('id:'+a)
            if not i or i not in idx: miss.append((key,a)); ok=False; break
            parts.append((i,float(w)))
        if not ok: continue
        tw=sum(w for _,w in parts); per={k:sum(idx[i][k]*w/100 for i,w in parts)/tw*100 for k in 'kcal p c f'.split()}
        srcs='; '.join(f"{idx[i]['src']} {i} {idx[i]['desc']} ({w:g} g)" for i,w in parts if i!='WATER')
        note='approx: recipe estimate from listed ingredients'
    else:
        i=find(src)
        if not i or i not in idx: miss.append((key,src)); continue
        per={k:idx[i][k] for k in 'kcal p c f'.split()}; srcs=f"{idx[i]['src']} {i} {idx[i]['desc']}"
        q=src[2:].lower(); note='' if idx[i]['desc'].lower().startswith(q) or src.startswith('id:') else 'approx: closest match'
    out.append(dict(cuisine=cu,key=key,en=en,native=nat,grams=g,kcal=round(per['kcal']*g/100),protein=round(per['p']*g/100,1),carbs=round(per['c']*g/100,1),fat=round(per['f']*g/100,1),per100=dict(kcal=round(per['kcal'],1),p=round(per['p'],1),c=round(per['c'],1),f=round(per['f'],1)),source=srcs,note=(note+'; ' if note else '')+'portion: typical serving (approx)'))
json.dump(out,open('/tmp/cz/dishes.json','w'),ensure_ascii=False,indent=0)
print(len(out),'miss',len(miss)); [print(' MISS',m) for m in miss]
for d in out:
    if 'closest' in d['note']: print(d['key'],'<-',d['source'][:90])
