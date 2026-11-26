#define AppVersion GetEnv("SBS_DESK_APP_VERSION")
#define FileVersion GetEnv("SBS_DESK_FILE_VERSION")
#define PackageDir GetEnv("SBS_DESK_PACKAGE_DIR")
#define DistDir GetEnv("SBS_DESK_DIST_DIR")
#define IconFile GetEnv("SBS_DESK_ICON_FILE")
#define LanConfigFile GetEnv("SBS_DESK_LAN_CONFIG_FILE")

[Setup]
AppId={{B4513D43-8215-48ED-8818-7BAF20CC7D61}
AppName=SBS Desk
AppVersion={#AppVersion}
AppPublisher=SBS Desk
AppVerName=SBS Desk {#AppVersion}
DefaultDirName={localappdata}\Programs\SBS Desk
DefaultGroupName=SBS Desk
UninstallDisplayName=SBS Desk {#AppVersion}
UninstallDisplayIcon={app}\SBSDesk.exe
LicenseFile={#PackageDir}\LICENSE-AGPL-3.0.txt
SetupIconFile={#IconFile}
OutputDir={#DistDir}
OutputBaseFilename=SBSDesk-Setup-{#AppVersion}-lan-x64
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
CloseApplications=yes
CloseApplicationsFilter=SBSDesk.exe
RestartApplications=no
VersionInfoVersion={#FileVersion}
VersionInfoCompany=SBS Desk
VersionInfoDescription=SBS Desk Setup
VersionInfoOriginalFileName=SBSDesk-Setup.exe
VersionInfoProductName=SBS Desk
VersionInfoProductVersion={#FileVersion}

[Tasks]
Name: "desktopicon"; Description: "Criar atalho na area de trabalho"; GroupDescription: "Atalhos adicionais:"; Flags: unchecked

[Files]
Source: "{#PackageDir}\*"; DestDir: "{app}"; Excludes: "SBSDesk-source-*.zip"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#PackageDir}\SBSDesk-source-{#AppVersion}.zip"; DestDir: "{app}\licenses\source"; Flags: ignoreversion
; This LAN package intentionally reapplies its server settings on every install.
; It contains no device identity or password, so every computer keeps its own ID.
Source: "{#LanConfigFile}"; DestDir: "{userappdata}\SBS Desk\config"; DestName: "SBS Desk2.toml"; Flags: ignoreversion uninsneveruninstall

[Icons]
Name: "{autoprograms}\SBS Desk"; Filename: "{app}\SBSDesk.exe"; WorkingDir: "{app}"
Name: "{autodesktop}\SBS Desk"; Filename: "{app}\SBSDesk.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\SBSDesk.exe"; Description: "Iniciar SBS Desk"; WorkingDir: "{app}"; Flags: postinstall nowait skipifsilent
