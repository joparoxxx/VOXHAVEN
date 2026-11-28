---
name: asset-validation
description: Validate assets and integrate without breaking gameplay.
---

# asset-validation

Check GLB structure, finite transforms, bounds, UVs, material references, texture sizes and stable IDs. Verify registry references, collision and job interactions. Run repository checks and Android build where available. Record licensing, source, generator version and known limitations. Never overwrite existing IDs without migration.

## Completion gate

Report changed paths, actual checks executed, failures and remaining work. Do not modify main or unrelated gameplay systems.
