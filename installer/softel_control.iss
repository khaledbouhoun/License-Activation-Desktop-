; Inno Setup script for Softel Control.
; Build the new version:
;   ISCC.exe installer\softel_control.iss
; Build the old-PC version (Flutter 3.44.2 copy):
;   ISCC.exe /DFlavor=old /DSourceDir="..\..\softel_control_win-old\build\windows\x64\runner\Release" installer\softel_control.iss

#ifndef Flavor
  #define Flavor "new"
#endif
#ifndef SourceDir
  #define SourceDir "..\build\windows\x64\runner\Release"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\installers"
#endif
; 64-bit System32 as seen from the 32-bit compiler.
#ifndef VcRuntimeDir
  #define VcRuntimeDir "C:\Windows\Sysnative"
#endif
#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif

#define AppName "Softel Control"
#define AppExe "softel_control.exe"
#if Flavor == "old"
  #define OutName "SoftelControl-Setup-" + AppVersion + "-old-pc"
  #define Edition " (old PC)"
#else
  #define OutName "SoftelControl-Setup-" + AppVersion
  #define Edition ""
#endif

[Setup]
; Same AppId for both editions: installing one replaces the other.
AppId={{6B1E3C52-8F0D-4C77-9A3E-5D2B7F14A9C1}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}{#Edition}
AppPublisher=Softel
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename={#OutName}
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
; The whole Flutter Release folder: exe, plugin DLLs and data\.
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs; Excludes: "*.running-old.exe,*.pdb"
; Visual C++ runtime next to the exe, for PCs that do not have it.
Source: "{#VcRuntimeDir}\msvcp140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#VcRuntimeDir}\vcruntime140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#VcRuntimeDir}\vcruntime140_1.dll"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
