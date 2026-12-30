# narou-viewer-playwright-images

Chromium headless shell と WebKit だけを入れた Playwright コンテナイメージです。

標準イメージには Chromium headless shell / WebKit、Bun、curl、Noto CJK と IPAex ゴシック・明朝を入れます。
Node.js、npm、`fonts-noto-cjk-extra` は含めません。
Firefox と full Chromium は意図的に含めません。headless CI で Chromium と WebKit だけを使うケースの
image pull コストを抑えることを目的にしています。

## 公開イメージ

イメージは GitHub Container Registry へ publish します。

```text
ghcr.io/iuill/narou-viewer-playwright:<playwright>-bun<bun>-trixie-slim-chromium-headless-shell-webkit-curl-amd64
```

例:

```text
ghcr.io/iuill/narou-viewer-playwright:1.65.2-bun1.4.5-trixie-slim-chromium-headless-shell-webkit-curl-amd64
```

毎日の rebuild では、日付付き tag も publish します。

```text
ghcr.io/iuill/narou-viewer-playwright:1.65.2-bun1.4.5-trixie-slim-chromium-headless-shell-webkit-curl-amd64-YYYYMMDD
```

日付付き tag の package version は、workflow 内で直近 14 個だけ残します。
固定 tag と当日の tag は cleanup 対象から外し、cleanup は main の実行だけが行います。旧 Node.js ベースの固定タグは保持します。

作業ブランチからの手動実行は、利用側の更新に先立って未公開の固定タグを初回公開するときにだけ使います。同じタグがすでにある場合、手動実行でもそのタグを上書きするため、既存タグの更新は main の日次再ビルドに任せます。

## ローカルビルド

```bash
docker build \
  --build-arg PLAYWRIGHT_VERSION=1.65.2 \
  --build-arg BUN_VERSION=1.4.5 \
  -t ghcr.io/iuill/narou-viewer-playwright:1.65.2-bun1.4.5-trixie-slim-chromium-headless-shell-webkit-curl-amd64 \
  .
```

## Smoke Test

```bash
PLAYWRIGHT_VERSION=1.65.2 BUN_VERSION=1.4.5 \
  scripts/smoke.sh ghcr.io/iuill/narou-viewer-playwright:1.65.2-bun1.4.5-trixie-slim-chromium-headless-shell-webkit-curl-amd64
```

smoke test では次を確認します。

- Bun が指定した版と一致し、Node.js と npm が存在しないこと。
- curl が利用できること。
- Chromium headless shell / WebKit の browser payload が存在すること。
- full Chromium の browser payload が存在しないこと。
- Firefox の browser payload が存在しないこと。
- Noto CJK と IPAex のゴシック・明朝がそれぞれ利用できること。
- Bun で Playwright Test を実行し、Chromium / WebKit で小さなページを render できること。

## バージョン方針

イメージは Playwright version 固定で扱います。daily schedule では Playwright 自体を自動更新しません。
daily rebuild の目的は、固定済み Playwright version のまま OS package 更新を取り込むことです。workflow は毎回 `--pull --no-cache` で base image と OS package を更新します。
Debian 13 を土台にし、公式 Bun イメージから固定版の実行ファイルだけをコピーします。Bun の更新はバージョンを指定して再buildします。

利用側で `@playwright/test` を更新するときは、このリポジトリの `PLAYWRIGHT_VERSION` も合わせて更新し、
生成された image を smoke test で確認します。

## メモ

- Chromium は headless shell のみを入れます。headed Chromium が必要な用途には向きません。
- 現時点では linux/amd64 のみを対象にします。
- Playwright の WebKit / Firefox build は glibc 前提のため、この用途では Alpine を base にしません。
- `FROM mcr.microsoft.com/playwright` してから Firefox を削除しても、親 image layer に Firefox が残るため pull size は小さくなりません。
- 2026年6月のローカル測定では、`mcr.microsoft.com/playwright:v1.58.2-noble` の `docker save | gzip` が約 899MB、同世代のこの image が約 787MB でした。
- GitHub Container Registry の storage / bandwidth は現時点では無料ですが、日付付き tag は増え続けないように cleanup します。

## License

このリポジトリは MIT License です。

公開するコンテナイメージには、Playwright、Bun、Debian packages、browser binaries、fonts などの
third-party software が含まれます。これらの component は、それぞれの license に従います。
Playwright 自体は Apache-2.0 license です。
