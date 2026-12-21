# Deploy to Tablestone

Deploy a folder to your [Tablestone](https://tablestone.fluxionlabs.org) site from GitHub Actions.

- Files in `fn/` become [functions](https://tablestone.fluxionlabs.org/docs/#functions); everything else is your website.
- Only files that changed are sent, straight to your site.
- Each run shows up on your dashboard under **Functions & API → Recent deploys**, with the commit and who pushed it.

## Use it

1. On your Tablestone dashboard, open the menu and create an **API key**.
2. In your repository, go to **Settings → Secrets and variables → Actions** and add the key as `TABLESTONE_API_KEY`.
3. Add this file as `.github/workflows/deploy.yml`:

```yaml
name: deploy
on:
  push:
    branches: [main]
jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: TableStone1024/deploy-action@v1
        with:
          api-key: ${{ secrets.TABLESTONE_API_KEY }}
```

Push to `main` and your site updates.

## Options

| Input | Default | What it does |
|---|---|---|
| `api-key` | (required) | Your Tablestone API key. Keep it in a secret. |
| `directory` | `.` | The folder to deploy, for example `site`. |
| `prune` | `false` | `true` also deletes files and functions on the site that are not in the folder. |
| `dry-run` | `false` | `true` lists what would change and changes nothing. |
| `cli-version` | newest | Pin a `tablestone-cli` version, for example `1.1.0`. |

| Output | What it holds |
|---|---|
| `url` | The address the folder was deployed to. |

### Deploy a subfolder and remove what's gone

```yaml
      - uses: TableStone1024/deploy-action@v1
        with:
          api-key: ${{ secrets.TABLESTONE_API_KEY }}
          directory: site
          prune: "true"
```

### Preview a pull request without changing the site

```yaml
on: pull_request
jobs:
  preview:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: TableStone1024/deploy-action@v1
        with:
          api-key: ${{ secrets.TABLESTONE_API_KEY }}
          dry-run: "true"
```

Secrets are not passed to pull requests from forks, so this works for branches in your own repository.

## What is skipped

`.git`, `.github`, `node_modules`, `.env*` and editor folders are never uploaded. Add a `.tablestoneignore`
file (one pattern per line, like `.gitignore`) to skip more.

## How it works

The action installs the open `tablestone-cli` Python package into its own virtual environment and runs
`tablestone deploy`. The runner needs Python 3.9 or newer, which GitHub's hosted runners have. A function with
a syntax error is reported and the step fails; the previous version of that function keeps running.

You can run the same thing anywhere:

```sh
pip install --index-url https://tablestone.fluxionlabs.org/simple/ tablestone-cli
TABLESTONE_API_KEY=... tablestone deploy .
```

## License

MIT
