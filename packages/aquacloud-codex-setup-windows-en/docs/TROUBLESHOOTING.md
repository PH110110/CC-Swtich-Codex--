# Troubleshooting

## AquaCloud connection fails

Check that:

- The API key is complete.
- The key belongs to the AquaCloud account you want to use.
- The network can reach `https://apibeta.aquacloud.io/v1/models`.
- The account has access to the OpenAI-compatible endpoint.

## CC Switch import opens

Confirm only if the preview says:

- App: Codex
- Provider: AquaCloud
- Endpoint: `https://apibeta.aquacloud.io/v1`

Cancel if it says `OpenAI Official`.

## Codex did not switch

That is expected. The import uses `enabled=false`.

Open CC Switch and manually enable the AquaCloud supplier when you are ready to switch Codex.

## Double-clicking the CMD file does nothing

First try `AquaCloud-Codex-Setup.bat` from the same extracted folder.

If the `.bat` launcher works but `.cmd` does not, the Windows `.cmd` file association may be broken. A known bad state is:

```cmd
assoc .cmd
```

returning:

```text
.cmd=camdfile
```

The normal value is:

```text
.cmd=cmdfile
```

An administrator can restore it with:

```cmd
assoc .cmd=cmdfile
```

## Codex still uses OpenAI

Make sure you enabled the imported AquaCloud supplier in CC Switch. Do not select `OpenAI Official`.

## Did the setup tool write Codex config?

No. The setup tool does not edit `.codex/config.toml`. It asks CC Switch to create a disabled supplier record. CC Switch writes live Codex configuration only when you manually enable a supplier inside CC Switch.

## Should I import SQL?

No. SQL import is a full CC Switch database restore path and may overwrite existing settings.
