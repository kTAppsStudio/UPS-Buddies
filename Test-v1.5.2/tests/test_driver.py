import sys, unittest
from pathlib import Path
from unittest.mock import patch
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'contents/scripts'))
from drivers import apc_bgm2200b_gr as driver
import importlib.util
spec=importlib.util.spec_from_file_location('reader',Path(__file__).resolve().parents[1]/'contents/scripts/read-ups.py')
reader=importlib.util.module_from_spec(spec); spec.loader.exec_module(reader)
class Tests(unittest.TestCase):
    def test_unsupported(self):
        with patch.object(reader.Path,'glob',return_value=[]):
            self.assertEqual(reader.main()['status'],'unsupported')
    def test_denied(self):
        with patch.object(driver.os,'open',side_effect=PermissionError):
            self.assertEqual(driver.read('/dev/mock')['status'],'permission_denied')
    def test_reads(self):
        for values,status in [([10,1320,234,2640,678],'available'),([10,0,234,2640,678],'partial'),([OSError()]*5,'read_failed')]:
            with patch.object(driver.os,'open',return_value=9),patch.object(driver.os,'close'),patch.object(driver,'read_feature',side_effect=values):
                self.assertEqual(driver.read('/dev/mock')['status'],status)
if __name__=='__main__': unittest.main()
