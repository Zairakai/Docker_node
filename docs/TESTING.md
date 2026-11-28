# Testing Documentation

This document explains the tests of the Node.js image project and how to run them.

## Test Structure

The tests are BATS suites, run with `make bats` (or `bats tests/`):

- **Unit tests** (`tests/unit/`)
  - `01-docker-scripts.bats`: the scripts (`entrypoint.sh`, `healthcheck*.sh`, `dev-setup.sh`, `validate-config.sh`)
  - `02-config-files.bats`: the `config/` folders, `npm.conf`, the JSON files and the Dockerfile stages
- **Helpers** (`tests/helpers/common.bash`) - shared setup and assertions

There is no `tests/integration/` folder: `make bats-integration` reports it and runs nothing.

## Running Tests

<details>
<summary>BATS tests</summary>

```bash
# Run all BATS tests
make bats

# Unit tests only
make bats-unit

# One file directly
bats tests/unit/02-config-files.bats
```

</details>

<details>
<summary>Project validation</summary>

```bash
# Linting: Markdown, ShellCheck and Hadolint
make quality

# Configuration files and scripts
make validate

# Validation and quality checks
make validate-all

# Validation, quality checks and tests
make ci-local
```

`make help` lists every target.

</details>

## Test Categories Explained

<details>
<summary>Configuration tests (`02-config-files.bats`)</summary>

Validates:

- `config/prod/`, `config/dev/` and `config/test/` exist
- `config/prod/npm.conf` exists, enables `strict-ssl` and sets production mode
- Each `node.*.json` exists, is valid JSON and has the right `environment`
- The Dockerfile defines the `base`, `prod`, `dev` and `test` stages, builds on Node.js 24 and copies the flat `config/prod/` paths

</details>

<details>
<summary>Script tests (`01-docker-scripts.bats`)</summary>

Validates:

- `entrypoint.sh` and `healthcheck.sh` exist, are executable, have a bash shebang and strict error handling
- `dev-setup.sh`, `healthcheck-dev.sh`, `healthcheck-test.sh` and `validate-config.sh` exist and are executable

</details>

## Testing Workflow

<details>
<summary>Before commit</summary>

```bash
make quality
make bats
```

</details>

<details>
<summary>After major changes</summary>

```bash
make ci-local
```

</details>

<details>
<summary>Before tagging a release</summary>

The tag pipeline builds the three targets, scans them and promotes them. To check the build locally first:

```bash
docker build --target prod -t zairakai/node:local .
docker build --target dev -t zairakai/node:local-dev .
docker build --target test -t zairakai/node:local-test .
```

</details>

## Test Troubleshooting

<details>
<summary>BATS failures</summary>

1. **Permission issues**: make the scripts executable

   ```bash
   chmod +x scripts/*.sh
   ```

2. **Missing dependencies**: install the BATS framework

   ```bash
   make install-bats
   ```

3. **Helper issues**: check that `tests/helpers/common.bash` exists

</details>

## Test Coverage

### What's Tested

- **Configuration**: the JSON files and `npm.conf`
- **Docker structure**: the stages and the files they copy (names and paths only)
- **Script quality**: shebang, error handling, ShellCheck

### What's Not Tested (By Design)

- **Application logic**: this is an image project, not an application
- **Running images**: the tests read the files; they do not start a container

## Continuous Integration

The GitLab CI pipeline has these stages: `security`, `validate`, `test`, `build`, `scan`, `promote` and `release`.

- **security**: secret detection and the check of the tag
- **validate**: Dockerfile (Hadolint), versions, Markdown and ShellCheck
- **test**: `test:bats`, all BATS tests
- **build**: the three targets (`build:prod`, `build:dev`, `build:test`)
- **scan**, **promote**, **release**: vulnerability scan, publication and GitLab release

## Adding New Tests

1. Create a `.bats` file in `tests/unit/`
2. Load the common helpers: `load "../helpers/common"`
3. Use descriptive test names
4. Follow the existing patterns
