FROM --platform=linux/amd64 debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive
ENV WINEPREFIX=/wineprefix
ENV WINEARCH=win64
ENV PATH="/usr/lib/wine:${PATH}"
ENV WINE_BIN=wine64
ENV WINEDLLOVERRIDES="dxgi=b;d3d11=b;d3d10=b;d3d9=b"
ENV LIBGL_ALWAYS_SOFTWARE=1
ENV DISPLAY=:0

RUN dpkg --add-architecture i386 \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        wine64 \
        wine32:i386 \
        xvfb \
        x11-xserver-utils \
        mesa-vulkan-drivers \
        libgl1-mesa-dri \
        libvulkan1 \
        libasound2-plugins \
        pulseaudio \
        cabextract \
        unzip \
        p7zip-full \
        wget \
        ca-certificates \
        procps \
        sudo \
        tigervnc-standalone-server \
        x11vnc \
        novnc \
        websockify \
    && wget -O /usr/local/bin/winetricks https://raw.githubusercontent.com/Winetricks/winetricks/master/src/winetricks \
    && chmod +x /usr/local/bin/winetricks \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /wineprefix /game \
    && echo 'ALL ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/docker \
    && chmod 440 /etc/sudoers.d/docker

COPY scripts/entrypoint.sh /usr/local/bin/entrypoint.sh
COPY scripts/install-deps.sh /usr/local/bin/install-deps.sh
COPY scripts/k8s-display.sh /usr/local/bin/k8s-display.sh
RUN chmod +x /usr/local/bin/entrypoint.sh /usr/local/bin/install-deps.sh /usr/local/bin/k8s-display.sh

WORKDIR /game

VOLUME ["/game", "/wineprefix"]

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["play"]
