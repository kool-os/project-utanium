# Project Utanium

**BrainKernel OS** (a browser desktop in one HTML file) in Electron, so its browser is real Chromium.

## Install (amd64)

Supported: every Ubuntu LTS from 24.04 (Noble) on, 26.04 (Resolute) included, plus Linux Mint 22 and
Debian 12/13. GitHub Actions builds each release and test-installs it on Ubuntu 24.04 and 26.04
before publishing it.

    gh release download --repo kool-os/project-utanium --pattern '*.deb'
    sudo apt install ./utanium_*_amd64.deb
    utanium

No gh? Grab the .deb from the Releases page instead.

## Build it yourself

Needs Node 22.12+ and dpkg-deb.

    git clone https://github.com/kool-os/project-utanium.git && cd project-utanium
    npm install --save-dev electron
    bash packaging/build-deb.sh
    sudo apt install ./build/utanium_*_amd64.deb

CPU without AVX (Celeron J4005)? If npm install dies with "Illegal instruction", use
"npm install --save-dev --ignore-scripts electron", then download the Electron zip for your version
from github.com/electron/electron/releases into node_modules/electron/dist and run
"echo -n electron > node_modules/electron/path.txt".

## Releases

Bump version in package.json and push to main. Add new Ubuntu LTS versions to the test loop in
.github/workflows/release.yml. A signed APT repo is planned.
