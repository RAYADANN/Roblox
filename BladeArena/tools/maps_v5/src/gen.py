import sys, importlib, json, math
def lua(v):
    if isinstance(v,bool): return 'true' if v else 'false'
    if v is None: return 'nil'
    if isinstance(v,(int,float)): 
        return repr(round(v,3)) if isinstance(v,float) else str(v)
    if isinstance(v,str): return json.dumps(v)
    if isinstance(v,(list,tuple)): return '{'+','.join(lua(x) for x in v)+'}'
    if isinstance(v,dict): return '{'+','.join(f'{k}={lua(x)}' for k,x in v.items() if x is not None)+'}'
    raise TypeError(v)
BUILDER=open('builder.luau').read()
for mod in sys.argv[1:]:
    M=importlib.import_module(mod).build()
    d=M.export()
    for p in d['parts']:
        for k,dv in [('tr',0),('sh',True),('col',True),('sight',None),('walk',None)]:
            if p.get(k)==dv: p.pop(k,None)
        p.pop('sight',None); p.pop('walk',None)
    for p in d['props']:
        for k,dv in [('m','plain'),('sc',1.0),('col','box'),('fp',None),('sight',None),('sh',True),('y',0),('r',0)]:
            if p.get(k)==dv: p.pop(k,None)
        p.pop('fp',None); p.pop('sight',None)
    src='local DATA = '+lua(d)+'\n'+BUILDER
    open(f'/home/claude/m5/build_{M.id}.luau','w').write(src)
    print(M.id, len(src), 'parts',len(M.parts),'props',len(M.props))
