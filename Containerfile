# Base Image
FROM ubuntu:24.04

ARG R_VER=4.5.1
ARG PY_VER=3.13.7

ARG FILE_ROOT=/root
ARG R_LIB=/usr/local/lib/R/site-library

# Environment
WORKDIR ${FILE_ROOT}
ENV USER=root
ENV DISPLAY=:1
# for nginx
EXPOSE 80

ARG DEBIAN_FRONTEND=noninteractive
ENV TZ=US/Eastern

# Install packages
RUN apt-get update
RUN apt-get -y upgrade

# basic utils
RUN apt-get update \
    && apt-get install -y \
    tree \
    emacs \
    curl \
    less \ 
    wget \
    git \
    cmake \
    gdebi-core

# for novnc
RUN apt-get update \
    && apt-get install -y \
    dbus-x11 \
    xfce4 xfce4-goodies \
    x11vnc \
    xvfb

# novnc
WORKDIR ${FILE_ROOT}/.startup_files
RUN git clone https://github.com/novnc/noVNC.git
WORKDIR ${FILE_ROOT}

# for building R from source
RUN apt-get update \
    && apt-get install -y build-essential gfortran \
    libreadline-dev libncurses-dev \
    libxt-dev libxmu-dev libxpm-dev \
    zlib1g-dev libbz2-dev liblzma-dev \
    libcurl4-openssl-dev libssl-dev libcurl4-openssl-dev \
    libpcre2-dev \
    libpng-dev \
    libcairo2-dev \
    libjpeg-dev \
    libtiff-dev \
    libgtk2.0-dev \
    libxt-dev \
    && rm -rf /var/lib/apt/lists/*


# for building python from source
RUN apt-get update \
    && apt-get install -y libsqlite3-dev libffi-dev

# install firefox
RUN install -d -m 0755 /etc/apt/keyrings
RUN wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O- | tee /etc/apt/keyrings/packages.mozilla.org.asc > /dev/null
RUN gpg -n -q --import --import-options import-show /etc/apt/keyrings/packages.mozilla.org.asc | awk '/pub/{getline; gsub(/^ +| +$/,""); if($0 == "35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3") print "\nThe key fingerprint matches ("$0").\n"; else print "\nVerification failed: the fingerprint ("$0") does not match the expected one.\n"}'
RUN echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" | tee -a /etc/apt/sources.list.d/mozilla.list > /dev/null
RUN echo '\nPackage: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' | tee /etc/apt/preferences.d/mozilla 
RUN apt-get update && apt-get install -y firefox 

# install mise
RUN curl https://mise.run | sh
RUN echo 'eval "$(/root/.local/bin/mise activate bash --shims)"' >> /root/.bashrc
RUN eval "$(/root/.local/bin/mise activate bash --shims)"
RUN mkdir -p /root/.config/mise
RUN echo "[env]\nR_EXTRA_CONFIGURE_OPTIONS = \"--enable-R-shlib\"" > /root/.config/mise/config.toml
ENV PATH="/root/.local/bin:$PATH"

# install r and python with mise
RUN mise install python ${PY_VER}
RUN mise use -g python@${PY_VER}
RUN mise plugin add r
RUN mise install r ${R_VER}
RUN mise use -g r@${R_VER}

ENV PATH="/root/.local/share/mise/shims:$PATH"

# copy over important system files
RUN mkdir -p ${FILE_ROOT}/.logs
RUN mkdir -p ${FILE_ROOT}/analysis

# set up venv to run exported jupyter from
WORKDIR /root/.venvs/jupyter_dir
RUN mise use python@3.13.7
RUN python -m venv jupyter_venv
RUN . jupyter_venv/bin/activate \
    && pip install --upgrade pip \
    && pip install jupyter ipykernel jupytext

# r studio
RUN mkdir -p /etc/rstudio
RUN wget https://download2.rstudio.org/server/jammy/amd64/rstudio-server-2025.05.1-513-amd64.deb
RUN gdebi -n rstudio-server-2025.05.1-513-amd64.deb
RUN rm rstudio-server-2025.05.1-513-amd64.deb

#install whole-system r kernel into jupyter
RUN Rscript -e "install.packages('pak', repos='https://cloud.r-project.org')"
RUN Rscript -e "pak::pkg_install('IRkernel/IRkernel')"
RUN cd /root/.venvs/jupyter_dir && \
    . jupyter_venv/bin/activate && \
    Rscript -e "IRkernel::installspec(name='R_4_5_1', displayname='R (4.5.1)', user=FALSE)"

# quarto and rmarkdown
RUN apt-get update \
    && apt-get install -y \
    pandoc \
    texlive \
    texlive-xetex

RUN Rscript -e "pak::pkg_install('rmarkdown')"

RUN wget https://github.com/quarto-dev/quarto-cli/releases/download/v1.6.39/quarto-1.6.39-linux-amd64.deb
RUN gdebi -n quarto-1.6.39-linux-amd64.deb
RUN rm quarto-1.6.39-linux-amd64.deb

WORKDIR ${FILE_ROOT}/.startup_files

# for rstudio specifically
COPY --chown=root:root system_files/rserver.conf /etc/rstudio/rserver.conf
RUN echo "\nrsession-which-r=$(mise where r)" >> /etc/rstudio/rserver.conf

# web server
RUN apt-get update -o Acquire::ForceIPv4=true && \
    apt-get install -y --no-install-recommends \
        nginx \
        apache2-utils \
        nginx-extras && \
    rm -rf /var/lib/apt/lists/*


# install jupytext
RUN pip install jupytext

# https cert
RUN apt-get update && apt-get install -y mkcert libnss3-tools
# remove unnec noVNC files (don't expose them)
RUN cd /root/.startup_files/noVNC && \
    rm -rf .git .github docs tests po snap utils/websockify && \
    rm -f README.md LICENSE.txt AUTHORS .gitmodules eslint.config.mjs karma.conf.js package.json defaults.json mandatory.json .gitignore CHANGES.txt COPYING MANIFEST.in Makefile Windows docker/setup.py tox.ini


# other setup
COPY --chown=root:root system_files/startup.sh startup.sh
COPY --chown=root:root system_files/nginx_startup.sh nginx_startup.sh
COPY --chown=root:root system_files/jupyter_startup.sh jupyter_startup.sh
COPY --chown=root:root system_files/rstudio_startup.sh rstudio_startup.sh
COPY --chown=root:root system_files/make_cert.sh make_cert.sh
COPY ./system_files/xstartup.sh xstartup.sh
COPY --chown=root:root system_files/welcome_message.sh welcome_message.sh
COPY --chown=root:root system_files/make_message.sh make_message.sh
COPY --chown=root:root system_files/password_startup_warning.md password_startup_warning.md
COPY --chown=root:root system_files/https_startup_warning.md https_startup_warning.md

COPY --chown=root:root system_files/index.html /var/www/html/index.html
# nginx default
COPY --chown=root:root system_files/default_https default_https
COPY --chown=root:root system_files/default_http default_http

COPY --chown=root:root system_files/styles.css /var/www/html/styles.css

RUN echo "This file is a placeholder." > /root/analysis/README.txt

WORKDIR /root

COPY system_files/html_message.md /root/html_message.md
COPY system_files/extra_startup_message.md /root/extra_startup_message.md
COPY system_files/fancyindex_header.html /root/.nginx_css/fancyindex_header.html

# startup
RUN update-alternatives --set x-terminal-emulator /usr/bin/xfce4-terminal.wrapper
ENTRYPOINT ["bash", "/root/.startup_files/startup.sh"]