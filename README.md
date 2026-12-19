# <img alt="" src="crates/gitpad/assets/logo.svg" width="40" /> Gitpad

[![Gitpad CI](https://github.com/sumdoll/gitpad/actions/workflows/gitpad-ci.yml/badge.svg?branch=main)](https://github.com/sumdoll/gitpad/actions/workflows/gitpad-ci.yml)
[![License: AGPL-3.0-only](https://img.shields.io/badge/license-AGPL--3.0--only-blue)](LICENSE-AGPL-3.0)

Gitpad is a desktop Git client for GitHub.com pull requests, reviews,
checks, and issues alongside local Git history. It extends GitComet's Git
and diff tools. Open a local clone that has a GitHub.com remote to get started.

## Track agent work

Open **Activity** beside Actions, or choose **Show Activity** in the
command palette. It collects local branch tips from the open repositories
in this window, including branches checked out in linked worktrees. It
shows up to 20 branches per clone, prioritizing checked-out branches.
Gitpad reads Git metadata and queries GitHub without fetching,
pushing or switching your checkout.

- **New** shows local or remote tip changes observed in this window since
  the first scan or **Mark seen**. Click a local commit ID to inspect it in
  History. A **Thread** link appears when a Hobotnica handoff explicitly
  associates the branch with a thread.
- **Pushed** means the local tip matched the displayed GitHub branch at
  the last check. **Out of sync** includes missing refs and different tips.
  A different tip can mean the remote is ahead, behind or divergent.
  The CI result belongs to the **GitHub commit** shown on the right.
- Use **Failed** or **Running** to triage checks. Click a check to see
  Actions for that commit. A failed run and its first failing job take
  priority when available. **Send failure to Hobotnica** prepares a draft
  with nearby log lines, the job link, the branch and the commit.
- Press **R** to refresh. Turn on **Watch in background** to keep checking
  while using other views in this window. Activity shows in-app notices
  for new failures and for checks that finish successfully or recover.
  Monitoring starts when you first open Activity. The watch option and
  seen indicators last for the current monitor session.

Activity uses local branch names to query corresponding GitHub refs.
Without a GitHub account you can still inspect local commits. The GitHub
results require access to the repositories, pull requests and checks.

## GitHub inside your repository

- **Pull requests** sit beside History. Browse open, closed, or your own
  requests, or requests waiting for your review. Choose a GitHub remote.
- **Conversation and review** bring Markdown descriptions, comments,
  and reviews into the app. In **Files changed**, click a line number
  or select lines to comment in the diff. Reply to or resolve threads,
  then submit a review as **Comment**, **Approve**, or **Request changes**.
- **Checks and merge** show individual check results with links to
  their details. The current branch's pull request and checks also
  appear in the status bar. Merge using a method the repository allows.
- **Checkout and creation** let you check out a fork's request as
  `pr/<number>` or create a request from a branch menu or the command palette.
- **Issues** support browsing, filing, commenting, closing, and reopening.
  Use **Load more** in the issue and pull request lists.
- **History** shows commit message details, author avatars, PRs and CI.
  The checked-out branch’s tracking status uses the last local fetch.
  Click it to check GitHub in Activity.

## Sign in to GitHub

```bash
gh auth login --hostname github.com
```

Gitpad takes the first available credential in this order:

1. `GH_TOKEN` from the app's environment.
2. `GITHUB_TOKEN` from the app's environment.
3. The GitHub CLI login, read through `gh auth token --hostname github.com`.
4. The token returned in the password field by Git's HTTPS credential
   helper for `github.com`.

Open **Settings → GitHub** to see the account and credential source.
Use **Check again** after updating a stored login. If you set an environment
variable, relaunch from a session that exports it. Credentials stay in memory.

For a classic personal access token, use `public_repo` for public
repositories or `repo` for private repository access. If you supply a
fine-grained token, select the repositories it should access and grant the
permissions your actions require. Pull Requests and Issues read access
cover browsing. Review and issue updates need write access, and merging
requires Contents write access. Organization approval or SSO authorization
may also be required. [GitHub's token permission reference](https://docs.github.com/en/rest/authentication/permissions-required-for-fine-grained-personal-access-tokens)

## Build on Arch Linux or EndeavourOS

Install the native build tools and the Wayland and X11 libraries:

```bash
sudo pacman -S --needed base-devel clang mold pkgconf git jq \
  fontconfig freetype2 libxcb libxkbcommon libxkbcommon-x11 wayland \
  libglvnd vulkan-icd-loader
```

Use the Vulkan driver for your GPU and install `github-cli` for `gh auth login`.
Install [Rust with rustup](https://rustup.rs/). The checkout pins Rust 1.100.

```bash
git clone --branch gitpad https://github.com/sumdoll/gitpad.git
cd Gitpad
cargo build --locked --profile release-local -p gitpad
```

### Install for your user on Hyprland

From the checkout, install the binary and open a repository from your
Hyprland session:

```bash
scripts/install-gitpad-linux.sh
scripts/install-gitpad-linux.sh --check
"$HOME/.local/bin/gitpad" /path/to/repository
```

The [Linux installer](scripts/install-gitpad-linux.sh) adds the desktop
entry and icons. Search for **Gitpad** in your application launcher.
The native Wayland window uses the `gitpad` app ID for Hyprland rules.
For a system package on Arch or EndeavourOS, run `makepkg -si` in the
directory containing the [source PKGBUILD](packaging/gitpad/PKGBUILD).

On Caelestia, run [`scripts/caelestia-sync-theme.py`](scripts/caelestia-sync-theme.py)
and choose **Caelestia** in **Settings → Appearance**. Use `--watch` to
follow scheme changes, or run the script from Caelestia's `theme.postHook`.

<details>
<summary>Debian and Ubuntu</summary>

Install `build-essential clang git jq pkg-config libfontconfig1-dev
libfreetype6-dev libxcb1-dev libxkbcommon-dev libxkbcommon-x11-dev` with
`apt`. Install mold from your distribution or run
`python3 scripts/install-mold.py --bin-dir "$HOME/.local/bin"` from the
checkout and put that directory on your `PATH`. Use the Linux build and
user installation commands above.

</details>

<details>
<summary>Fedora</summary>

Install `clang gcc gcc-c++ make git jq mold pkgconf-pkg-config
fontconfig-devel freetype-devel libxcb-devel libxkbcommon-devel
libxkbcommon-x11-devel` with `dnf`, then use the Linux build and install commands.

</details>

<details>
<summary>macOS</summary>

Install the Xcode command-line tools with `xcode-select --install` and
use rustup for Rust 1.100. The workspace targets macOS 15.0 or later.
Run `cargo build --locked --profile release-local -p gitpad` and
launch `./target/release-local/gitpad` from the checkout.

</details>

<details>
<summary>Windows</summary>

Install Git and Visual Studio 2022 Build Tools with **Desktop development
with C++** and a Windows SDK. Use Rust 1.100 with the MSVC toolchain.
Run `cargo build --locked --profile release-local -p gitpad`, then
launch `.\target\release-local\gitpad.exe` in PowerShell.

</details>

## Command line and crash reports

```bash
gitpad /path/to/repository
gitpad --version
gitpad --help
gitpad setup --dry-run
```

Put the binary on your `PATH` to use these commands. The default path is the
current directory. `difftool` and `mergetool` open focused file views.
`setup` configures Git and `uninstall` removes those Git settings.

Linux crash reports live in `~/.local/state/gitpad/crashes/` by
default, or in `$XDG_STATE_HOME/gitpad/crashes/` if set. On macOS,
look in `~/Library/Logs/gitpad/crashes/`. On Windows, look in
`%LOCALAPPDATA%\gitpad\crashes\`. Review reports for private data
before attaching them to an [issue](https://github.com/sumdoll/gitpad/issues/new/choose).
Send security reports through the [private channel](SECURITY.md).

## GitComet features

- [Indexed history](docs/indexed-history-performance.md) and [keyboard shortcuts](docs/shortcuts.md)
- [Difftastic structural diffs](docs/difftastic.md) and [Markdown previews](docs/markdown-previews.md)
- [Git LFS](docs/git-lfs.md), [git-annex](docs/git-annex.md), and [bare repositories](docs/bare-repositories.md)
- [Commit signature review](docs/commit-signature-review.md) and custom themes:
  Custom themes are loaded from JSON bundle files in your per-user themes directory
  that Gitpad creates on startup; see [THEMES.md](docs/themes.md).

## Contributing and syncing upstream

Send fork changes to `gitpad`. The local `dev` mirrors `upstream/dev`.
Add the upstream remote once, then sync from the fork branch:

```bash
git remote add upstream https://github.com/Auto-Explore/GitComet.git
git switch gitpad
git fetch upstream && git merge upstream/dev
```

If the merge conflicts in `README.md`, keep the Gitpad front page
and integrate relevant upstream documentation changes. See the
[contributor guide](CONTRIBUTING.md), [agent guide](AGENTS.md), and
[fork architecture](docs/gitpad-architecture.md).

## Attribution and license

Gitpad is an independent fork of GitComet by AutoExplore Oy.
AutoExplore Oy has no affiliation with this fork. Upstream lives at
[Auto-Explore/GitComet](https://github.com/Auto-Explore/GitComet).
Gitpad is licensed under [AGPL-3.0-only](LICENSE-AGPL-3.0).
[NOTICE](NOTICE) records attribution and changes to inherited code.
