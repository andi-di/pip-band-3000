from struct import unpack_from,pack
from compiler.phosphor import decode
from compiler.pack import require

def image(raw,multiple):
    typ,n,mode,z,w,h,size=unpack_from('<BBBBHHI',raw)
    require(typ==16 and z==0 and w<=336 and h<=480 and size==len(raw)-12,'image bounds')
    pos=12
    if multiple:
        require(mode==4 and n>0,'list')
        lengths=unpack_from('<'+'I'*n,raw,pos)
        pos+=4*n
    else:
        require(mode==0 and n==4,'single bitmap')
        lengths=(size,)
    for length in lengths:
        end=pos+length
        require(raw[pos:pos+4]==bytes.fromhex('e021a55a'),'RLE header')
        expect=w*h+1024
        require(unpack_from('<I',raw,pos+4)[0]==expect*16+1,'RLE length')
        pos+=8
        count=0
        while pos<end:
            tag=raw[pos]
            require(tag&127,'empty packet')
            count+=tag&127
            pos+=1+((tag&127) if tag&128 else 1)
        require(count==expect and pos==end,'RLE encoding')
    require(pos==len(raw),'trailing bytes')
    return len(lengths)

def tables(p,h,ranges):
    res={}
    for k in range(10):
        n,t=unpack_from('<II',p,h+8+8*k)
        if not n: continue
        require(k in [0,2,3,4,5,7] or (h==168 and k==9 and n==4),'unexpected table')
        ranges.append((t,t+n*16))
        for i in range(n):
            key,zero,start,size=unpack_from('<IIII',p,t+16*i)
            require(key==k<<24|i and not zero and size and start+size<=len(p),'record')
            ranges.append((start,start+size))
            res[key]=p[start:start+size]
    return res

def verify(p,files,cfg):
    require(p[:4]==bytes.fromhex('5aa53412') and p[28:31]==bytes([2,0,4]),'header')
    for pos,key in ((40,'id'),(104,'title')):
        require(p[pos:pos+64]==cfg[key].encode().ljust(64,b'\0'),'release '+key)
    start=unpack_from('<I',p,32)[0]
    end=start+12+unpack_from('<I',p,start+8)[0]
    image(p[start:end],False)
    ranges=[(0,344),(start,end)]
    for h in [168,256]:
        data=tables(p,h,ranges)
        if h==168:
            # Both native REST widgets map the same whole-hour thresholds.
            for anchor,index,x,y in ((7,6,22,315),(10,9,18,361)):
                widget=(7<<24)|index
                require(data[anchor]==pack('<IhhII',widget,x,y,0,0),'REST position')
                require(data[widget][:2]==pack('<H',0x2808) and data[widget][3]==32
                        and data[widget][16:]==pack('<9i',*range(9)),'REST hour mapping')
            layers=[v[3] for k,v in data.items() if k>>24==0]
            require(len(layers)==23 and layers[-5:]==[5,9,9,9,9] and layers.count(9)==4,
                    'four STAT shortcuts above Lua')
            for i,(x,y) in enumerate(((11,155),(253,155),(11,279),(253,279))):
                require(data[19+i]==pack('<IhhII',(9<<24)|i,x,y,0,0),'STAT icon position')
        refs=set()
        sizes={k:image(r,k>>24==3) for k,r in data.items() if k>>24 in (2,3)}
        assets=[]
        for key,r in data.items():
            kind=key>>24
            if kind==0:
                target,x,y,z,t=unpack_from('<IhhII',r)
                require(0<=x<336 and 0<=y<480 and not (z or t),'anchor')
                refs.add(target)
            elif kind==7:
                target=unpack_from('<I',r,8)[0]
                require(target>>24==3 and target in sizes,'widget')
                require((r[3]>>4==1 and len(r)==20) or (r[3]==32 and len(r)==16+4*sizes[target]),'mapping')
                refs.add(target)
            elif kind==4:
                target,n,ms,repeats=unpack_from('<IHHI',r)
                require(sizes[target]==n and n in (21,7) and ms=={21:100,7:143}[n] and not repeats,'animation')
                refs.add(target)
            elif kind==9:
                target=0x2000001
                actions=((b'calories',0x11330001),(b'hrm',0x10530001),
                         (b'sleep',0x10c30001),(b'stress',0x10330001))
                name,code=actions[key-(9<<24)]
                require(r==pack('<40sIIIHH',name,code,0,target,73,73),'STAT app mapping')
                sprite=data[target]
                require(unpack_from('<HH',sprite,4)==(73,73) and
                        not any(decode(sprite[12:])),'transparent shortcut target')
                refs.add(target)
            elif kind==5:
                f=files[len(assets)]
                length=int.from_bytes(r[:3],'little')
                off=20+r[3]
                raw=r[off:]
                require(r[20:off]==('_lua/'+f.name).encode() and raw==f.read_bytes() and length==len(raw),'Lua resource')
                if not assets:
                    require(raw[:15]==bytes.fromhex('1b4c7561540019930d0a1a0a040808'),'Lua ABI')
                else:
                    v=unpack_from('<I',raw)[0]
                    require(v&1023==5 and len(raw)==4+4*((v>>10)&2047)*(v>>21),'LVGL bitmap')
                assets.append(f.name)
        require(len(assets)==(len(files) if h==168 else 0),'embedded files')
        require(refs=={k for k in data if k>>24 not in [0,5] or k==5<<24},'dangling resource')
    last=0
    for start,end in sorted(ranges):
        require(last==start,'gap or overlap')
        last=end
    require(last==len(p),'file end')
