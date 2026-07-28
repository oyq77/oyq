# 角色建模替换记录

## 2026-07-27 手绘裁剪建模替换

本次按用户确认口径执行：现有角色建模全部替换为从 `prd/allPlayerDraw.jpg` 截取出的手绘建模；以前生成的角色建模批次已从资产库索引移除，并删除对应文件目录。

### 当前生效资产

| 项目 | 内容 |
|---|---|
| 当前批次 | `oyq-current-handdrawn-crops-batch-006` |
| 角色数量 | 52 |
| 本地资产目录 | `art_library/02_concepts/pixel_assets/current_handdrawn_crops/` |
| Gorest 预览目录 | `tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_current_handdrawn_crops/` |
| 资产索引 | `tools/external/gorest-2d-animation-spritesheet-generator/public/generated/game_asset_library.json` |
| 当前显示图 | `model_only/*.png` |
| 可追溯参考图 | `with_labels/*.png` |
| 源裁剪清单 | `prd/character_handdrawn_crops/manifest.json` |

### 已删除旧角色建模批次

| 批次 | 本地目录 | Gorest 目录 |
|---|---|---|
| Gorest 原型批次 | `art_library/02_concepts/pixel_assets/p0/` | `public/generated/oyq_all_characters_gorest/` |
| P0 精修批次 | `art_library/02_concepts/pixel_assets/p0_refined/` | `public/generated/oyq_p0_refined_pixel/` |
| 建模优化批次 | `art_library/02_concepts/pixel_assets/all_characters_model_optimized/` | `public/generated/oyq_all_characters_model_optimized/` |
| 手绘风批次 | `art_library/02_concepts/pixel_assets/all_characters_handdrawn_style/` | `public/generated/oyq_all_characters_handdrawn_style/` |
| 细节增强批次 | `art_library/02_concepts/pixel_assets/all_characters_handdrawn_detailed/` | `public/generated/oyq_all_characters_handdrawn_detailed/` |
| 非主角重绘批次 | `art_library/02_concepts/pixel_assets/nonplayer_redesigned_handdrawn/` | `public/generated/oyq_nonplayer_redesigned_handdrawn/` |

### 验收口径

- 前端资产库只保留 `oyq-current-handdrawn-crops-batch-006` 作为当前角色建模批次。
- 旧批次目录不再存在。
- `prd/character_handdrawn_crops/` 保留为源裁剪与审计记录，不属于旧生成建模。
- 当前批次仍是静态手绘建模裁剪图；后续若要进入游戏实装，需要继续制作透明清稿、上色、动作帧和 Godot 导入配置。
