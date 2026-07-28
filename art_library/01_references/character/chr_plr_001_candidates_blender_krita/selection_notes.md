# CHR_PLR_001 主角烬候选概念图选稿说明

> 批次：2026-07-24 Blender/Krita 开源流程第 1 批  
> 状态：已降级为技术验证稿  
> 用途：决定主角烬的剪影、情绪、道具符号和后续精灵拆帧方向  
> 注意：本批为概念候选，不是最终可导入 Godot 的角色动画资源

---

## 2026-07-24 口径更新

用户已提供新的审美参考：`art_library/01_references/character/chr_plr_001_style_refs/chr_plr_001_style_reference_dark_hooded_pixel.jpg`。

后续主角烬统一改为暗黑像素、破损兜帽斗篷、蓝色胸焰、两点蓝眼、细剑、48×80 精灵规格方向。本批 Blender 候选只保留为 Blender/Krita 流程验证，不再作为最终选稿方向。

---

## 候选 01：灰烬打工人 / Compact Silhouette

- 文件：`chr_plr_001_blender_candidate_01_compact_silhouette.png`
- Krita 源：`chr_plr_001_blender_candidate_01_compact_silhouette.kra`
- Blender 源：`art_library/03_materials_models/blender_sources/chr_plr_001_candidates/chr_plr_001_blender_candidate_01_compact_silhouette.blend`
- 核心识别：背包、工牌、短剑、暖色胸焰。
- 适合方向：更贴近当代打工人的疲惫感和现实共鸣，适合作为“普通人被迫成为英雄”的主角。
- 风险：战斗幻想感较弱，需要在后续修稿中强化武器、破损斗篷和受压迫感。

## 候选 02：余烬骑士 / Ash Knight

- 文件：`chr_plr_001_blender_candidate_02_ash_knight.png`
- Krita 源：`chr_plr_001_blender_candidate_02_ash_knight.kra`
- Blender 源：`art_library/03_materials_models/blender_sources/chr_plr_001_candidates/chr_plr_001_blender_candidate_02_ash_knight.blend`
- 核心识别：肩甲、断盾、长剑、暖焰裂痕。
- 适合方向：动作银河恶魔城的战斗气质最直接，便于做攻击、格挡、受击等动作。
- 风险：现实共鸣较弱，容易变成常规奇幻骑士，需要保留“被工作/责任压垮”的现代符号。

## 候选 03：蓝焰记录者 / Blue Flame Bearer

- 文件：`chr_plr_001_blender_candidate_03_blue_flame_bearer.png`
- Krita 源：`chr_plr_001_blender_candidate_03_blue_flame_bearer.kra`
- Blender 源：`art_library/03_materials_models/blender_sources/chr_plr_001_candidates/chr_plr_001_blender_candidate_03_blue_flame_bearer.blend`
- 核心识别：蓝焰、书袋、浮动记忆碎片、玻璃剑。
- 适合方向：最贴合“残烬回响”的记忆、回溯、精神疲惫主题，也方便连接深渊图书馆、记忆回廊等章节。
- 风险：蓝色主导较强，需要在后续修稿中加入少量暖色余烬，避免主角与冷色区域背景融在一起。

---

## 建议选稿判断

| 目标 | 推荐候选 |
|------|----------|
| 现实共鸣最强 | 候选 01 |
| 战斗辨识最强 | 候选 02 |
| 剧本主题最强 | 候选 03 |

我的建议：以候选 03 作为主方向，吸收候选 01 的工牌/背包现实符号，再保留候选 02 的武器比例和受击轮廓。

## 选定后下一步

1. 在 Krita 中完成选定方案的正面、侧面、背面三视图。
2. 拆成 48x80 或 64x96 的游戏内精灵基准尺寸。
3. 制作 P0 动作：idle、run、jump、fall、attack_01、attack_02、hurt、death、interact。
4. 为每组动作补 anchor、hurtbox、hitbox 草案。
