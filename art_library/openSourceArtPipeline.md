# 《残烬回响》开源美术生产管线

> 用途：在不充值 OpenAI API 的情况下，用开源工具完成概念图、绘制、建模、贴图、UI、特效和 Godot 导入。  
> 当前机器情况：未检测到 NVIDIA/CUDA；本机适合绘制、建模、整理、导入，不适合本地重度 AI 出图。

---

## 一、推荐总体方案

```text
本机：Blender / Krita / GIMP / Inkscape / Godot
        ↓
外部GPU或云端：ComfyUI / Diffusers / SDXL / FLUX
        ↓
本机资源库：art_library
        ↓
Godot导入与验收
```

### 分工原则

| 环节 | 推荐位置 | 工具 |
|------|----------|------|
| 角色体块建模 | 本机 | Blender |
| 角色手绘覆盖 | 本机 | Krita |
| UI/图标绘制 | 本机 | Inkscape / Krita |
| 贴图和材质整理 | 本机 | Blender / GIMP |
| AI概念图生成 | 外部GPU/云端 | ComfyUI / Diffusers |
| 动画帧整理 | 本机 | Krita / Aseprite替代工具 / Godot |
| Godot导入验收 | 本机 | Godot 4 |

---

## 二、本机可安装工具

| 工具 | 用途 | 优先级 | 说明 |
|------|------|--------|------|
| Blender | 角色/怪物/场景体块建模，渲染2D底稿 | P0 | 用于“立体一点”的角色和Boss底模 |
| Krita | 手绘角色、场景、动画帧 | P0 | 适合手绘风与逐帧动画 |
| GIMP | 图片裁切、通道、透明背景处理 | P1 | 辅助处理 |
| Inkscape | UI、图标、Logo、矢量形状 | P0 | UI资产更稳定 |
| Material Maker | 程序化材质 | P2 | 可选，用于Tileset材质 |
| Godot 4 | 导入、预览、验收 | P0 | 最终以 Godot 场景效果为准 |

### 建议目录对应

| 工具产物 | 存放目录 |
|----------|----------|
| Blender源文件 | `03_materials_models/blender_sources` |
| 材质贴图 | `03_materials_models/materials` |
| HDRI | `03_materials_models/hdri` |
| 3D渲染转精灵底稿 | `03_materials_models/renders_to_sprite` |
| Krita源文件 | `07_selected_for_godot` 对应资产目录旁保留 `.kra` |
| UI矢量源文件 | `04_fonts_ui/ui_refs` 或正式 UI 源文件目录 |

---

## 三、外部 AI 生成方案

### 方案 A：ComfyUI

推荐用于概念图、角色候选图、场景背景、VFX参考。

优点：

- 节点式流程，可复现。
- 适合保存 workflow。
- 社区资源丰富。
- 可以接 SDXL、FLUX、ControlNet、IP-Adapter。

缺点：

- 需要 NVIDIA GPU 或云端环境。
- 模型和插件授权需要自己管理。

建议输出目录：

```text
art_library/01_references/[type]/[asset_id]_candidates/
```

ComfyUI 生成后必须保存：

```text
image.png
workflow.json
prompt.txt
source_model.txt
license_note.txt
```

### 方案 B：Diffusers

推荐用于后续批量化脚本、自动生成多个敌人候选图。

优点：

- Python脚本可控。
- 适合批量资产。
- 便于记录 seed、model、prompt。

缺点：

- 初期配置比 ComfyUI 麻烦。
- 本机无 NVIDIA 时不推荐直接运行。

---

## 四、推荐模型与授权注意

| 模型 | 用途 | 授权注意 | 建议 |
|------|------|----------|------|
| FLUX.1-schnell | 高质量概念图 | Apache 2.0，较友好 | 优先用于角色/场景概念 |
| SDXL Base 1.0 | 通用概念图 | 查看 Stability AI 模型许可 | 可用于场景、Boss、UI参考 |
| SD 1.5 | 轻量生成 | 生态复杂，模型包需逐个看 | 仅用于低成本草图 |
| Civitai LoRA/Checkpoint | 风格增强 | 授权差异大 | 谨慎，必须逐个登记 |

禁止直接进入正式资产的情况：

- 未知作者模型。
- 禁止商用模型。
- 需要署名但未记录署名文本。
- 明显模仿某个现有商业游戏/动漫/角色的模型或LoRA。
- 生成结果包含水印、签名、商标或可识别版权角色。

---

## 五、P0 开源生产流程

### 5.1 主角烬 CHR_PLR_001

```text
1. Blender 搭建低模体块：
   - 头部隐藏在兜帽内
   - 身体瘦小但不是儿童比例
   - 斗篷大轮廓
   - 细剑

2. 渲染 3/4 侧视和纯侧视：
   - 透明背景 PNG
   - 灰阶体块即可

3. Krita 手绘覆盖：
   - 灰烬斗篷
   - 蓝色胸火
   - 两个蓝色眼点
   - 骨白细剑

4. 拆出 P0 动作：
   - 待机
   - 奔跑
   - 起跳
   - 空中
   - 下落
   - 冲刺
   - 第1击
   - 受击
   - 死亡

5. 导出 PNG 序列帧 + Spritesheet + data.json
```

### 5.2 灰烬墓地

```text
1. ambientCG / Poly Haven 查找石头、泥土、破墙材质参考。
2. Blender 搭建墓碑和石块模块。
3. 渲染成灰阶底稿。
4. Krita 手绘成 32x32 Tileset。
5. 导入 Godot TileSet 验证无缝拼接。
```

### 5.3 哭泣洞穴

```text
1. 查找水晶、湿岩、钟乳石参考。
2. Blender 搭建水晶柱和岩壁体块。
3. 使用蓝色发光材质渲染参考。
4. Krita 手绘 32x32 Tileset 和背景分层。
5. Godot 验证平台可读性。
```

### 5.4 UI/HUD

```text
1. Inkscape 绘制血条、能量条、Boss血条和按钮三态。
2. Krita 添加手绘边缘和轻微磨损。
3. 导出透明 PNG。
4. Godot 里验证 1920x1080 与 1280x720 缩放。
```

---

## 六、资源登记要求

每个外部资源、模型、材质、字体、AI生成图都必须登记到：

```text
06_license_records/license_register.csv
```

字段：

```csv
asset_id,name,source,source_url,license,author,attribution_required,usage,downloaded_at,status,notes
```

AI 生成图的 source 建议写：

```text
ComfyUI + model_name
```

notes 里记录：

```text
prompt file, workflow file, seed, model license checked
```

---

## 七、与生产看板联动

生产状态以：

```text
prd/art/artProductionPlan.md
```

为准。

状态推进规则：

| 状态 | 触发条件 |
|------|----------|
| 未开始 | 还没有任何草图或模型 |
| 生成中 | 已开始 Blender/Krita/ComfyUI 制作 |
| 待选稿 | 已输出候选图，等待选择 |
| 已确认 | 用户选定版本 |
| 已导入 Godot | 已放入 Godot 资源目录并配置 |
| 已验收 | 场景中测试通过 |

---

## 八、推荐下一步

优先做 `CHR_PLR_001`：

1. 用 Blender 做灰阶体块。
2. 用 Krita 手绘覆盖。
3. 做 3 张风格候选图。
4. 用户确认 1 张。
5. 再拆 P0 动作帧。

如果暂时没有 Blender/Krita 文件，可以先在 `05_ai_prompts/p0_generation_prompts.md` 中继续完善提示词，等有外部 GPU 或云端 ComfyUI 后批量生成。
