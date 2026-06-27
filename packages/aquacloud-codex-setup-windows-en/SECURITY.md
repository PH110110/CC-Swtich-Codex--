# Security Notes

The setup window runs locally.

The AquaCloud API key is used only for:

- `GET https://apibeta.aquacloud.io/v1/models`
- Building the local `ccswitch://v1/import` provider import request after the user clicks `Import disabled supplier`
- Copying to the local clipboard when the user clicks `Copy API key`

The key is passed to CC Switch through its local deep-link import flow so CC Switch can save the provider record. The package does not store the key in its own files and does not write it to logs.

Forbidden release patterns:

- Any import link that auto-enables a provider.
- Automatic protocol handler registration.
- Registry writes for URL handling.
- Direct CC Switch database writes.
- System proxy changes.
- Global environment variable changes.
- Preset provider selection for `OpenAI Official`.

If a key is accidentally shared, rotate it in the AquaCloud dashboard.
