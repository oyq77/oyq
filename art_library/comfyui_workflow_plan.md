# ComfyUI 工作流计划

> 用途：在外部 GPU 或云端 ComfyUI 中生成候选美术，再回收到本地资源库。

## 一、文件回收规则

每次 ComfyUI 生成一个资产候选批次，都创建：

```text
art_library/01_references/[type]/[asset_id]_candidates/YYYYMMDD_batch_01/
├── images/
├── workflow.json
├── prompt.txt
├── model_info.txt
├── license_note.txt
└── selection_notes.md
```

## 二、模型记录模板

```text
model_name:
model_url:
model_license:
vae:
lora:
controlnet:
seed:
sampler:
steps:
cfg:
resolution:
commercial_use_checked: yes/no
notes:
```

## 三、CHR_PLR_001 工作流建议

| 节点 | 建议 |
|------|------|
| Base Model | FLUX.1-schnell 或 SDXL |
| Resolution | 1024x1536 |
| Batch | 4 |
| Style | hand-painted dark gothic 2D game concept |
| Negative | watermark, text, logo, photorealistic face, cyberpunk, chibi |
| 后处理 | 选稿后在 Krita 手绘统一风格 |

## 四、灰烬墓地工作流建议

| 节点 | 建议 |
|------|------|
| Base Model | SDXL 或 FLUX.1-schnell |
| Resolution | 1536x1024 |
| Batch | 4 |
| Style | hand-painted 2D parallax background |
| 输出 | 背景概念，不直接作为最终分层图 |

## 五、回收后本地操作

1. 把输出文件复制回 `art_library/01_references`。
2. 登记授权与模型信息到 `license_register.csv`。
3. 将生产看板状态改为“待选稿”。
4. 用户确认后改为“已确认”。
5. 在 Krita/Blender 中整理成正式资源。
