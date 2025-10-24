# ------------------------------
# Base Image and Build Args
# ------------------------------
FROM ubuntu:24.04

ARG R_VER=4.5.1
ARG PY_VER=3.13.7
ARG TZ=US/Eastern

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=${TZ}

# ------------------------------
# Root: install system packages
# ------------------------------
RUN apt-get update && apt-get -y upgrade \
    && apt-get install -y \
        tree emacs curl less wget git cmake gdebi-core \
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
# Create non-root user 'rep'
# ------------------------------
RUN useradd -m -s /bin/bash -k /etc/skel rep

# ------------------------------
# Adjust UIDs/GIDs early so all later file ops match host
# ------------------------------
RUN usermod -u 2000 ubuntu && groupmod -g 2000 ubuntu
RUN usermod -u 1000 rep && groupmod -g 1000 rep
# (or userdel -r ubuntu if you don't need it)

# ------------------------------
# Create directories as root and chown to rep
# ------------------------------
RUN mkdir -p /home/rep/.startup_files \
    /home/rep/.logs \
    /home/rep/analysis \
    /home/rep/www/html \
    /home/rep/.venvs/jupyter_dir \
    && chown -R rep:rep /home/rep

ENV HOME=/home/rep
USER rep
WORKDIR /home/rep

# ------------------------------
# Install mise (user-local)
# ------------------------------
RUN curl https://mise.run | sh
ENV PATH="${HOME}/.local/bin:$PATH"
RUN echo 'eval "$(/home/rep/.local/bin/mise activate bash --shims)"' >> ${HOME}/.bashrc
RUN mkdir -p ${HOME}/.config/mise && \
    echo "[env]\nR_EXTRA_CONFIGURE_OPTIONS = \"--enable-R-shlib\"" > ${HOME}/.config/mise/config.toml
ENV PATH="${HOME}/.local/share/mise/shims:$PATH"

# ------------------------------
# Install Python and R via mise
# ------------------------------
RUN mise install python ${PY_VER} && \
    mise use -g python@${PY_VER} && \
    mise plugin add r && \
    mise install r ${R_VER} && \
    mise use -g r@${R_VER}

# ------------------------------
# Install R packages and kernels
# ------------------------------
RUN Rscript -e "install.packages('pak', repos='https://cloud.r-project.org')" && \
    Rscript -e "pak::pkg_install('IRkernel/IRkernel')" && \
    Rscript -e "pak::pkg_install('rmarkdown')"

# ------------------------------
# Setup Python venv for Jupyter
# ------------------------------
WORKDIR ${HOME}/.venvs/jupyter_dir
RUN mise use python@${PY_VER} && \
    python -m venv jupyter_venv && \
    . jupyter_venv/bin/activate && \
    pip install --upgrade pip jupyter ipykernel jupytext
WORKDIR ${HOME}

# Install R kernel for jupyter
RUN cd /home/rep/.venvs/jupyter_dir && \
    . jupyter_venv/bin/activate && \
    Rscript -e "IRkernel::installspec(name='R_4_5_1', displayname='R (4.5.1)', user=TRUE)"

# ------------------------------
# Setup nginx
# ------------------------------
EXPOSE 8080

# Remove default nginx configs as root
USER root
RUN rm -f /etc/nginx/sites-enabled/default /etc/nginx/conf.d/*

# Switch back to rep and set up nginx files
USER rep
RUN mkdir -p /home/rep/.nginx_tmp/{body,proxy,fastcgi,uwsgi,scgi} \
    && chown -R rep:rep /home/rep/.nginx_tmp

COPY --chown=rep:rep system_files/nginx.conf \
     system_files/nginx_startup.sh \
     /home/rep/.startup_files/
RUN chmod +x /home/rep/.startup_files/nginx_startup.sh

COPY --chown=rep:rep system_files/index.html /home/rep/www/html/

# ------------------------------
# Setup jupyter lab
# ------------------------------
COPY --chown=rep:rep system_files/jupyter_startup.sh /home/rep/.startup_files/jupyter_startup.sh

# --------------------------------------
# Install RStudio Server (root)
# --------------------------------------
USER root
RUN mkdir -p /etc/rstudio

# Create directory and install RStudio Server
RUN apt-get update && \
    apt-get install -y libclang-14-dev libclang-dev \
    && apt --fix-broken install -y

RUN mkdir -p /etc/rstudio \
    && wget https://download2.rstudio.org/server/jammy/amd64/rstudio-server-2025.05.1-513-amd64.deb \
    && gdebi -n rstudio-server-2025.05.1-513-amd64.deb \
    && rm rstudio-server-2025.05.1-513-amd64.deb

# Copy configuration and point RStudio to rep's R installation
COPY --chown=root:root system_files/rserver.conf /etc/rstudio/rserver.conf
RUN echo "\nrsession-which-r=$(su - rep -c 'mise where r')" >> /etc/rstudio/rserver.conf

# Startup script (executed as rep)
USER rep
COPY --chown=rep:rep system_files/rstudio_startup.sh /home/rep/.startup_files/rstudio_startup.sh
RUN chmod +x /home/rep/.startup_files/rstudio_startup.sh

# --------------------------------------
# novnc startup (rep)
# --------------------------------------
USER rep
WORKDIR /home/rep/.startup_files
RUN git clone https://github.com/novnc/noVNC.git
RUN rm -rf noVNC/.git noVNC/.github noVNC/docs noVNC/tests noVNC/po noVNC/snap noVNC/utils/websockify \
    && rm -f noVNC/README.md noVNC/LICENSE.txt noVNC/AUTHORS noVNC/.gitmodules \
    noVNC/eslint.config.mjs noVNC/karma.conf.js noVNC/package.json noVNC/defaults.json \
    noVNC/mandatory.json noVNC/.gitignore noVNC/CHANGES.txt noVNC/COPYING noVNC/Makefile \
    noVNC/Windows noVNC/docker/setup.py noVNC/tox.ini
COPY --chown=rep:rep system_files/xstartup.sh /home/rep/.startup_files/xstartup.sh
RUN chmod +x /home/rep/.startup_files/xstartup.sh
WORKDIR /home/rep

# ------------------------------
# Install Firefox (user can run without root)
# ------------------------------
USER root
RUN install -d -m 0755 /etc/apt/keyrings
RUN wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O- | tee /etc/apt/keyrings/packages.mozilla.org.asc > /dev/null
RUN gpg -n -q --import --import-options import-show /etc/apt/keyrings/packages.mozilla.org.asc | awk '/pub/{getline; gsub(/^ +| +$/,""); if($0 == "35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3") print "\nThe key fingerprint matches ("$0").\n"; else print "\nVerification failed: the fingerprint ("$0") does not match the expected one.\n"}'
RUN echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" | tee -a /etc/apt/sources.list.d/mozilla.list > /dev/null
RUN echo '\nPackage: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' | tee /etc/apt/preferences.d/mozilla 
RUN apt-get update && apt-get install -y firefox 
USER rep

# ------------------------------
# Install quarto
# ------------------------------
USER root
RUN wget https://github.com/quarto-dev/quarto-cli/releases/download/v1.6.39/quarto-1.6.39-linux-amd64.deb && \
    gdebi -n quarto-1.6.39-linux-amd64.deb && \
    rm quarto-1.6.39-linux-amd64.deb
USER rep


# ------------------------------
# https cert
# ------------------------------
USER root
RUN apt-get update && apt-get install -y mkcert libnss3-tools
RUN mkdir -p /root/.startup_files
COPY --chown=root:root system_files/make_cert.sh /root/.startup_files/make_cert.sh
USER rep
COPY --chown=rep:rep system_files/nginx_https.conf /home/rep/.startup_files/nginx_https.conf

# ------------------------------
# Other misc startup files
# ------------------------------
COPY --chown=rep:rep system_files/startup.sh /home/rep/.startup_files/startup.sh
COPY --chown=rep:rep system_files/welcome_message.sh /home/rep/.startup_files/welcome_message.sh
COPY --chown=rep:rep system_files/make_message.sh /home/rep/.startup_files/make_message.sh
COPY --chown=rep:rep system_files/extra_startup_message.md /home/rep/extra_startup_message.md
COPY --chown=rep:rep system_files/password_startup_warning.md /home/rep/.startup_files/password_startup_warning.md
COPY --chown=rep:rep system_files/https_startup_warning.md /home/rep/.startup_files/https_startup_warning.md
COPY --chown=rep:rep system_files/html_message.md /home/rep/html_message.md
COPY --chown=rep:rep system_files/entrypoint.sh /home/rep/.startup_files/entrypoint.sh


USER root
ENTRYPOINT ["bash", "/home/rep/.startup_files/entrypoint.sh"]


