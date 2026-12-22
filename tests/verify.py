from struct import unpack_from
from pathlib import Path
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
        require(k in [0,2,3,4,5,7,9],'unexpected table')
        ranges.append((t,t+n*16))
        for i in range(n):
            key,zero,start,size=unpack_from('<IIII',p,t+16*i)
            require(key==k<<24|i and not zero and size and start+size<=len(p),'record')
            ranges.append((start,start+size))
            res[key]=p[start:start+size]
    return res

def verify(p,files):
    require(p[:4]==bytes.fromhex('5aa53412') and p[28:31]==bytes([2,0,4]),'header')
    start=unpack_from('<I',p,32)[0]
    end=start+12+unpack_from('<I',p,start+8)[0]
    image(p[start:end],False)
    ranges=[(0,344),(start,end)]
    for h in [168,256]:
        data=tables(p,h,ranges)
        if h==168:
            layers=[v[3] for k,v in data.items() if k>>24==0]
            require(layers[-5:]==[9,9,9,9,5],"detail panel above four actions")
        hits={}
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
                name,action,z,target,height,width=unpack_from('<40sIIIHH',r)
                require(len(r)==56 and name.rstrip(b"\0") in (b"calories",b"hrm",b"sleep",b"stress"),'shortcut name')
                require(not z and target in sizes and width>0 and height>0,'shortcut target')
                require(unpack_from("<HH",data[target],4)==(width,height),"hit image dimensions")
                anchor=next(unpack_from('<IhhII',a) for k,a in data.items() if k>>24==0 and unpack_from('<I',a)[0]==key)
                require(anchor[1]+width<=336 and anchor[2]+height<=480 and anchor[2]>=82,'shortcut hit bounds')
                x,y=anchor[1:3]
                hits[name.rstrip(b"\0")]=(x,y,x+width,y+height)
                require(action=={b"calories":0x11330001,b"hrm":0x10530001,b"sleep":0x10c30001,b"stress":0x10330001}[name.rstrip(b"\0")],'shortcut action')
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
        if h==168:
            require(all(b<=375 for l,t,r,b in hits.values()),"steps must be read-only")
            for name,x,y in [(b"calories",47,191),(b"hrm",289,191),(b"sleep",47,315),
                             (b"stress",289,315)]:
                require([k for k,(l,t,r,b) in hits.items() if l<=x<r and t<=y<b]==[name],"STAT hit target")
        require(sum(k>>24==9 for k in data)==(4 if h==168 else 0),'shortcut count')
        require(len(assets)==(len(files) if h==168 else 0),'embedded files')
        require(refs=={k for k in data if k>>24 not in [0,5] or k==5<<24},'dangling resource')
    last=0
    for start,end in sorted(ranges):
        require(last==start,'gap or overlap')
        last=end
    require(last==len(p),'file end')
