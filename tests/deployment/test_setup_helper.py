import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
import zipfile

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('setup_helper', ROOT/'build/windows/setup-helper.py')
helper = importlib.util.module_from_spec(spec)
spec.loader.exec_module(helper)


class SetupHelper(unittest.TestCase):
    def fixture(self, directory, architecture='win_amd64'):
        package = directory/'PHILCST-VMS-1.0.0-dev.fixture-win64.zip'
        info = dict(version='1.0.0-dev.fixture', architecture=architecture, channel='development',
                    build_identity='synthetic build only', source={'source_sha256': 'a'*64})
        with zipfile.ZipFile(package, 'w') as archive:
            archive.writestr('PHILCST-VMS/BUILD-INFO.json', json.dumps(info))
        return package

    def test_binds_exact_package_and_retains_notices_without_mutating_payload(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            package = self.fixture(directory)
            before = package.read_bytes()
            result = helper.build(package, directory/'out')
            self.assertEqual(package.read_bytes(), before)
            with zipfile.ZipFile(result['file']) as archive:
                names = archive.namelist()
                self.assertIn('PHILCST-Windows-Setup/Install PHILCST.cmd', names)
                self.assertIn('PHILCST-Windows-Setup/LICENSE', names)
                candidate = json.loads(archive.read('PHILCST-Windows-Setup/candidate.json'))
                self.assertEqual(candidate, result['candidate'])
                self.assertEqual(candidate['bytes'], len(before))
                self.assertFalse(any(n.endswith(('.sqlite', '.env', '.key')) for n in names))
            with self.assertRaises(FileExistsError):
                helper.build(package, directory/'out')

    def test_refuses_wrong_architecture_and_non_server_zip(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            package = self.fixture(directory, 'arm64')
            with self.assertRaises(ValueError):
                helper.build(package, directory/'out')
            with self.assertRaises(ValueError):
                helper.build(directory/'Connect-to-PHILCST.zip', directory/'out')

    def test_one_download_bundle_contains_exact_unchanged_server_bytes(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            package = self.fixture(directory)
            before = package.read_bytes()
            result = helper.build(package, directory/'out', include_package=True)
            self.assertIn('Guided-Install', Path(result['file']).name)
            with zipfile.ZipFile(result['file']) as archive:
                self.assertEqual(archive.read('PHILCST-Windows-Setup/'+package.name), before)
                self.assertIn('beside this script', archive.read('PHILCST-Windows-Setup/setup.ps1').decode())
                self.assertEqual(json.loads(archive.read('PHILCST-Windows-Setup/HELPER-INFO.json'))['delivery'], 'complete guided bundle')
            self.assertEqual(package.read_bytes(), before)


if __name__ == '__main__':
    unittest.main()
