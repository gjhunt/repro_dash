# Base Image
FROM ubuntu:24.04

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
RUN apt-get update && \
    apt-get install -y --no-install-recommends wget \
    dbus-x11 \
    xfce4 \
    xfce4-goodies \
    x11vnc xvfb \
    git \
    nginx \ 
    python3-venv \
    pipx \
    cmake \
    software-properties-common \
    dirmngr \
    python3-pip \
    gdebi-core \
    pandoc \
    build-essential \
    libcurl4-openssl-dev \
    libssl-dev \
    zlib1g-dev \
    libxml2-dev \
    libxslt1-dev \
    && rm -rf /var/lib/apt/lists/*

# novnc
WORKDIR ${FILE_ROOT}/.startup_files
RUN git clone https://github.com/novnc/noVNC.git
WORKDIR ${FILE_ROOT}

# install firefox
RUN install -d -m 0755 /etc/apt/keyrings
RUN wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O- | tee /etc/apt/keyrings/packages.mozilla.org.asc > /dev/null
RUN gpg -n -q --import --import-options import-show /etc/apt/keyrings/packages.mozilla.org.asc | awk '/pub/{getline; gsub(/^ +| +$/,""); if($0 == "35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3") print "\nThe key fingerprint matches ("$0").\n"; else print "\nVerification failed: the fingerprint ("$0") does not match the expected one.\n"}'
RUN echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" | tee -a /etc/apt/sources.list.d/mozilla.list > /dev/null
RUN echo '\nPackage: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' | tee /etc/apt/preferences.d/mozilla 
RUN apt-get update && apt-get install -y firefox 

# install R 4.4
# install two helper packages we need
# add the signing key (by Michael Rutter) for these repos
# To verify key, run gpg --show-keys /etc/apt/trusted.gpg.d/cran_ubuntu_key.asc 
# Fingerprint: E298A3A825C0D65DFD57CBB651716619E084DAB9
RUN wget -qO- https://cloud.r-project.org/bin/linux/ubuntu/marutter_pubkey.asc | tee -a /etc/apt/trusted.gpg.d/cran_ubuntu_key.asc
# add the repo from CRAN -- lsb_release adjusts to 'noble' or 'jammy' or ... as needed
RUN add-apt-repository "deb https://cloud.r-project.org/bin/linux/ubuntu $(lsb_release -cs)-cran40/"
# install R itself
RUN apt-get install --no-install-recommends r-base -y
RUN mkdir -p ${R_LIB}
RUN R -e "install.packages('pak', dependencies=TRUE, lib = '${R_LIB}')"
RUN R -e "pak::pkg_install('IRkernel', lib = '${R_LIB}')"

# install pip and jupyterlab and R globally as root
RUN echo "jupyter\n jupytext" > requirements.txt
RUN pip install --break-system-packages -r requirements.txt
RUN R -e "IRkernel::installspec(user=FALSE)"

RUN pipx install jupytext
RUN pipx install nbstripout

RUN mkdir -p ${FILE_ROOT}/.logs
RUN mkdir -p ${FILE_ROOT}/analysis

WORKDIR ${FILE_ROOT}/.startup_files
COPY --chown=root:root system_files/startup.sh startup.sh
COPY --chown=root:root system_files/nginx_startup.sh nginx_startup.sh
COPY --chown=root:root system_files/jupyter_startup.sh jupyter_startup.sh
COPY --chown=root:root system_files/rstudio_startup.sh rstudio_startup.sh
COPY ./system_files/xstartup.sh xstartup.sh
COPY --chown=root:root system_files/welcome_message.sh welcome_message.sh

COPY --chown=root:root system_files/index.html /var/www/html/index.nginx-debian.html
COPY --chown=root:root system_files/default /etc/nginx/sites-available/default
COPY --chown=root:root system_files/styles.css /var/www/html/styles.css

# RStudio
RUN wget https://download2.rstudio.org/server/jammy/amd64/rstudio-server-2025.05.1-513-amd64.deb
RUN gdebi -n rstudio-server-2025.05.1-513-amd64.deb
COPY --chown=root:root system_files/rserver.conf /etc/rstudio/rserver.conf
RUN sudo apt install -y texlive

RUN wget https://github.com/quarto-dev/quarto-cli/releases/download/v1.6.39/quarto-1.6.39-linux-amd64.deb
RUN gdebi -n quarto-1.6.39-linux-amd64.deb

#RUN apt-get install -y texlive-xetex

WORKDIR ${FILE_ROOT}
#RUN Rscript install2.r --error -l ${R_LIB} rmarkdown

RUN mv requirements.txt .startup_files/requirements.txt
RUN echo export 'PATH="$PATH:/root/.local/bin"' >> ~/.bashrc
RUN update-alternatives --set x-terminal-emulator /usr/bin/xfce4-terminal.wrapper
ENTRYPOINT ["bash", "/root/.startup_files/startup.sh"]