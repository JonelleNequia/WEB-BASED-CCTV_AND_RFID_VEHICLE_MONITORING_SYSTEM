"""Build a small, version-bound GUI companion to a complete Windows testing ZIP.

No package payload is changed, downloaded, installed or published by this builder.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import zipfile

ROOT = Path(__file__).resolve().parents[2]


def build(package, out, source=ROOT, include_package=False):
    package, out, source = Path(package), Path(out), Path(source)
    if not re.fullmatch(r'PHILCST-VMS-[A-Za-z0-9.-]+-win64\.zip', package.name):
        raise ValueError('Select a complete versioned Windows ZIP, not source/client files')
    with zipfile.ZipFile(package) as archive:
        info = json.loads(archive.read('PHILCST-VMS/BUILD-INFO.json').decode('utf-8-sig'))
    if info.get('architecture') != 'win_amd64' or info.get('channel') != 'development':
        raise ValueError('This unsigned setup companion is for Windows development candidates only')
    version = info['version']
    if not re.fullmatch(r'\d+\.\d+\.\d+-[A-Za-z0-9.-]+', version) or package.name != f'PHILCST-VMS-{version}-win64.zip':
        raise ValueError('Package filename/version disagree')
    if not re.fullmatch('[a-f0-9]{64}', info['source']['source_sha256']) or not info.get('build_identity'):
        raise ValueError('Missing source/build identity')
    with package.open('rb') as stream:
        digest = hashlib.file_digest(stream, 'sha256').hexdigest()
    candidate = dict(schema='philcst.windows-setup.v1', product='philcst-vms', channel='development',
                     version=version, build_identity=info['build_identity'],
                     source_sha256=info['source']['source_sha256'], filename=package.name,
                     bytes=package.stat().st_size, sha256=digest)
    files = {}
    for name in ['Install PHILCST.cmd', 'setup.ps1', 'policy.ps1']:
        # Windows-native CRLF even when generated on a Mac; source files stay untouched.
        files[name] = (source/'deploy/windows/setup'/name).read_text().replace('\r\n', '\n').replace('\n', '\r\n').encode()
    for name in ['README.md', 'LICENSE', 'PROJECT-LICENSING.md']:
        path = source/'deploy/windows/setup/README.md' if name == 'README.md' else source/name
        files[name] = path.read_bytes()
    files['candidate.json'] = (json.dumps(candidate, indent=2)+'\n').encode()
    helper_hash = hashlib.sha256(b''.join(name.encode()+b'\0'+files[name] for name in sorted(files))).hexdigest()
    files['HELPER-INFO.json'] = (json.dumps(dict(schema='philcst.setup-helper.v1', helper_source_sha256=helper_hash,
        candidate=candidate, delivery='complete guided bundle' if include_package else 'companion only',
        signing='unsigned testing companion; not a publisher signature',
        files={name: hashlib.sha256(raw).hexdigest() for name, raw in sorted(files.items())}), indent=2)+'\n').encode()
    out.mkdir(parents=True, exist_ok=True)
    kind = 'Guided-Install' if include_package else 'Guided-Setup'
    target = out/f'PHILCST-Windows-{kind}-{version}-{helper_hash[:12]}.zip'
    # Refuse replacement, including when an earlier helper version has the same candidate.
    with zipfile.ZipFile(target, 'x', compression=zipfile.ZIP_DEFLATED) as archive:
        for name, raw in sorted(files.items()):
            entry = zipfile.ZipInfo('PHILCST-Windows-Setup/'+name, (2026, 1, 1, 0, 0, 0))
            entry.compress_type = zipfile.ZIP_DEFLATED
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, raw)
        if include_package:
            # Store the already compressed, unchanged server ZIP, without recompressing it.
            archive.write(package, 'PHILCST-Windows-Setup/'+package.name, compress_type=zipfile.ZIP_STORED)
    with zipfile.ZipFile(target) as archive:
        assert archive.testzip() is None
        assert all(archive.read('PHILCST-Windows-Setup/'+name) == raw for name, raw in files.items())
        if include_package:
            with archive.open('PHILCST-Windows-Setup/'+package.name) as stream:
                assert hashlib.file_digest(stream, 'sha256').hexdigest() == digest
    with target.open('rb') as stream:
        sha = hashlib.file_digest(stream, 'sha256').hexdigest()
    Path(str(target)+'.sha256').write_text(sha+'  '+target.name+'\n')
    return dict(file=str(target), bytes=target.stat().st_size, sha256=sha, candidate=candidate,
                native_windows_acceptance='NOT RUN')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--package', required=True, type=Path)
    parser.add_argument('--out', required=True, type=Path)
    parser.add_argument('--include-package', action='store_true', help='One-download bundle with the unchanged server ZIP inside')
    args = parser.parse_args()
    print(json.dumps(build(args.package, args.out, include_package=args.include_package), indent=2))
