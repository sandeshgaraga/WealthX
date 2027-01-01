; Makes "iPhone Simulator Setup.exe". Installs for the current user, without an administrator.
[Setup]
AppId={{6B6E1C7E-5C0A-4B7C-9E7B-1F0A7A2D26A1}
AppName=iPhone Simulator
AppVersion=2.0
AppPublisher=CapitalIQ
DefaultDirName={localappdata}\Programs\iPhone Simulator
DefaultGroupName=iPhone Simulator
DisableProgramGroupPage=yes
DisableDirPage=yes
DisableReadyPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=build
OutputBaseFilename=iPhone Simulator Setup
SetupIconFile=windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\iphone_simulator.exe
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
CloseApplications=yes

[InstallDelete]
Type: filesandordirs; Name: "{app}\data"

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{autoprograms}\iPhone Simulator"; Filename: "{app}\iphone_simulator.exe"
Name: "{autodesktop}\iPhone Simulator"; Filename: "{app}\iphone_simulator.exe"

[Run]
Filename: "{app}\iphone_simulator.exe"; Description: "Open iPhone Simulator"; Flags: nowait postinstall skipifsilent
