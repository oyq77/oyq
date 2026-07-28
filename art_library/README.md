# 《残烬回响》美术资源库

> 用途：集中管理绘制、建模、贴图、UI、特效、Steam宣传素材的参考、源文件、授权记录和已确认资源。  
> 原则：只把可商用、可追踪、可二次加工的资源放入正式流程。

## 目录说明

| 目录 | 用途 |
|------|------|
| 01_references | 只做视觉参考，不直接进入游戏 |
| 02_cc0_assets | CC0或明确可商用素材，优先放 Kenney、Poly Haven、ambientCG |
| 03_materials_models | Blender源文件、PBR材质、HDRI、渲染转2D精灵 |
| 04_fonts_ui | 字体、UI参考、图标参考 |
| 05_ai_prompts | AI生成提示词、批次提示、反向提示 |
| 06_license_records | 授权登记表和使用规则 |
| 07_selected_for_godot | 已确认、准备导入Godot的素材 |
| 99_rejected | 废稿和弃用素材，保留原因避免重复选择 |

## 推荐素材来源

| 来源 | 推荐用途 | 授权处理 |
|------|----------|----------|
| Kenney Assets | 原型素材、UI、图标、基础场景模块 | 记录资源页URL和许可 |
| Poly Haven | HDRI、材质、3D参考模型 | 记录资源页URL和许可 |
| ambientCG | PBR贴图、石头、金属、布料、墙体 | 记录资源页URL和许可 |
| OpenGameArt | 补充特效、临时素材、音频 | 逐个素材检查许可 |
| itch.io / GameDev Market / CraftPix | 付费或免费补充包 | 必须保留购买/许可记录 |
| Noto Fonts | 中文UI和正文显示 | 记录字体版本和许可 |

## 进入 Godot 前必须满足

- 已登记到 `06_license_records/license_register.csv`。
- 状态已进入“已确认”。
- 文件名符合 `artDetailprd.md` 的命名规范。
- 尺寸、透明背景、锚点、帧数与 `artDetailprd.md` 对齐。
- 放入 `07_selected_for_godot` 后再导入项目正式 `Assets` 目录。

## P0 优先采集顺序

1. 主角烬：剪影、斗篷、蓝焰、细剑、动作参考。
2. 灰烬墓地：墓碑、枯草、破石、灰雾、火塔剪影。
3. 哭泣洞穴：水晶、湿岩、钟乳石、蓝色发光材质。
4. P0敌人：灰烬爬虫、灰烬飞蛾、洞穴蝙蝠、结晶蜘蛛、守墓石像鬼。
5. Boss 001：结晶守卫的水晶装甲、突刺、护盾和死亡破碎参考。
6. HUD与基础UI：HP条、能量条、Boss血条、按钮三态、小地图框。
7. P0特效：斩击、命中火花、冲刺残影、拾取粒子、蓝焰回复。

## 开源生产管线

| 文档 | 用途 |
|------|------|
| `openSourceArtPipeline.md` | 本机绘制/建模 + 外部GPU生成 + Godot导入的总流程 |
| `comfyui_workflow_plan.md` | ComfyUI 生成候选图后的回收和记录规则 |
| `freeToolInstallPlan.md` | Blender、Krita、Inkscape、GIMP 等免费工具安装计划 |
