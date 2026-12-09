#!/usr/bin/env python3
import os, re, json, fcntl, subprocess, sys
from pathlib import Path

def parse(blob):
    g=dict(page=0,size=0,count=0,id=0,unit=0,exp=0,min=0,max=0); stack=[]; collections=[]; usages=[]; offsets={}; fields=[]; i=0
    while i<len(blob):
        p=blob[i]; i+=1
        if p==254: raise ValueError('Long HID item unsupported')
        n=(0,1,2,4)[p&3]; b=blob[i:i+n]; i+=n
        if len(b)!=n: raise ValueError('Truncated descriptor')
        v=int.from_bytes(b,'little'); s=int.from_bytes(b,'little',signed=True); t=(p>>2)&3; tag=p>>4
        if t==1:
            keys={0:'page',1:'min',2:'max',5:'exp',6:'unit',7:'size',8:'id',9:'count'}
            if tag==10: stack.append(g.copy())
            elif tag==11: g=stack.pop()
            elif tag in keys: g[keys[tag]]=s if tag==1 or (tag==2 and g['min']<0) else ((v&15)-16 if v&8 else v&15) if tag==5 else v
        elif t==2 and tag==0: usages.append(v if n==4 else (g['page']<<16)|v)
        elif t==0:
            if tag==10: collections.append(usages[0] if usages else 0)
            elif tag==12: collections.pop()
            elif tag==11:
                rid=g['id']; size=g['size']; count=g['count']; off=offsets.get(rid,0)
                if size*count>32768 or off+size*count>32768: raise ValueError('Oversized report')
                if not v&1 and v&2 and 0<size<=32 and 0x840004 in collections:
                    for j,u in enumerate(usages[:count]):
                        fields.append(dict(g,usage=u,path=tuple(collections),offset=off+j*size))
                offsets[rid]=off+size*count
            usages=[]
    return fields, offsets

def capabilities(blob):
    fields, lengths=parse(blob); result={}
    for f in fields:
        u,p,unit=f['usage'],f['path'],f['unit']; key=None; base=0
        if u==0x840035 and unit==0 and (0x840016 in p or 0x84001c in p): key='load'
        elif u==0x840044 and unit==0xd121 and (0x840016 in p or 0x84001c in p): key='rated'; base=-7
        elif u==0x840030 and unit==0xf0d121:
            if 0x840012 in p: key='battery'; base=-7
            elif 0x84001a in p: key='input'; base=-7
        elif u==0x850068 and unit==0x1001: key='runtime'
        if key:
            rank=0 if key=='runtime' and 0x840024 in p else 1
            f=dict(f,scale=10**(base+f['exp']),length=(lengths[f['id']]+7)//8,rank=rank)
            if key not in result or rank<result[key]['rank']: result[key]=f
    return result

def discover():
    env=dict(os.environ,LC_ALL='C'); paths=subprocess.check_output(['upower','-e'],text=True,env=env,timeout=2).splitlines(); ups=[]
    for path in paths:
        if '/ups_' not in path: continue
        text=subprocess.check_output(['upower','-i',path],text=True,env=env,timeout=2)
        m=re.search(r'^\s*native-path:\s*(/sys/\S+)',text,re.M)
        if m: ups.append(Path(m[1]).resolve())
    if not ups: return None,{},'disconnected'
    if len(ups)!=1: return None,{},'read_failed'
    interface=next((p for p in ups[0].parents if (p/'bInterfaceNumber').exists()),None)
    if interface is None: return None,{},'unsupported'
    matches=[]
    descriptor_failed = False
    for raw in Path('/sys/class/hidraw').glob('hidraw*'):
        device=(raw/'device').resolve()
        if interface not in device.parents: continue
        try:
            caps=capabilities((device/'report_descriptor').read_bytes())
        except (OSError, ValueError, IndexError):
            descriptor_failed = True
            continue
        if caps: matches.append((raw,caps))
    if not matches:
        return None, {}, 'read_failed' if descriptor_failed else 'unsupported'
    if len(matches) != 1:
        return None, {}, 'read_failed'
    return matches[0][0],matches[0][1],'available'

def decode_measurement(key, field, buf, received):
    # Some descriptors overstate report count. Only consume returned bytes.
    required=1+(field['offset']+field['size']+7)//8
    if not required<=received<=len(buf) or buf[0]!=field['id']:
        return None
    v=(int.from_bytes(buf[1:received],'little')>>field['offset'])&((1<<field['size'])-1)
    if field['min']<0 and v&(1<<(field['size']-1)):
        v-=1<<field['size']
    # Keep logical bounds except an inherited one-byte voltage maximum
    # on a wider field; retain independent physical plausibility bounds.
    if v<field['min'] or (v>field['max'] and not (
        key in ('input','battery') and field['size']>8 and field['max']==255)):
        return None
    value=v*field['scale']
    limits={'load':100,'rated':1000000,'input':10000,'battery':10000,'runtime':31536000}
    if 0<=value<=limits[key] and (key!='rated' or value>0):
        return round(value*100 if key=='battery' else value,4)
    return None

def main():
    raw,caps,status=discover()
    if raw is None: return {'status':status}
    if '--rule' in sys.argv:
        device=(raw/'device').resolve(); interface=next(p for p in device.parents if (p/'bInterfaceNumber').exists()); usb=interface.parent
        vid=(usb/'idVendor').read_text().strip(); pid=(usb/'idProduct').read_text().strip(); num=(interface/'bInterfaceNumber').read_text().strip()
        if not all(re.fullmatch(r'[0-9a-fA-F]{4}',x) for x in (vid,pid)) or not re.fullmatch(r'[0-9a-fA-F]{2}',num): raise ValueError('Invalid USB identity')
        print(f'SUBSYSTEM=="hidraw", IMPORT{{builtin}}="usb_id", ATTRS{{idVendor}}=="{vid}", ATTRS{{idProduct}}=="{pid}", ENV{{ID_USB_INTERFACE_NUM}}=="{num}", TAG+="uaccess"'); return None
    result={'capabilities':list(caps)}
    try: fd=os.open('/dev/'+raw.name,os.O_RDONLY|os.O_CLOEXEC)
    except PermissionError: return dict(result,status='permission_denied')
    try:
        for key,f in caps.items():
            try:
                buf=bytearray(f['length']+1); buf[0]=f['id']; request=(3<<30)|(len(buf)<<16)|(ord('H')<<8)|7
                received=fcntl.ioctl(fd,request,buf,True)
                value=decode_measurement(key,f,buf,received)
                if value is not None: result[key]=value
            except OSError: continue
    finally: os.close(fd)
    n=len(result)-1; return dict(result,status='available' if n==len(caps) and n>0 else 'partial' if n else 'read_failed')

if __name__=='__main__':
    if os.geteuid() == 0:
        sys.exit('Run the UPS helper as your regular desktop user.')
    try:
        result=main()
        if result is not None:
            if '--rule' in sys.argv: sys.exit(1)
            if '--check' in sys.argv: print({'available':'Extended telemetry available.','partial':'Some measurements available.','permission_denied':'USB permission required.','unsupported':'No supported telemetry found.','disconnected':'UPS not detected.','read_failed':'Telemetry read failed.'}.get(result['status'],result['status']))
            else: print(json.dumps(result))
    except (OSError,ValueError,IndexError,StopIteration,subprocess.SubprocessError):
        if '--rule' in sys.argv: sys.exit(1)
        print('Telemetry discovery failed.' if '--check' in sys.argv else '{"status":"read_failed"}')
