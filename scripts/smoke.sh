#!/usr/bin/env bash

set -euo pipefail

image_ref="${1:?Usage: scripts/smoke.sh <image-ref>}"
playwright_version="${PLAYWRIGHT_VERSION:-1.65.2}"
bun_version="${BUN_VERSION:-1.4.5}"

docker run --rm \
  -e PLAYWRIGHT_VERSION="${playwright_version}" \
  -e BUN_VERSION="${bun_version}" \
  "${image_ref}" \
  bash -lc '
    set -euo pipefail

    if command -v node >/dev/null || command -v npm >/dev/null; then
      echo "Node.js and npm should not be present" >&2
      exit 1
    fi
    actual_bun_version="$(bun --version)"
    if [[ "${actual_bun_version}" != "${BUN_VERSION}" ]]; then
      printf "Bun version mismatch (expected %s, got %s)\n" "${BUN_VERSION}" "${actual_bun_version}" >&2
      exit 1
    fi
    curl --version >/dev/null

    test -d /ms-playwright
    find /ms-playwright -maxdepth 1 -type d -name "chromium_headless_shell-*" | grep -q .
    find /ms-playwright -maxdepth 1 -type d -name "webkit-*" | grep -q .
    if find /ms-playwright -maxdepth 1 -type d -name "chromium-*" | grep -q .; then
      echo "Full Chromium browser payload should not be present" >&2
      exit 1
    fi
    if find /ms-playwright -maxdepth 1 -type d -name "firefox-*" | grep -q .; then
      echo "Firefox browser payload should not be present" >&2
      exit 1
    fi

    for family in "Noto Sans CJK JP" "Noto Serif CJK JP" "IPAexGothic" "IPAexMincho"; do
      actual="$(fc-match -f "%{family}" "${family}:lang=ja")"
      if [[ "${actual%%,*}" != "${family}" ]]; then
        printf "Missing Japanese font %s (matched %s)\n" "${family}" "${actual}" >&2
        exit 1
      fi
    done

    tmp_dir="$(mktemp -d)"
    cd "${tmp_dir}"
    PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 bun add --exact "@playwright/test@${PLAYWRIGHT_VERSION}"

    cat > smoke.spec.ts <<'"'"'TEST'"'"'
import { chromium, expect, test, webkit } from "@playwright/test";

for (const browserType of [chromium, webkit]) {
  test(`${browserType.name()} renders under Bun`, async () => {
    expect(process.versions.bun).toBeDefined();
    const browser = await browserType.launch({ headless: true });
    try {
      const page = await browser.newPage();
      await page.setContent("<main>narou_viewer playwright image smoke</main>");
      await expect(page.getByRole("main")).toHaveText("narou_viewer playwright image smoke");
    } finally {
      await browser.close();
    }
  });
}
TEST
    bun ./node_modules/@playwright/test/cli.js test --workers=1
  '
