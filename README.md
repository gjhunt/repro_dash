<div align="center">

# Reproducibility Dashboard

**A complete, version-pinned data-analysis workspace in one container.**

[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
[![Docker Hub](https://img.shields.io/badge/Docker%20Hub-gjhunt%2Frepro__dash-2496ED?logo=docker&logoColor=white)](https://hub.docker.com/r/gjhunt/repro_dash)
![Ubuntu 26.04](https://img.shields.io/badge/Ubuntu-26.04-E95420?logo=ubuntu&logoColor=white)
![R 4.6](https://img.shields.io/badge/R-4.6-276DC3?logo=r&logoColor=white)
![Python 3.14](https://img.shields.io/badge/Python-3.14-3776AB?logo=python&logoColor=white)
![amd64](https://img.shields.io/badge/platform-amd64-lightgrey)

</div>

This repository is for our container image that gives you a complete data-analysis workspace in your web browser: JupyterLab, RStudio and a Linux desktop, all behind one dashboard page.

Nothing to install on your machine except Podman or Docker.

<!-- TODO: add a screenshot of the dashboard (docs/dashboard.png) and,
     optionally, a short GIF of opening RStudio (docs/demo.gif). -->
<!--- ![The dashboard, with links to JupyterLab, RStudio and the virtual desktop](docs/dashboard.png) -->

## Quickstart

1. Start the container with `podman` (or with `docker`). The image comes from
   [Docker Hub](https://hub.docker.com/r/gjhunt/repro_dash) and downloads on first run:

   ```bash
   podman run --rm -it -p 127.0.0.1:8080:8080 -e HOST_PORT=8080 \
       docker.io/gjhunt/repro_dash:26.04
   ```

2. Open <http://localhost:8080> in your browser.
3. Click JupyterLab, RStudio or Virtual Desktop. Each asks for a password,
   which the terminal printed when the container started (RStudio's user name
   is `repro`).

When you're done, type `exit` in the terminal. The container stops and is
removed. Copy out anything you want to keep first, or work in a mounted folder
(see [Startup options](#options)).

> NOTE:
> The image is for x86_64 (amd64) machines. There is no ARM (e.g. Apple Silicon) image yet.

## Logging in

Each start makes new random credentials and prints them in the terminal:

- **RStudio:** user `repro` and a random password
- **Jupyter:** a random token, entered on the Jupyter login page
- **Virtual desktop:** an 8-character password (VNC only uses 8)

They change every time the container starts. 

> WARNING:
> **Running without passwords.** With `USE_PASS=false` there is no Jupyter token,
> no desktop password, and the RStudio password is the username. Jupyter's
> cross-site protection is also off, so any web page open in your browser could
> run code in the container. **We do not recommend doing this.**

## Working in the container

- Your home is `/home/repro`. There is an empty `analysis` folder there to work
  in.
- Run `jenv` in the container shell to activate the Python environment that
  Jupyter uses (it has `jupyter` and `jupytext`).
- Copy results out of a running container with, for example, 
  `podman cp myproject:/home/repro/analysis ./analysis`.

## What's inside

| Tool | Path | What it is |
|---|---|---|
| JupyterLab | `/jupyter/` | Python 3.14 notebooks, plus an R kernel (IRkernel) |
| RStudio Server | `/rstudio/` | R 4.6 in the browser |
| Virtual desktop | `/novnc/` | An XFCE Linux desktop (with Firefox) through noVNC |

**Also inside:** Quarto, Pandoc, R Markdown, TeX Live (with XeLaTeX), git, emacs,
and the build tools needed to install most R and Python packages from source.

<a id="options"></a>

## ⚙️ (Advanced) Container startup options

Add any of these to the `run` command.

| Option | Example | What it does |
|---|---|---|
| `-p` | `-p 127.0.0.1:9000:8080` | Serve the dashboard on host port 9000. The dashboard is always on 8080 inside the container. Keep `127.0.0.1:` so only your own machine can reach it |
| `HOST_PORT` | `-e HOST_PORT=9000` | Tell the container which host port you picked, so the welcome message shows the right link |
| Folder | `-v ~/my-analysis:/home/repro/work` | Make a host folder available in the container. Any path inside works. For the `-root` image, use one under `/root` |
| `--userns=keep-id` | `--userns=keep-id` | Rootless Podman only. Keeps files you create in a mounted folder owned by you on the host |
| `USE_PASS` | `-e USE_PASS=false` | Passwords are on by default. Only `false`, `0`, `no` or `off` turn them off. See the warning under Logging in |
| `USE_HTTPS` | `-e USE_HTTPS=true` | Serve the dashboard over HTTPS with a self-signed certificate made at each start |
| `HOST_UID`, `HOST_GID` | `-e HOST_UID=$(id -u) -e HOST_GID=$(id -g)` | Change the container user's UID/GID to yours, so files written to a mounted folder belong to you. Useful with Docker or rootful Podman. You are asked to confirm at startup |
| Name | `--name myproject` | Name the container, for `podman cp` and similar |

A fuller example, with a mounted folder on port 9000 over HTTPS:

```bash
podman run --rm -it --name myproject \
    -p 127.0.0.1:9000:8080 -e HOST_PORT=9000 \
    -e USE_HTTPS=true \
    -v ~/my-analysis:/home/repro/work --userns=keep-id \
    docker.io/gjhunt/repro_dash:26.04
```

> TIP:
> With `USE_HTTPS=true` your browser warns that the certificate is untrusted.
> That's expected, since it is self-signed. Accept the warning to continue.

## ⚙️ (Advanced) Image tags

`docker.io/gjhunt/repro_dash:<tag>`, published on
[Docker Hub](https://hub.docker.com/r/gjhunt/repro_dash).

| Tag | Contents |
|---|---|
| `26.04` | Ubuntu 26.04, runs as a normal user `repro` (home `/home/repro`) |
| `26.04-root` | The same, but everything runs as `root` (home `/root`) |

Both are built for x86_64 (amd64) only. 

### 📌 (Advanced) What is pinned

Every version that goes into the image is pinned, so an image tag always means
the same software.

<details>
<summary>Show the full list of pins</summary>

The pins are build arguments at the top of the `Containerfile`:

| Pin | Controls |
|---|---|
| `UBUNTU_DIGEST` | The exact `ubuntu:26.04` base image |
| `SNAPSHOT_DATE` | One date that freezes both the Ubuntu apt archive (snapshot.ubuntu.com) and CRAN (Posit Package Manager) |
| `R_VER`, `PY_VER` | R and Python versions, installed with mise |
| `MISE_VERSION`, `MISE_R_REF` | The mise installer and the commit of its R plugin |
| `IRKERNEL_VER`, `RMARKDOWN_VER` | R packages for Jupyter and R Markdown |
| `PIP_VER` | pip in the Jupyter environment |
| `RSTUDIO_VER` | RStudio Server |
| `NOVNC_VER`, `WEBSOCKIFY_VER` | noVNC and websockify, cloned at these tags |

Python packages for the Jupyter environment are pinned in
`system_files/requirements.txt`, and the Quarto version is in its download URL
in the `Containerfile`.

Not pinned:

- **Firefox** comes from Mozilla's apt repository, which has no snapshot
  service, so each build gets the latest Firefox.

</details>

## 🛠️ (Advanced) Building from source

You only need this to change the image. Plain `podman build` works:

```bash
podman build -t repro_dash .
```

For the root variant, add
`--build-arg CONTAINER_USER=root --build-arg CONTAINER_UID=0 --build-arg CONTAINER_GID=0 --build-arg CONTAINER_HOME=/root`.

### Customizing the messages

- `system_files/extra_startup_message.md` is added to the welcome text printed
  in the terminal.
- `system_files/html_message.md` is turned into HTML at startup and shown on
  the dashboard.

### Using the makefile

The `makefile` is an optional shortcut for the commands above. Run `make` on its
own to list the targets.

| Target | What it does |
|---|---|
| `build` / `build-root` | Build the normal or root image |
| `run` / `run-https` | Run over HTTP or HTTPS |
| `run-mount` | Run with a host folder mounted (created if missing) |

You can set these on the command line, e.g. `make run-mount PORT=9000 MOUNT=~/data`:
`ENGINE` (`podman` or `docker`), `IMAGE`, `TAG`, `NAME`, `PORT`, `MOUNT`
(default `~/repro_data`), `MOUNT_TARGET` (default `/home/repro/work`),
`USERNS`, `RUN_ARGS` (extra `run` options), `NOCACHE=1` and `PLATFORM`.


## License

The scripts in this repository are released under the MIT License. See
[LICENSE](LICENSE).
