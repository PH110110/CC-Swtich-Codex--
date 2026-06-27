# AquaCloud Codex Setup for CC Switch

This package imports AquaCloud as a disabled Codex supplier in CC Switch.

It does not include CC Switch. Install CC Switch from the official source first.

## Prerequisites

Install and open CC Switch once before using this package.

- Official website: https://ccswitch.io/en/
- GitHub Releases: https://github.com/farion1231/cc-switch/releases

For Windows, use the latest release and choose one of these files:

- `CC-Switch-v{version}-Windows.msi` for the installer version, recommended.
- `CC-Switch-v{version}-Windows-Portable.zip` for the portable version.

After installation, launch CC Switch once and confirm that it opens normally. This makes sure Windows knows how to handle the `ccswitch://` import link used by this package.

## Three-Step Flow

1. Extract the full ZIP package to a normal folder, then double-click `AquaCloud-Codex-Setup.cmd`, paste your AquaCloud API key, and verify the connection. If `.cmd` does not respond on this Windows computer, use `AquaCloud-Codex-Setup.bat` instead.
2. Click `Import disabled supplier`.
3. In CC Switch, confirm the Codex provider import for `AquaCloud`, then enable it manually when you are ready to switch Codex.

The imported supplier is created with `enabled=false`, so the package must not automatically switch Codex or overwrite the live Codex config.

## What The Import Does

`Import disabled supplier`:

- Creates a local backup snapshot first.
- Opens CC Switch's official provider import confirmation.
- Imports a Codex provider named `AquaCloud`.
- Uses Base URL `https://apibeta.aquacloud.io/v1`.
- Passes the API key you entered to CC Switch for the provider record.
- Sets `enabled=false`.

CC Switch stores the provider only after you confirm the import. The supplier becomes active only after you manually enable it in CC Switch.

## Safety

This package does not:

- Register or repair the `ccswitch://` protocol.
- Import SQL files.
- Write CC Switch databases directly.
- Write Codex configuration files directly.
- Change system proxy settings.
- Change global environment variables.
- Select `OpenAI Official`.
- Auto-enable the AquaCloud provider.

Before import, it creates a local backup snapshot under `%LOCALAPPDATA%\AquaCloud\CodexSetup\backups`.

## Restore

If a setup attempt goes wrong, reopen the setup window and click `Restore previous backup`.

## Troubleshooting

If clicking `Import disabled supplier` does not open CC Switch, confirm that CC Switch is installed and has been launched successfully at least once.

If Windows says the AquaCloud setup script was not found, you probably opened `AquaCloud-Codex-Setup.cmd` directly from inside the ZIP preview. Extract the full ZIP package first, then run the `.cmd` file from the extracted folder.

If double-clicking `AquaCloud-Codex-Setup.cmd` does nothing, that Windows computer may have a broken `.cmd` file association. Try `AquaCloud-Codex-Setup.bat` from the same extracted folder. If needed, an administrator can restore the association with `assoc .cmd=cmdfile`.
