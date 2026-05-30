; Inno Setup Configuration for RubyDiver 💎

[Setup]
AppName=RubyDiver
AppVersion=1.0.0
AppPublisher=FC Projects
DefaultDirName={autopf}\RubyDiver
DefaultGroupName=RubyDiver
OutputDir={#MyOutputDir}
OutputBaseFilename=RubyDiverSetup
Compression=lzma
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\RubyDiver.exe

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#MyAppDir}\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs

[Icons]
Name: "{group}\RubyDiver"; Filename: "{app}\RubyDiver.exe"
Name: "{group}\{cm:UninstallProgram,RubyDiver}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\RubyDiver"; Filename: "{app}\RubyDiver.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\RubyDiver.exe"; Description: "{cm:LaunchProgram,RubyDiver}"; Flags: nowait postinstall skipifsilent
