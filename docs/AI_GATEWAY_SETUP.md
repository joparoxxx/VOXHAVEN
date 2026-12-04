# Optional online AI — secure provider configuration

Status: configuration specification only; no gateway deployed, provider credentials configured, API requests executed or game integration implemented. The approved offline gameplay roadmap remains authoritative. Online AI must never become a dependency of the local simulation. An explicit optional-online policy update is required before runtime integration.

## Owner-funded access

Players do not supply API keys, purchase AI tokens, use a player-facing credit system or pay a subscription for AI features. The developer funds provider usage. Apply invisible anti-abuse throttles and global budget controls on the backend; if a provider or budget is unavailable, use permitted fallback providers or local AI. Advanced online functions may temporarily become unavailable. Do not promise unlimited requests.

## Server-side configuration contract

| Secret name | Purpose |
| --- | --- |
| GEMINI_API_KEY | Gemini provider, proposed primary |
| OPENROUTER_API_KEY | OpenRouter provider, proposed alternative |
| OPENROUTER_FALLBACK_KEY | Optional second OpenRouter credential for authorized failover |
| OPENAI_API_KEY | OpenAI provider, proposed complex planning |

All values must be newly issued replacements; rotate/revoke the previously shared credentials. Never copy credential values into source, commits, issues, build logs, Android resources, APKs, save data or model prompts. Never use multiple keys to circumvent provider limits. Select providers and models according to their applicable limits, policies and actual cost.

## Configuration procedure

1. Revoke exposed keys in the relevant provider dashboards, check usage/billing and generate replacements with the least privileges and budget restrictions available.
2. Choose the backend hosting provider. A Cloudflare Worker is one option, not mandatory. Keep all four secrets in the backend's secret manager. Do not put them in the client or a client-visible environment variable.
3. If a future CI deployment needs secrets, configure repository Actions secrets through Settings > Secrets and variables > Actions. GitHub Actions secrets alone do not supply runtime credentials to a deployed gateway. Bind them securely to the chosen host at deployment. Do not pass secrets into Godot export steps.
4. Authenticate game requests; enforce server-side per-session/per-install abuse throttles, concurrency limits, input/output limits, timeout and a global cost cap. Use atomic counters where needed. No unauthenticated public proxy, arbitrary provider URL, or unrestricted model selection.
5. Keep the client unaware of provider credentials. Return validated, typed responses; use allowlisted actions and local game rules. Do not send unnecessary player identifiers or full save files. Keep requests event-driven and cached where safe.
6. Verify offline fallback, provider outage, quota exhaustion, authentication, duplicate requests, budget enforcement, redacted logs and APK/source secret scanning with synthetic credentials before deploying. Test actual credentials only after rotation and secure provisioning.

Optional Cloudflare commands, only after an authorized Worker exists (interactive input; never inline the key):

```bash
npx wrangler secret put GEMINI_API_KEY
npx wrangler secret put OPENROUTER_API_KEY
npx wrangler secret put OPENROUTER_FALLBACK_KEY
npx wrangler secret put OPENAI_API_KEY
```

## Implementation boundaries

Local AI remains responsible for navigation, jobs, reservations, resource accounting, persistence and event consequences. Optional cloud AI may interpret player commands, propose strategies or generate narrative content. The local engine validates supported commands; unsupported functions remain pending. No per-colonist/per-frame cloud calls. No runtime code or new online gameplay is authorized by this configuration document alone.

Provisioning status: NOT RUN. Deployment: NOT RUN. Provider API tests: NOT RUN. No secret values are stored in this document.
