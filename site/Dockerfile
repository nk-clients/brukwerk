# syntax=docker/dockerfile:1
# Сайт для сервера: Nuxt собирается здесь, в образ попадает только результат (.output). Сборка (из папки site):
#   docker build --secret id=github_token,env=GITHUB_TOKEN -t <проект>-site .
# На сервере: NUXT_API_URL — адрес API внутри Docker, NUXT_PUBLIC_SITE_URL — адрес сайта.
FROM node:24-alpine AS build

RUN apk add --no-cache git && npm install -g pnpm@12.14.0

WORKDIR /site

# @nk/nuxt — приватный nk-nuxt: токен — секрет сборки, только на время установки, в образе не остаётся
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN --mount=type=secret,id=github_token,env=GITHUB_TOKEN \
    GIT_CONFIG_COUNT=1 \
    GIT_CONFIG_KEY_0="url.https://x-access-token:${GITHUB_TOKEN}@github.com/.insteadOf" \
    GIT_CONFIG_VALUE_0="https://github.com/" \
    pnpm install --frozen-lockfile --ignore-scripts

COPY . .
RUN pnpm build

FROM node:24-alpine

WORKDIR /site
COPY --from=build --chown=node:node /site/.output ./

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=3000

USER node
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --retries=3 CMD wget -qO- http://127.0.0.1:3000/robots.txt >/dev/null || exit 1

CMD ["node", "server/index.mjs"]
