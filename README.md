# Project Utanium

**BrainKernel OS** (a browser desktop in one HTML file) in Electron, so its browser is real Chromium.

## Install (amd64)

Supported: every Ubuntu LTS from 24.04 (Noble) on, 26.04 (Resolute) included, plus Linux Mint 22 and
Debian 12/13. GitHub Actions builds each release and test-installs it on Ubuntu 24.04 and 26.04
before publishing it.

### APT repository

When repository publishing is configured, install the published keyring and add the Utanium source:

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

### Install a .deb directly

```sh
gh release download --repo kool-os/project-utanium --pattern '*.deb'
sudo apt install ./utanium_*_amd64.deb
utanium
```

No `gh`? Download the `.deb` from the Releases page instead.

## Build it yourself

Needs Node 22.12+ and dpkg-deb.

```sh
git clone https://github.com/kool-os/project-utanium.git
cd project-utanium
npm install --save-dev electron
bash packaging/build-deb.sh
sudo apt install ./build/utanium_*_amd64.deb
```

CPU without AVX (Celeron J4005)? If npm install dies with "Illegal instruction", use
`npm install --save-dev --ignore-scripts electron`, then download the Electron zip for your version
from github.com/electron/electron/releases into `node_modules/electron/dist` and run
`echo -n electron > node_modules/electron/path.txt`.

## Releases

Bump the version in `package.json` and push to `main`. Add new Ubuntu LTS versions to the test loop in
`.github/workflows/release.yml`. The release workflow verifies package installation and the Electron
executable without trying to launch a graphical app in a headless container. It also publishes the
signed `stable` APT repository to GitHub Pages when `APT_GPG_PRIVATE_KEY` is configured.
