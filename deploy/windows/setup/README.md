# PHILCST guided Windows setup — testing companion

The **Guided-Install** download includes this helper and the complete version-matched
Windows server ZIP. The smaller **Guided-Setup** companion needs that ZIP separately.
Neither is an EXE, updater, or browser-client Connect helper.
It is unsigned and native Windows acceptance is still required. Get both ZIPs
from the authorized distributor; helper-supplied checksums are not publisher trust.

1. Download the complete **Guided-Install** ZIP and choose **Extract All** in Explorer.
2. Open the extracted `PHILCST-Windows-Setup` folder. Keep the inner server ZIP zipped.
3. Double-click **Install PHILCST.cmd** and approve Windows administrator permission.
4. Read the testing-candidate notice. The complete bundle finds its inner server ZIP
   automatically. Only the smaller companion asks you to select a separate ZIP.
5. Wait for verification and installation. Approve the separate HTTPS certificate
   prompt only for this installation. No fingerprint copying is necessary.
6. Setup creates **Open PHILCST VMS** on the shared desktop and opens the setup page.
   The installer privately supplies the first-admin code from the protected installed
   setup file. There is no default password. Never post setup codes in chat/screenshots.

Only a fresh, isolated Windows 10/11 Intel/AMD x64 test PC is supported by this
companion. An existing/mismatched/incomplete installation is preserved and referred
to its administrator. Services, provisioning, writer fencing and permissions still
use the existing package installer; this helper does not reset or adopt old data.

If HTTPS consent is declined, installation remains but browser access is pending;
use the installed operator guide to finish enrollment. A failed install retains
its protected staging/log folder under Program Files for administrator investigation.
Do not repeatedly reinstall, delete the installation or bypass browser warnings.

The launcher selects a policy only for its PowerShell process; it never changes a
CurrentUser/LocalMachine execution policy, disables Defender, changes school Group
Policy, or unblocks the whole Downloads folder. School policy or Windows security
may still block unsigned testing software; ask school IT rather than overriding it.
The helper uses local files only; no network download or production updater is added.

Authenticode signing, a compiled/publisher-signed Setup.exe, native UAC/SmartScreen,
certificate-store/browser and clean offline install/reboot testing remain release
gates. A passing hash/parser/fixture test does not certify Windows installation.
