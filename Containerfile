# ------------------------------
# Base Image and Build Args
# ------------------------------
# Everything below is pinned so a rebuild gives the same image.
# To update: bump SNAPSHOT_DATE and any versions here, then rebuild.
# New base digest: podman pull ubuntu:26.04 && podman image inspect ubuntu:26.04 --format '{{.Digest}}'
ARG UBUNTU_DIGEST=sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd
FROM docker.io/library/ubuntu:26.04@${UBUNTU_DIGEST}

ARG R_VER=4.6.2
ARG PY_VER=3.14.10
ARG NOVNC_VER=v1.7.0
ARG WEBSOCKIFY_VER=v0.13.0
# One date freezes both Ubuntu's apt archive (snapshot.ubuntu.com)
# and CRAN (Posit Package Manager), format YYYY-MM-DD
ARG SNAPSHOT_DATE=2026-12-14
ARG MISE_VERSION=v2026.12.8
ARG MISE_R_REF=375857a443b28edee34070c58cc9cab3f495b5fc
ARG IRKERNEL_VER=1.3.2
ARG RMARKDOWN_VER=2.30
ARG PIP_VER=26.3.1
# RStudio publishes one Ubuntu .deb, built on jammy, for Ubuntu 22, 24 and 26
ARG RSTUDIO_VER=2026.10.1-239
ARG TZ=US/Eastern

# build args and env vars
#ARG CONTAINER_USER=root
#ARG CONTAINER_HOME=/root
#ARG CONTAINER_UID=0
#ARG CONTAINER_GID=0

ARG CONTAINER_USER=repro
ARG CONTAINER_HOME=/home/repro
ARG CONTAINER_UID=1000
ARG CONTAINER_GID=1000

ENV CONTAINER_USER=${CONTAINER_USER}
ENV CONTAINER_UID=${CONTAINER_UID}
ENV CONTAINER_GID=${CONTAINER_GID}
ENV CONTAINER_HOME=${CONTAINER_HOME}

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=${TZ}

# ------------------------------
# Create non-root user 
# ------------------------------
RUN userdel ubuntu
RUN groupdel ubuntu || true
RUN rm -rf /home/ubuntu
RUN id -u ${CONTAINER_USER} || useradd -m -s /bin/bash -k /etc/skel ${CONTAINER_USER}

# ------------------------------
# Adjust UIDs/GIDs early so all later file ops match host
# ------------------------------
RUN usermod -u ${CONTAINER_UID} ${CONTAINER_USER} && groupmod -g ${CONTAINER_GID} ${CONTAINER_USER}

# ------------------------------
# Create directories as root and chown to 
# ------------------------------
RUN mkdir -p ${CONTAINER_HOME}/.startup_files \
    ${CONTAINER_HOME}/.logs \
    ${CONTAINER_HOME}/analysis \
    ${CONTAINER_HOME}/www/html \
    ${CONTAINER_HOME}/.venvs/jupyter_dir \
    && chown -R ${CONTAINER_USER}:${CONTAINER_USER} ${CONTAINER_HOME}

USER ${CONTAINER_USER}
WORKDIR ${CONTAINER_HOME}


# ------------------------------
# Root: install system packages
# ------------------------------
USER root
# The bare base image has no CA certificates, and snapshot.ubuntu.com is
# HTTPS-only, so install them from the live archive first.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*
# Point every later apt call at the Ubuntu archive as it was on SNAPSHOT_DATE
RUN echo "APT::Snapshot \"$(echo ${SNAPSHOT_DATE} | tr -d -)T000000Z\";" > /etc/apt/apt.conf.d/50snapshot
RUN apt-get update && apt-get -y upgrade \
    && apt-get install -y \
        tree emacs curl less wget git cmake gettext-base \
        dbus-x11 xfce4 xfce4-goodies x11vnc xvfb \
        build-essential gfortran \
        libreadline-dev libncurses-dev libxt-dev libxmu-dev libxpm-dev \
        zlib1g-dev libbz2-dev liblzma-dev libcurl4-openssl-dev libssl-dev \
        libpcre2-dev libpng-dev libcairo2-dev libjpeg-dev libtiff-dev libgtk2.0-dev \
        libsqlite3-dev libffi-dev \
        nginx apache2-utils nginx-extras \
        pandoc texlive texlive-xetex \
        mkcert libnss3-tools \
    && rm -rf /var/lib/apt/lists/*

# ------------------------------
# Install mise (user-local)
# ------------------------------
USER ${CONTAINER_USER}
RUN curl https://mise.run | MISE_VERSION=${MISE_VERSION} sh

ENV PATH="${CONTAINER_HOME}/.local/bin:$PATH"
RUN echo 'export PATH=${CONTAINER_HOME}/.local/bin:$PATH' | envsubst '${CONTAINER_HOME}' >> ${CONTAINER_HOME}/.bashrc

RUN echo 'eval "$(${CONTAINER_HOME}/.local/bin/mise activate bash --shims)"' | envsubst '${CONTAINER_HOME}' >> ${CONTAINER_HOME}/.bashrc

RUN mkdir -p ${CONTAINER_HOME}/.config/mise && \
    printf '[env]\nR_EXTRA_CONFIGURE_OPTIONS = "--enable-R-shlib"\n' > ${CONTAINER_HOME}/.config/mise/config.toml

ENV PATH="${CONTAINER_HOME}/.local/share/mise/shims:$PATH"
RUN echo 'export PATH=${CONTAINER_HOME}/.local/share/mise/shims:$PATH' | envsubst '${CONTAINER_HOME}' >> ${CONTAINER_HOME}/.bashrc

# ------------------------------
# Install Python and R via mise
# ------------------------------
RUN mise install python ${PY_VER} && \
    mise use -g python@${PY_VER} && \
    mise plugins install r https://github.com/mise-plugins/mise-r.git#${MISE_R_REF} && \
    mise install r ${R_VER} && \
    mise use -g r@${R_VER}

# ------------------------------
# Install R packages and kernels
# ------------------------------
USER root
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        libuv1-dev \
        libzmq3-dev \
    && rm -rf /var/lib/apt/lists/*

USER ${CONTAINER_USER}
# R packages come from CRAN as it was on SNAPSHOT_DATE
RUN CRAN_SNAPSHOT="https://packagemanager.posit.co/cran/${SNAPSHOT_DATE}" && \
    Rscript -e "install.packages('pak', repos = '${CRAN_SNAPSHOT}')" && \
    Rscript -e "options(repos = c(CRAN = '${CRAN_SNAPSHOT}')); pak::pkg_install(c('IRkernel@${IRKERNEL_VER}', 'rmarkdown@${RMARKDOWN_VER}'))"

# ------------------------------
# Setup Python venv for Jupyter
# ------------------------------
WORKDIR ${CONTAINER_HOME}/.venvs/jupyter_dir
COPY system_files/requirements.txt requirements.txt
RUN mise use python@${PY_VER} && \
    python -m venv jupyter_venv && \
    . jupyter_venv/bin/activate && \
    pip install pip==${PIP_VER} && \
    pip install -r requirements.txt
WORKDIR ${CONTAINER_HOME}

# Install R kernel for jupyter
RUN cd ${CONTAINER_HOME}/.venvs/jupyter_dir && \
    . jupyter_venv/bin/activate && \
    Rscript -e "IRkernel::installspec( \
        name = 'R_${R_VER}', \
    	displayname = 'R (${R_VER})', \
	    user = TRUE)"

# ------------------------------
# Setup nginx
# ------------------------------
EXPOSE 8080

# Remove default nginx configs as root
USER root
RUN rm -f /etc/nginx/sites-enabled/default /etc/nginx/conf.d/*

# --------------------------------------
# Install RStudio Server (root)
# --------------------------------------
USER root

# Keep package lists until the local .deb dependencies have been resolved.
RUN mkdir -p /etc/rstudio \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        libclang-dev \
    && wget https://download2.rstudio.org/server/jammy/amd64/rstudio-server-${RSTUDIO_VER}-amd64.deb \
    && apt-get install -y ./rstudio-server-${RSTUDIO_VER}-amd64.deb \
    && rm rstudio-server-${RSTUDIO_VER}-amd64.deb \
    && rm -rf /var/lib/apt/lists/*

# --------------------------------------
# novnc startup (${CONTAINER_USER})
# --------------------------------------
USER ${CONTAINER_USER}
WORKDIR ${CONTAINER_HOME}/.startup_files
# Pin noVNC and websockify so the build is repeatable and novnc_proxy
# doesn't fall back to cloning websockify from GitHub at container start.
RUN git clone --depth 1 --branch ${NOVNC_VER} https://github.com/novnc/noVNC.git \
    && git clone --depth 1 --branch ${WEBSOCKIFY_VER} https://github.com/novnc/websockify.git noVNC/utils/websockify
RUN rm -rf noVNC/.git noVNC/.github noVNC/docs noVNC/tests noVNC/po noVNC/snap \
    noVNC/utils/websockify/.git noVNC/utils/websockify/.github noVNC/utils/websockify/tests \
    && rm -f noVNC/README.md noVNC/LICENSE.txt noVNC/AUTHORS noVNC/.gitmodules \
    noVNC/eslint.config.mjs noVNC/karma.conf.js noVNC/package.json noVNC/defaults.json \
    noVNC/mandatory.json noVNC/.gitignore noVNC/CHANGES.txt noVNC/COPYING noVNC/Makefile \
    noVNC/Windows noVNC/docker/setup.py noVNC/tox.ini
COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/xstartup.sh ${CONTAINER_HOME}/.startup_files/xstartup.sh
RUN chmod +x ${CONTAINER_HOME}/.startup_files/xstartup.sh
WORKDIR ${CONTAINER_HOME}

# ------------------------------
# Install Firefox (user can run without root)
# ------------------------------
USER root
RUN install -d -m 0755 /etc/apt/keyrings
RUN wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O- | tee /etc/apt/keyrings/packages.mozilla.org.asc > /dev/null
# Fail the build unless every key in the file is Mozilla's published signing key.
# Uses a throwaway keyring (the build has no ~/.gnupg) and gpg's machine-readable output.
RUN tmp="$(mktemp -d)" \
    && GNUPGHOME="$tmp" gpg --batch --quiet --with-colons --show-keys /etc/apt/keyrings/packages.mozilla.org.asc \
    | awk -F: -v want="35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3" \
        '$1 == "pub" { inpub = 1; next } \
         $1 == "fpr" && inpub { n++; if ($10 == want) print "The key fingerprint matches (" $10 ")."; else { print "Verification failed: unexpected key fingerprint (" $10 ")."; bad = 1 } } \
         { inpub = 0 } \
         END { if (n == 0) print "Verification failed: no key found."; exit (bad || n == 0) }'; \
    status=$?; rm -rf "$tmp"; exit $status
# Mozilla has no snapshot service, so Firefox stays on its latest release
RUN echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc snapshot=disable] https://packages.mozilla.org/apt mozilla main" | tee -a /etc/apt/sources.list.d/mozilla.list > /dev/null
RUN printf 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' > /etc/apt/preferences.d/mozilla
RUN apt-get update && apt-get install -y firefox \
    && rm -rf /var/lib/apt/lists/*
USER ${CONTAINER_USER}

# ------------------------------
# Install quarto
# ------------------------------
USER root
RUN wget -q https://github.com/quarto-dev/quarto-cli/releases/download/v1.10.19/quarto-1.10.19-linux-amd64.deb \
    && apt-get update \
    && apt-get install -y ./quarto-1.10.19-linux-amd64.deb \
    && rm quarto-1.10.19-linux-amd64.deb \
    && rm -rf /var/lib/apt/lists/*
USER ${CONTAINER_USER}


# ------------------------------
# https cert
# ------------------------------
# (mkcert and libnss3-tools are installed with the system packages above)
USER root
RUN mkdir -p /root/.startup_files 
COPY --chown=root:root system_files/make_cert.sh /root/.startup_files/make_cert.sh
USER ${CONTAINER_USER}
COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/nginx_https.conf.template ${CONTAINER_HOME}/.startup_files/nginx_https.conf.template

# ------------------------------
# copy rstudio config
# ------------------------------
# Copy configuration and point RStudio to ${CONTAINER_USER}'s R installation
COPY --chown=root:root system_files/.bash_profile /root/.bash_profile
COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/.bash_profile ${CONTAINER_HOME}/.bash_profile
USER root
COPY --chown=root:root system_files/rserver.conf /etc/rstudio/rserver.conf
RUN printf '\nrsession-which-r=%s\n' "$(su - ${CONTAINER_USER} -c "${CONTAINER_HOME}/.local/bin/mise where r")" >> /etc/rstudio/rserver.conf

# ------------------------------
# copy nginx config
# ------------------------------
USER ${CONTAINER_USER}
RUN mkdir -p \
    "${CONTAINER_HOME}/.nginx_tmp/body" \
    "${CONTAINER_HOME}/.nginx_tmp/proxy" \
    "${CONTAINER_HOME}/.nginx_tmp/fastcgi" \
    "${CONTAINER_HOME}/.nginx_tmp/uwsgi" \
    "${CONTAINER_HOME}/.nginx_tmp/scgi" \
 && chown -R "${CONTAINER_USER}:${CONTAINER_USER}" "${CONTAINER_HOME}/.nginx_tmp"


COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/nginx.conf.template \
     system_files/nginx_startup.sh \
     ${CONTAINER_HOME}/.startup_files/

COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/index.html ${CONTAINER_HOME}/www/html/
# Fill in the container home path shown on the dashboard
RUN envsubst '${CONTAINER_HOME}' < ${CONTAINER_HOME}/www/html/index.html > /tmp/index.html \
    && mv /tmp/index.html ${CONTAINER_HOME}/www/html/index.html

# ------------------------------
# Setup jupyter lab
# ------------------------------
COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/jupyter_startup.sh ${CONTAINER_HOME}/.startup_files/jupyter_startup.sh

# ------------------------------
# Other misc startup files
# ------------------------------
COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/startup.sh ${CONTAINER_HOME}/.startup_files/startup.sh
COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/welcome_message.sh ${CONTAINER_HOME}/.startup_files/welcome_message.sh
COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/make_message.sh ${CONTAINER_HOME}/.startup_files/make_message.sh
COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/extra_startup_message.md ${CONTAINER_HOME}/extra_startup_message.md
COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/password_startup_warning.md ${CONTAINER_HOME}/.startup_files/password_startup_warning.md
COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/https_startup_warning.md ${CONTAINER_HOME}/.startup_files/https_startup_warning.md
COPY --chown=${CONTAINER_USER}:${CONTAINER_USER} system_files/html_message.md ${CONTAINER_HOME}/html_message.md
COPY --chown=root:root system_files/entrypoint.sh /root/.startup_files/entrypoint.sh
COPY --chown=root:root system_files/adj_user.sh /root/.startup_files/adj_user.sh

USER root
RUN printf 'server-user=%s\nauth-minimum-user-id=%s\n' "${CONTAINER_USER}" "${CONTAINER_UID}" >> /etc/rstudio/rserver.conf

ENV USE_PASS=true
ENV USE_HTTPS=false

# add jenv shortcut
RUN echo "alias jenv='source ~/.venvs/jupyter_dir/jupyter_venv/bin/activate'" >> ${CONTAINER_HOME}/.bashrc

USER root
# Build is done: let apt inside the running container use the live archive again
RUN rm -f /etc/apt/apt.conf.d/50snapshot
ENTRYPOINT ["bash", "/root/.startup_files/entrypoint.sh"]
