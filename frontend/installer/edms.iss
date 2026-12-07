; edms.iss - Installer for EDMS (Docsecure Electronic Document Management System)
;
; Build the release first, pointed at the live server:
;   flutter build windows --release --dart-define=API_BASE_URL=https://edms.docsecuresd.com
; or run installer\build_installer.bat, which builds the release and then this installer.

[Setup]
AppName=EDMS
AppVersion=1.3.1
AppVerName=EDMS 1.3.1
; Keep AppId the same in every version so a new installer upgrades the old install.
AppId={{6C9E2D4A-8B1F-4E7A-9C35-2F6D0A1B7E48}
DefaultDirName={autopf}\EDMS
DefaultGroupName=EDMS
OutputDir=C:\EDMS\EDMS_Cloud\frontend\Outputs
OutputBaseFilename=EDMS-Setup-1.3.1
Compression=lzma
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=C:\EDMS\EDMS_Cloud\frontend\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\pspf_edms_app.exe
UninstallDisplayName=EDMS
AppPublisher=Docsecure Eswatini
AppPublisherURL=https://edms.docsecuresd.com
AppSupportURL=https://edms.docsecuresd.com
AppUpdatesURL=https://edms.docsecuresd.com
VersionInfoVersion=1.3.1
VersionInfoCompany=Docsecure Eswatini
VersionInfoDescription=EDMS - Electronic Document Management System
VersionInfoCopyright=Copyright (C) 2026 Docsecure Eswatini
CloseApplications=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
; Include all compiled Flutter Windows output files
Source: "C:\EDMS\EDMS_Cloud\frontend\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
; Visual C++ runtime next to the exe, so the app starts on PCs without the VC++ Redistributable.
; (Sysnative = the real 64-bit System32 as seen by the 32-bit Inno compiler.)
Source: "C:\Windows\Sysnative\msvcp140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "C:\Windows\Sysnative\vcruntime140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "C:\Windows\Sysnative\vcruntime140_1.dll"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\EDMS"; Filename: "{app}\pspf_edms_app.exe"
Name: "{commondesktop}\EDMS"; Filename: "{app}\pspf_edms_app.exe"; Tasks: desktopicon
Name: "{group}\Uninstall EDMS"; Filename: "{uninstallexe}"
Name: "{commonstartup}\EDMS"; Filename: "{app}\pspf_edms_app.exe"; Tasks: startupicon

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop icon"; GroupDescription: "Additional icons:"
Name: "startupicon"; Description: "Start with &Windows"; GroupDescription: "Additional options:"; Flags: unchecked

[Registry]
Root: HKLM; Subkey: "Software\Docsecure\EDMS"; ValueType: string; ValueName: "InstallPath"; ValueData: "{app}"; Flags: uninsdeletekey
Root: HKLM; Subkey: "Software\Docsecure\EDMS"; ValueType: string; ValueName: "Version"; ValueData: "1.3.1"; Flags: uninsdeletekey

[Run]
Filename: "{app}\pspf_edms_app.exe"; Description: "Launch EDMS"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{app}"

[Code]
procedure InitializeWizard();
begin
  WizardForm.WelcomeLabel1.Caption := 'Welcome to EDMS Setup';
  WizardForm.WelcomeLabel2.Caption := 'This will install EDMS on your computer.' + #13#10#13#10 +
    'EDMS is Docsecure''s electronic document management system: capture, index, approve, retain and find your organisation''s records securely.' + #13#10#13#10 +
    'Click Next to continue, or Cancel to exit Setup.';
end;
