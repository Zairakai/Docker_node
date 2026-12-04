# Configuration Documentation

This document explains the configuration files of the Node.js image.

## Configuration Structure

<details>
<summary>Production (`config/prod/`)</summary>

- **`node.prod.json`** - Node.js options and flags, memory and CPU limits, TLS and headers, logging, health check
- **`npm.conf`** - npm settings for production (strict SSL, `production=true`, retries, `loglevel=warn`)

</details>

<details>
<summary>Development (`config/dev/`)</summary>

- **`node.dev.json`** - Same structure as production, plus the `development` section (hot reload, debugging). The inspector is not started by default: run `node --inspect=0.0.0.0:9229` when you need it (port `9229` is exposed)

</details>

<details>
<summary>Test (`config/test/`)</summary>

- **`node.test.json`** - Same structure as production, plus the `testing` section (frameworks, coverage, reporting, timeouts)

</details>

## Environment Differences

| Setting | Production | Development | Test |
| ------- | ---------- | ----------- | ---- |
| `environment` | `production` | `development` | `test` |
| `max-old-space-size` | 512 | 1024 | 2048 |
| Max workers | 2 | 4 | 8 |
| Inspector | off | off (start it with `--inspect`) | off |
| `--experimental-vm-modules` | no | no | yes |
| `expose-gc` | no | no | yes |
| `security.headers` | yes | no | no |

## How the Files Are Used

<details>
<summary>In the image</summary>

Each stage of the Dockerfile copies its own JSON file to
`/usr/local/etc/node-config.json`. The `prod` stage also copies `npm.conf` to
`/etc/npmrc`. The health checks of the `dev` and `test` stages read the JSON
file and check its `environment` field.

</details>

<details>
<summary>Customizing</summary>

Mount your own file over the one of the image:

```yaml
volumes:
  - ./my-node-config.json:/usr/local/etc/node-config.json:ro
```

Environment variables of the stage (`NODE_ENV`, `NODE_OPTIONS`,
`NPM_CONFIG_*`) are set in the Dockerfile and can be overridden at run time.

</details>

## Configuration Validation

```bash
# Validate the configuration files and the scripts
make validate

# Validation, quality checks and tests
make ci-local
```
