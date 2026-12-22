# Guided Windows installation - GitHub publication

22 December 2026, Asia/Manila. **Published testing pre-release, not production certification.**

Release: https://github.com/JonelleNequia/WEB-BASED-CCTV_AND_RFID_VEHICLE_MONITORING_SYSTEM/releases/tag/windows-guided-setup-2026.12.22.1

One complete download includes the original verified Windows server ZIP plus the guided
setup scripts. Staff use Extract All, then Install PHILCST.cmd; the bundled ZIP is found
automatically. Administrator/testing consent and separate root-certificate consent remain.
There is no Setup.exe, permanent policy change, runtime download or silent CA enrollment.

## Exact published assets

| Asset | Bytes | SHA-256 |
| --- | ---: | --- |
| [PHILCST-Windows-Guided-Install-0.1.0-d6.4-dev.ecc499bd0d7a-4ba39157d643.zip](https://github.com/JonelleNequia/WEB-BASED-CCTV_AND_RFID_VEHICLE_MONITORING_SYSTEM/releases/download/windows-guided-setup-2026.12.22.1/PHILCST-Windows-Guided-Install-0.1.0-d6.4-dev.ecc499bd0d7a-4ba39157d643.zip) | 577,400,863 | `7db39bedb6addc9c4696717a43a2d1a52df9376e638b3b7946e3313a1135ee8d` |
| [PACKAGE-INFO.json](https://github.com/JonelleNequia/WEB-BASED-CCTV_AND_RFID_VEHICLE_MONITORING_SYSTEM/releases/download/windows-guided-setup-2026.12.22.1/PACKAGE-INFO.json) | 1,187 | `04a0e5b2cf11674bd401494f077458def6768f3588da750c3bf3ee12f0084aa4` |
| [WINDOWS-QUICKSTART.md](https://github.com/JonelleNequia/WEB-BASED-CCTV_AND_RFID_VEHICLE_MONITORING_SYSTEM/releases/download/windows-guided-setup-2026.12.22.1/WINDOWS-QUICKSTART.md) | 2,721 | `262904fe97e237f5dda519f98548547d2aea53db021be02abe032db270051bbc` |
| [LICENSE](https://github.com/JonelleNequia/WEB-BASED-CCTV_AND_RFID_VEHICLE_MONITORING_SYSTEM/releases/download/windows-guided-setup-2026.12.22.1/LICENSE) | 34,523 | `0d96a4ff68ad6d4b6f1f30f713b18d5184912ba8dd389f86aa7710db079abcb0` |
| [PROJECT-LICENSING.md](https://github.com/JonelleNequia/WEB-BASED-CCTV_AND_RFID_VEHICLE_MONITORING_SYSTEM/releases/download/windows-guided-setup-2026.12.22.1/PROJECT-LICENSING.md) | 1,268 | `c4b2eaaea52a43913b9e2f750a63d6b1783513390b4673698be4c8b35c985866` |
| [SHA256SUMS](https://github.com/JonelleNequia/WEB-BASED-CCTV_AND_RFID_VEHICLE_MONITORING_SYSTEM/releases/download/windows-guided-setup-2026.12.22.1/SHA256SUMS) | 475 | `77335d8129af69d9a85e03bef2784d9d0be31cfd0a06503cfcbca085ba54cb4d` |

All six assets were uploaded to a new draft, server sizes/digests matched, then the release
was published as a pre-release without making it stable/latest. All six were fully
downloaded anonymously and every size/SHA-256 matched the local originals. The bundled
server ZIP remains 577,378,918 bytes with SHA-256 a9bddedc71fd8c1efa47f77342968b171f5b0a202202d9a95be411a6f33d45ef.

## Source and preservation

Helper release source: 8a2e1c7b89a0edcbbfb1d39c8cb2ef371086b924 (parentless, no inherited DB/backup tree).
Helper/default-branch implementation commit: 4063100b23baae5f50a939dd10d775bc1b1a4904.
Original runtime source: 04b9b7b54835bb3b3513be009e1e12e1ed4d6f91 in the original D6 matching
source archive. The wrapper is a new delivery revision, not a new app/schema/runtime build.
Old D6 release assets and tags, Mac downloads, data/devices, account/security behavior and
production update/transfer allowlists were not replaced or modified. Current working HEAD
and staged index were retained; no live installation/migration or local trust mutation ran.

## Checks and limitations

Local: 18 Python package tests, 16 PowerShell setup checks, syntax/member hashes/CRC
and unchanged inner payload hash passed. Native run: https://github.com/JonelleNequia/WEB-BASED-CCTV_AND_RFID_VEHICLE_MONITORING_SYSTEM/actions/runs/50939191224

Windows Server 2022 hosted runner actually executed PS5.1 policy fixtures, Windows Forms
capability, native ACL construction/application, argv round trip, downloaded/extracted
the exact original D6 ZIP, checked its content inventory and ran its bundled PHP/SQLite/
Argon2id plus Python CPU/recorded-model readiness. This tests packaged runtime execution
on that developer-equipped hosted server, not a clean Windows 10/11 user installation.

Still NOT RUN: interactive setup/UAC/SmartScreen, actual service installation, certificate
store/browser enrollment, first-admin login, clean no-internet target, reboot and cameras/
readers. Unsigned distribution can still trigger Windows/school policy blocks. Declining
HTTPS consent currently needs the administrator enrollment workflow. These are explicit
remaining blockers to calling the package universally ready-to-use. No safety check was
removed to claim acceptance.
