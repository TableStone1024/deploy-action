# Deploy to Tablestone

Deploy a folder to your [Tablestone](https://tablestone.fluxionlabs.org) site from GitHub Actions.

- Files in `fn/` become [functions](https://tablestone.fluxionlabs.org/docs/#functions); everything else is your website.
- Only files that changed are sent, straight to your site.
- Each run shows up on your dashboard under **Functions & API → Recent deploys**, with the commit and who pushed it.
- A deploy can be rolled back from that list (or with `tablestone rollback`): your site keeps what its last 5 deploys replaced.
- Pull requests can get their own [preview address](#a-preview-address-for-every-pull-request).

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
| `preview` | (none) | A preview name such as `pr-12`. The folder goes to that preview's own address; the live site's files are not touched. |
| `delete-preview` | `false` | `true` deletes the preview named in `preview` instead of deploying. |
| `cli-version` | newest | Pin a `tablestone-cli` version, for example `1.2.0`. Previews and rollback need 1.2.0 or newer. |

| Output | What it holds |
|---|---|
| `url` | The address the folder was deployed to. For a preview, the preview's address. |

### Deploy a subfolder and remove what's gone

```yaml
      - uses: TableStone1024/deploy-action@v1
        with:
          api-key: ${{ secrets.TABLESTONE_API_KEY }}
          directory: site
          prune: "true"
```

### A preview address for every pull request

```yaml
name: preview
on:
  pull_request:
    types: [opened, synchronize, reopened, closed]
jobs:
  preview:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - id: preview
        uses: TableStone1024/deploy-action@v1
        with:
          api-key: ${{ secrets.TABLESTONE_API_KEY }}
          preview: pr-${{ github.event.number }}
          delete-preview: ${{ github.event.action == 'closed' }}
```

Every push to the pull request updates `https://<your-site>--pr-<number>-site.fluxionlabs.org`, and the address is
in the run's summary and in the `url` output. Closing or merging the pull request deletes the preview.

What a preview is, and is not:

- It holds the **website files** of the folder, in a folder of its own on your site. Your live site's files are never touched.
- It calls your **live functions and databases**: `/fn/...` on the preview address runs the functions that are deployed
  now, and files in `fn/` are not sent. Test function changes another way.
- PHP pages run, but the preview is not at the root of your hosting folder, so a page that includes files by a path
  from the site root can behave differently.
- Anyone with the address can open it. Search engines are told not to index it.
- Limits: 5 previews per organization, 50 MB each, 20 MB per file, names of up to 20 characters (`a-z`, `0-9`, single dashes).
  A preview that is not deployed to for 7 days is removed. A new preview's address can take a minute to start answering.

Secrets are not passed to pull requests from forks, so this works for branches in your own repository.

### Only list what a pull request would change

```yaml
on: pull_request
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: TableStone1024/deploy-action@v1
        with:
          api-key: ${{ secrets.TABLESTONE_API_KEY }}
          dry-run: "true"
```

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
TABLESTONE_API_KEY=... tablestone deploy . --preview pr-12
TABLESTONE_API_KEY=... tablestone rollback
```

## Undo a deploy

`tablestone rollback` (or **Roll back** next to the deploy on your dashboard) puts your website files and functions
back to how they were before the last deploy. `tablestone rollback --list` shows the deploys your site can still undo
(the last 5; a deploy that replaced more than 40 MB of files can't be undone). Databases, stored files and secrets
are not part of a deploy and are not changed.

## License

MIT
