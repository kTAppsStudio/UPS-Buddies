import importlib.util, pathlib, unittest
spec=importlib.util.spec_from_file_location('ups',pathlib.Path(__file__).parents[1]/'contents/scripts/read-ups.py'); ups=importlib.util.module_from_spec(spec); spec.loader.exec_module(ups)
class Tests(unittest.TestCase):
 def test_dynamic(self):
  blob=bytes.fromhex('05 84 09 04 a1 01 09 16 a1 00 85 71 09 35 75 08 95 01 15 00 25 64 65 00 55 00 b1 a2 85 72 09 44 75 10 27 ff ff 00 00 66 21 d1 55 07 b1 a2 c0 c0')
  c=ups.capabilities(blob); self.assertEqual(c['load']['id'],113); self.assertEqual(c['rated']['scale'],1)
 def test_unrelated(self): self.assertEqual(ups.capabilities(bytes.fromhex('05 01 09 02 a1 01 c0')), {})
 def test_voltage(self):
  c=ups.capabilities(bytes.fromhex('05 84 09 04 a1 01 09 12 a1 00 85 99 09 30 75 10 95 01 15 00 27 ff ff 00 00 67 21 d1 f0 00 55 05 b1 a2 c0 c0')); self.assertEqual(c['battery']['scale'],.01)
 def test_short_reports(self):
  for key,rid,size,raw,scale,expected in [('load',80,8,10,1,10),('rated',82,16,1320,1,1320),('battery',38,16,2720,.01,2720),('input',49,16,229,1,229)]:
   f=dict(id=rid,offset=0,size=size,min=0,max=100 if key=='load' else 65535,scale=scale)
   payload=bytes([rid])+raw.to_bytes(size//8,'little'); buf=payload+bytes(23*size//8+1-len(payload))
   self.assertEqual(ups.decode_measurement(key,f,buf,len(payload)),expected)
   self.assertIsNone(ups.decode_measurement(key,f,buf,len(payload)-1))
   self.assertIsNone(ups.decode_measurement(key,f,bytes([0])+buf[1:],len(payload)))
 def test_offset_and_bounds(self):
  f=dict(id=9,offset=8,size=16,min=0,max=255,scale=1)
  self.assertEqual(ups.decode_measurement('input',f,bytes([9,0,4,1]),4),260)
  self.assertIsNone(ups.decode_measurement('input',f,bytes([9,0,4,1]),3))
  self.assertIsNone(ups.decode_measurement('input',f,bytes([9,0,255,255]),4))
 def test_partial_capability_status(self):
  from unittest.mock import patch
  f=dict(id=9,offset=0,size=8,min=0,max=100,scale=1,length=23)
  def ioctl(fd,request,buf,mutate):
   buf[1]=10; return 2
  with patch.object(ups,'discover',return_value=(pathlib.Path('hidraw0'),{'load':f},'available')), patch.object(ups.os,'open',return_value=3), patch.object(ups.os,'close'), patch.object(ups.fcntl,'ioctl',side_effect=ioctl):
   self.assertEqual(ups.main(),{'capabilities':['load'],'load':10,'status':'available'})
if __name__=='__main__': unittest.main()
