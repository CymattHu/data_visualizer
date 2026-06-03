# LeRobot 数据集可视化器

一个**独立的、即开即用**的工具：把任意一份 [LeRobot v2.1](https://github.com/huggingface/lerobot)
格式的数据集，用 HuggingFace 官方的
[`lerobot/visualize_dataset`](https://huggingface.co/spaces/lerobot/visualize_dataset)
网页可视化器在浏览器里交互式查看（视频同步 + state/action 曲线 + 3D 等）。

> 本仓库**只负责可视化**。把机器人原始采集数据转换成 LeRobot 格式是上游单独的一步，
> 不在本仓库范围内。你只需要准备好一份转换完成的 LeRobot 数据集目录即可。

## 你需要准备什么

一个符合 LeRobot v2.1 的数据集目录，结构如下（关键是**带视频**的数据集）：

```
<your_dataset>/
├── meta/
│   ├── info.json        # v2.1，含 video_path / data_path / fps / splits ...
│   ├── episodes.jsonl
│   └── tasks.jsonl
├── data/
│   └── chunk-000/episode_000000.parquet ...
└── videos/
    └── chunk-000/<video_key>/episode_000000.mp4 ...
```

仓库自带一份示例数据集 `data/output/lerobot`，可直接拿来体验。

## 快速开始

```bash
# 用自带示例数据集
./run.sh

# 指定你自己的数据集目录
./run.sh /path/to/your_dataset

# 同时指定浏览器 URL 里的 repo_id（默认 local/sim）
./run.sh /path/to/your_dataset my_org/my_dataset
```

脚本会校验目录是否是合法 LeRobot 数据集、启动容器，并打印访问地址，例如：

```
http://localhost:7860/local/sim/0
```

停止：

```bash
docker compose down
```

## 也可以直接用 docker compose

```bash
# 通过环境变量指定数据集目录
DATASET_DIR=/path/to/your_dataset docker compose up --build -d
# 浏览器打开 http://localhost:7860/local/sim/0
```

或拷贝 `.env.example` 为 `.env` 并修改后，直接 `docker compose up --build -d`。

可配置项（见 `.env.example`）：

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `DATASET_DIR` | `./data/output/lerobot` | 待可视化的数据集目录 |
| `REPO_ID` | `local/sim` | 浏览器 URL 里的 `<org>/<dataset>`，可任填，保持一致即可 |
| `VIZ_PORT` | `7860` | 可视化器端口（运行期生效，改了无需 rebuild） |

## 工作原理

```
<your_dataset>  (LeRobot v2.1: parquet + mp4 + meta/info.json)
   │  只读挂载到容器
   ▼
① fileserver (nginx, :8082)
   按 HF Hub URL 结构暴露数据集：/<org>/<dataset>/resolve/main/<path>
   ▼
② visualizer (:7860, Next.js)
   DATASET_URL=http://localhost:8082
   浏览器打开 http://localhost:7860/<REPO_ID>/0
```

两个关键点：

1. **必须是视频数据集**。该可视化器明确拒绝纯图像数据集
   （`"Only videos datasets are supported"`），数据集导出时需把相机帧编码成 mp4，
   并在 `info.json` 写入 `video_path` / `data_path` / `chunks_size` / `splits` 等完整 v2.1 字段。
2. **用 host 网络**。可视化器服务端取 `info.json`/parquet、浏览器客户端取 mp4，用同一个
   `http://localhost:8082` 才不会出现主机名不一致。host 网络仅在 Linux 按预期工作。

## 文件说明

| 文件 | 作用 |
| --- | --- |
| `run.sh` | 便捷启动脚本：校验数据集目录、起容器、打印访问地址 |
| `docker-compose.yml` | 编排 nginx + 可视化器，使用 host 网络，数据目录由 `DATASET_DIR` 指定 |
| `Dockerfile` | 构建时 `git clone` 官方 Space 源码并用 bun 构建 |
| `nginx.conf` | 把本地数据集映射成 HF Hub 风格 URL + 开启 CORS / range |
| `.env.example` | 可配置项模板，拷贝为 `.env` 使用 |

## 常见问题

- **打开后报 "Only videos datasets are supported"**：数据集是纯图像而非视频，导出时需要用
  `--use-videos` 之类的选项重新生成带 mp4 的数据集。
- **视频不播 / 拖动卡住**：确认 `<dataset>/videos/...` 下确实有 mp4，且 `info.json` 里的 `fps`
  与视频帧率一致，否则视频与曲线不同步。
- **目录校验不通过**：确认传入的目录下存在 `meta/info.json`。
- **端口占用**：可视化器默认 7860（改 `VIZ_PORT` 即可），数据服务默认 8082
  （8082 在构建期内联进前端，若要改需同步改 `docker-compose.yml` 的 `DATASET_URL`、
  `nginx.conf` 的 `listen` 并重新 build）。
- **`localhost` 不通**：host 网络是 Linux 特性；macOS/Windows 上需另行配置（把数据集传到
  HF   Hub 后用线上 Space 反而更简单）。
