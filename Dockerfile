# LeRobot 数据集可视化器
#
# 直接使用 HuggingFace Space lerobot/visualize_dataset 的源码：
#   https://huggingface.co/spaces/lerobot/visualize_dataset
# 构建时克隆该 Space 并用 bun 构建；运行时通过 DATASET_URL 指向本地静态服务器，
# 即可可视化本仓库导出的 LeRobot 数据集（data/output/lerobot）。
FROM oven/bun:1

# 可固定到某个 commit 以保证可复现，默认跟随 main
ARG VIZ_REPO=https://huggingface.co/spaces/lerobot/visualize_dataset
ARG VIZ_REF=main

# 可视化器读取的数据集服务地址。注意：可视化器在「浏览器客户端」也会用它拼 URL，
# 而 Next.js 默认不会把非 NEXT_PUBLIC_ 的 process.env 注入到客户端，所以必须在
# 构建期把它内联进客户端 bundle（见下方对 next.config 的 patch）。
# 该地址要能被浏览器访问到（host 网络下即 nginx 暴露的 http://localhost:8082）。
ARG DATASET_URL=http://localhost:8082
ENV DATASET_URL=${DATASET_URL}

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    git git-lfs ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# 克隆 Space 源码（公开 Space，无需鉴权）。git-lfs 拉取二进制资源（失败不阻断构建）。
RUN git clone --depth 1 --branch "$VIZ_REF" "$VIZ_REPO" /app \
    && (git -C /app lfs pull || true)

# 通过 next.config 的 env 字段把 DATASET_URL 内联进客户端与服务端 bundle，
# 否则浏览器端会回退到默认的 https://huggingface.co/datasets 并报 401。
RUN sed -i 's#const nextConfig: NextConfig = {#const nextConfig: NextConfig = {\n  env: { DATASET_URL: process.env.DATASET_URL || "http://localhost:8082" },#' next.config.ts \
    && echo "--- patched next.config.ts ---" && head -12 next.config.ts

RUN bun install --frozen-lockfile
RUN bun run build

ENV PORT=7860
EXPOSE 7860

CMD ["bun", "start"]
