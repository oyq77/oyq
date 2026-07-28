# 美术资源采集计划

> 本文档用于指导资源查找、下载、筛选、登记和导入。生产状态以 `prd/art/artProductionPlan.md` 为准。

## 采集流程

| 步骤 | 操作 | 输出 |
|------|------|------|
| 1 | 查找参考或可用素材 | 候选URL、截图、备注 |
| 2 | 判断授权 | 许可证、作者、署名要求 |
| 3 | 放入对应目录 | 原始文件或参考图 |
| 4 | 登记授权 | `06_license_records/license_register.csv` |
| 5 | 生成/绘制/建模 | 源文件、导出图、候选稿 |
| 6 | 用户选稿 | 状态改为“已确认” |
| 7 | 整理导入版 | 放入 `07_selected_for_godot` |
| 8 | Godot场景验证 | 状态改为“已验收” |

## P0 资源采集清单

| 资产组 | 需要准备 | 推荐来源 | 存放目录 |
|--------|----------|----------|----------|
| CHR_PLR_001 | 斗篷、蓝焰、细剑、动作姿势参考 | 自绘/AI生成/雕塑参考 | 01_references/character |
| TLS_GRAVEYARD | 墓碑、石砖、枯草、灰烬堆 | Kenney/ambientCG/自绘 | 01_references/graveyard |
| BG_GRAVEYARD | 远山、废墟、枯树、火塔剪影 | 自绘/AI生成/公开参考 | 01_references/graveyard |
| TLS_CAVE | 水晶、湿岩、钟乳石、尖刺 | Kenney/ambientCG/自绘 | 01_references/cave |
| BG_CAVE | 暗蓝洞穴、水晶光点、洞壁层次 | 自绘/AI生成/公开参考 | 01_references/cave |
| ENM_NML_001~004 | 小型敌人剪影和动作参考 | 自绘/AI生成/Kenney占位 | 01_references/character |
| ENM_ELT_001 | 石像鬼剪影、爪击、俯冲参考 | 自绘/AI生成/雕塑参考 | 01_references/character |
| BOSS_001 | 水晶守卫、水晶突刺、护盾参考 | 自绘/AI生成/3D块面参考 | 01_references/cave |
| UI_HUD_P0 | 血条、能量条、Boss血条、按钮三态 | 自绘/Noto/Kenney UI参考 | 04_fonts_ui/ui_refs |
| VFX_P0 | 斩击、火花、冲刺残影、拾取粒子 | 自绘/AI生成/OpenGameArt CC0 | 01_references/vfx |

## 资源筛选标准

- 风格接近“手绘黑暗哥特 + 蓝焰/灰烬”，不选过度卡通、赛博、写实照片感素材。
- 角色剪影优先，缩小到游戏内尺寸后仍能辨认。
- 场景素材必须能拆成前景、中景、远景或Tileset模块。
- UI素材必须能在 1920x1080 与 1280x720 下保持可读。
- 任何来源不明、授权不清、带水印、平台禁止商用的素材只允许放入 `99_rejected` 或不保存。

## 命名建议

```text
[来源]_[区域或类型]_[用途]_[序号]

kenney_graveyard_tile_ref_001.png
ambientcg_obsidian_material_001.zip
ai_player_jin_concept_001.png
polyhaven_cave_hdri_001.hdr
```
