# Project Utanium

**BrainKernel OS** (a browser desktop in one HTML file) in Electron, so its browser is real Chromium.

## Install (x86_64)

Supported on x86_64: Ubuntu 24.04 and newer, Debian 12/13, Linux Mint 22 and 27 (including XFCE), and
Fedora. The Mint 27 package check uses its Ubuntu 26.04 base. GitHub Actions builds a `.deb` and an
`.rpm` for each release and checks installation on Ubuntu, Debian, and Fedora.

### APT repository

On Ubuntu, Debian, and Linux Mint, install the published keyring and add the Utanium source:

```sh
curl -fsSL https://kool-os.github.io/project-utanium/utanium-archive-keyring.gpg \
  | sudo tee /usr/share/keyrings/utanium-archive-keyring.gpg >/dev/null

echo 'deb [arch=amd64 signed-by=/usr/share/keyrings/utanium-archive-keyring.gpg] https://kool-os.github.io/project-utanium stable main' \
  | sudo tee /etc/apt/sources.list.d/utanium.list

sudo apt update
sudo apt install utanium
```

Run the application with `utanium`.

To enable publishing, add the armored private signing key as the repository Actions secret
`APT_GPG_PRIVATE_KEY`. If it has a passphrase, also add `APT_GPG_PASSPHRASE`. In repository settings,
open **Pages** and select **GitHub Actions** as the deployment source. The release workflow builds and
signs `dists/stable/Release`, `InRelease`, and `Release.gpg`, and exports `utanium-archive-keyring.gpg`.
Publishing is skipped until a private-key secret is configured. Never commit or expose the private key.

### Fedora (DNF)

Add the repository and install Utanium:

```sh
sudo curl -fsSL https://kool-os.github.io/project-utanium/utanium.repo \
  -o /etc/yum.repos.d/utanium.repo
sudo dnf install utanium
```

DNF verifies the signed repository metadata and may ask to import the Utanium signing key the first time.

### Install a package directly

```sh
gh release download --repo kool-os/project-utanium --pattern '*.deb'
sudo apt install ./utanium_*_amd64.deb
utanium
```

On Fedora, download the `.rpm` asset from the Releases page and install it with `sudo dnf install ./utanium-*.rpm`.

No `gh`? Download the `.deb` or `.rpm` from the Releases page instead.

## Build it yourself

Needs Node 22.12+ and `dpkg-deb` for the Debian package. Build the RPM on Fedora with `rpm-build` installed.

```sh
git clone https://github.com/kool-os/project-utanium.git
cd project-utanium
npm install --save-dev electron
bash packaging/build-deb.sh
```

On Fedora, build the RPM with:

```sh
sudo dnf install rpm-build
bash packaging/build-rpm.sh
```

The RPM is written to `build/rpm/x86_64/`.

CPU without AVX (Celeron J4005)? If npm install dies with "Illegal instruction", use
`npm install --save-dev --ignore-scripts electron`, then download the Electron zip for your version
from github.com/electron/electron/releases into `node_modules/electron/dist` and run
`echo -n electron > node_modules/electron/path.txt`.

## Releases

Bump the version in `package.json` and push to `main`. The release workflow verifies package
installation on supported Ubuntu, Debian, and Fedora versions, publishes `.deb` and `.rpm` assets,
and publishes signed APT and DNF repositories to GitHub Pages when `APT_GPG_PRIVATE_KEY` is configured.
