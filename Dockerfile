ARG PLAYWRIGHT_VERSION=1.65.2
ARG BUN_VERSION=1.4.4

FROM oven/bun:${BUN_VERSION}-slim AS bun
FROM debian:trixie-slim

ARG PLAYWRIGHT_VERSION
ARG BUN_VERSION

LABEL org.opencontainers.image.title="Playwright Chromium headless shell and WebKit image"
LABEL org.opencontainers.image.description="Playwright runtime image with Chromium headless shell, WebKit, Bun, curl, and Japanese Noto CJK and IPAex fonts."
LABEL org.opencontainers.image.source="https://github.com/iuill/narou-viewer-playwright-images"
LABEL org.opencontainers.image.licenses="MIT"
LABEL io.playwright-lite.playwright-version="${PLAYWRIGHT_VERSION}"
LABEL io.playwright-lite.bun-version="${BUN_VERSION}"
LABEL io.playwright-lite.browser-set="chromium-headless-shell,webkit"
LABEL io.playwright-lite.tools="bun,curl"

COPY --from=bun /usr/local/bin/bun /usr/local/bin/bun

ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash \
      ca-certificates \
      curl \
      fontconfig \
      fonts-noto-cjk \
      fonts-ipaexfont-gothic \
      fonts-ipaexfont-mincho \
 && mkdir /tmp/playwright-install \
 && BUN_INSTALL_CACHE_DIR=/tmp/playwright-install/cache bun add --cwd /tmp/playwright-install --exact "playwright@${PLAYWRIGHT_VERSION}" \
 && bun /tmp/playwright-install/node_modules/playwright/cli.js install --with-deps --only-shell chromium webkit \
 && fc-cache -f \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/* /tmp/playwright-install /root/.cache
