# Gorest 全角色基础生成记录

> 批次：`oyq-all-characters-gorest-batch-001`  
> 生成日期：2026-07-24  
> 生成工具：`tools/art_generation/generate_all_characters_gorest_batch.mjs`  
> 接入位置：`tools/external/gorest-2d-animation-spritesheet-generator/public/generated/game_asset_library.json`

---

## 一、生成范围

本批次已为 51 个角色单位生成 Gorest 可读取的 16 帧基础 spritesheet：

| 分类 | 数量 | 范围 |
|------|------|------|
| 主角 | 1 | `CHR_PLR_001` |
| 普通敌人 | 26 | `ENM_NML_001` ~ `ENM_NML_026` |
| 精英敌人 | 12 | `ENM_ELT_001` ~ `ENM_ELT_012` |
| Boss | 8 | `BOSS_001` ~ `BOSS_006`、`BOSS_H01`、`BOSS_H02` |
| NPC | 4 | `NPC_ED`、`NPC_AYLA`、`NPC_MIRA`、`NPC_SAYEN` |
| 合计 | 51 | 全角色基础包 |

---

## 二、输出位置

| 文件 | 路径 |
|------|------|
| PNG spritesheet 目录 | `tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_all_characters_gorest/` |
| 批次 manifest | `tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_all_characters_gorest/oyq_all_characters_gorest_manifest.json` |
| Gorest 资产库 | `tools/external/gorest-2d-animation-spritesheet-generator/public/generated/game_asset_library.json` |

每个角色均注册了：

- `spritesheetPng`
- `frames` SVG 切片
- `animations[0]` idle loop
- `defaultAnimationId`
- `binding`
- `oyq.godotTarget`
- `oyq.targetFrameSize`

---

## 三、质量口径

本批次是“全角色 Gorest 原型基准包”，用途是快速建立：

- 透明背景
- 统一 4×4 / 16 帧结构
- 固定 frame size / sheet size
- Godot 目标导入路径
- Gorest 资产库索引
- 后续手工精修入口

它不是最终美术。所有批次资产均标记：

`prototype_generated_needs_artist_paintover`

最终进入 Godot 前，必须用 Pixelorama / LibreSprite 逐个精修轮廓、细节、动作帧和调色板。

---

## 四、下一步优先级

| 优先级 | 资产 | 动作 |
|------|------|------|
| P0-1 | `CHR_PLR_001` | 用已确认参考图精修主角完整动作 |
| P0-2 | `ENM_NML_001` ~ `ENM_NML_004` | 精修灰烬墓地/哭泣洞穴普通敌人 |
| P0-3 | `ENM_ELT_001` | 精修守墓石像鬼 |
| P0-4 | `BOSS_001` | 重绘结晶守卫阶段1待机和攻击关键帧 |
| P0-5 | `NPC_ED` | 精修场景精灵和对话头像 |

---

## 五、P0 精修候选批次

> 批次：`oyq-p0-refined-pixel-batch-001`  
> 生成日期：2026-07-24  
> 生成工具：`tools/art_generation/refine_p0_pixel_sprites.mjs`  
> 本地资产位置：`art_library/02_concepts/pixel_assets/p0_refined/`  
> Gorest 接入位置：`tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_p0_refined_pixel/`

本批次从 P0 垂直切片优先级开始，已生成 8 个 LibreSprite / Pixelorama 可继续精修的透明背景 PNG spritesheet，并注册进 Gorest 资产库：

| 资产ID | 名称 | 帧数 | 状态 | 下一步 |
|--------|------|------|------|--------|
| `CHR_PLR_001` | 主角烬 | 8帧待机 | 待选稿 | 确认视觉后补完整动作组 |
| `ENM_NML_001` | 灰烬爬虫 | 8帧待机 | 待选稿 | 补移动、攻击、受击、死亡 |
| `ENM_NML_002` | 灰烬飞蛾 | 8帧待机 | 待选稿 | 补飞行、俯冲、受击、死亡 |
| `ENM_NML_003` | 洞穴蝙蝠 | 8帧待机 | 待选稿 | 补飞行、扑击、受击、死亡 |
| `ENM_NML_004` | 结晶蜘蛛 | 8帧待机 | 待选稿 | 补爬行、跳扑、受击、死亡 |
| `ENM_ELT_001` | 守墓石像鬼 | 8帧待机 | 待选稿 | 补爪击、俯冲、破防、死亡 |
| `BOSS_001` | 结晶守卫 | 8帧待机 | 待选稿 | 拆阶段1/阶段2攻击关键帧 |
| `NPC_ED` | 艾德 | 8帧待机 | 待选稿 | 补头像、锻造动作、交互表情 |

校验结果：8 个 spritesheet 均通过 LibreSprite 批处理回读和重新导出，透明背景角点 alpha 为 0。该批次是“精修候选稿”，不是最终确认稿。

---

## 六、全角色建模优化批次

> 批次：`oyq-all-characters-model-optimized-batch-002`  
> 生成日期：2026-07-24  
> 生成工具：`tools/art_generation/optimize_all_character_pixel_models.mjs`  
> 本地资产位置：`art_library/02_concepts/pixel_assets/all_characters_model_optimized/`  
> Gorest 接入位置：`tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_all_characters_model_optimized/`

本批次针对用户反馈的“块状堆叠角色建模”问题，对 51 个角色单位全部重出 8 帧待机建模候选稿。新口径如下：

| 类别 | 数量 | 优化方向 |
|------|------|----------|
| 主角 | 1 | 统一为暗色兜帽、披风、蓝焰核心、细剑剪影 |
| 普通敌人 | 26 | 按爬虫、飞行、史莱姆、鼠、元素、书页、幽影等类型重画外形 |
| 精英敌人 | 12 | 强化高辨识轮廓和区域材质特征 |
| Boss | 8 | 为龙、巨像、始焰化身、知识吞噬者等建立大型剪影 |
| NPC | 4 | 统一为兜帽/职业符号/蓝焰核心的角色风格 |

质量口径：

- 去掉早期“几何块堆叠”的方形拼装感
- 每个角色使用透明 PNG spritesheet
- 每个角色输出独立 frames、spritesheet 和 JSON 元数据
- 已注册到 Gorest 资产库，并排在旧原型批次之前
- 仍属于待选稿，确认后才进入完整动作、Godot 导入和验收

预览图：`art_library/02_concepts/pixel_assets/all_characters_model_optimized/all_characters_model_optimized_contact_sheet.png`

---

## 七、全角色手绘风优化批次

> 批次：`oyq-all-characters-handdrawn-style-batch-003`  
> 生成日期：2026-07-24  
> 生成工具：`tools/art_generation/apply_handdrawn_style_to_character_models.mjs`  
> 源批次：`oyq-all-characters-model-optimized-batch-002`  
> 本地资产位置：`art_library/02_concepts/pixel_assets/all_characters_handdrawn_style/`  
> Gorest 接入位置：`tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_all_characters_handdrawn_style/`

本批次继续向用户参考图方向优化，重点增加手绘风特征：

| 手绘特征 | 实现方式 |
|----------|----------|
| 不规则轮廓 | 对透明边缘做轻微破边和外扩，不再保持过度平滑的几何边 |
| 笔触纹理 | 在可见像素内加入局部明暗噪声和短笔刷痕迹 |
| 线条宽度变化 | 外轮廓按局部随机权重加粗或变浅，避免均匀描边 |
| 边缘粗糙感 | 对边缘 alpha、暗部和外侧墨线做非均匀处理 |

质量口径：

- 51 个角色单位全部生成 8 帧待机手绘风候选稿
- 保持原 spritesheet 帧格、透明背景、底部根锚点和 Gorest 元数据
- 已通过 LibreSprite 批处理回读与重新导出
- 该批次排在 Gorest 资产库最前，作为当前优先选稿版本
- 仍属于待选稿，确认后再进入完整动作、Godot 导入和验收

预览图：`art_library/02_concepts/pixel_assets/all_characters_handdrawn_style/all_characters_handdrawn_style_contact_sheet.png`

---

## 八、全角色手绘细节增强批次

> 批次：`oyq-all-characters-handdrawn-detailed-batch-004`  
> 生成日期：2026-07-24  
> 生成工具：`tools/art_generation/add_fine_detail_to_handdrawn_characters.mjs`  
> 源批次：`oyq-all-characters-handdrawn-style-batch-003`  
> 本地资产位置：`art_library/02_concepts/pixel_assets/all_characters_handdrawn_detailed/`  
> Gorest 接入位置：`tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_all_characters_handdrawn_detailed/`

本批次在已接受的手绘风方向上继续提高细节密度，不改变基础剪影和帧格：

| 类别 | 细节增强 |
|------|----------|
| 主角/NPC/人形 | 兜帽边线、披风缝线、布料折痕、胸口核心符号、斗篷破口 |
| 虫类/爬行敌人 | 体节线、背部划痕、头部光点、腿部暗线 |
| 飞行敌人 | 翼脉、翼膜破损、角/头部高光 |
| 结晶/装甲单位 | 晶体切面、甲片裂纹、核心高光 |
| 书页/知识类 | 页面纹线、中心符号、边缘墨痕 |
| Boss | 大面积材质纹理、裂纹、饰片、核心和轮廓强调 |

校验结果：

- 51 个 spritesheet 尺寸与透明角点检查通过
- 51 个 spritesheet 均通过 LibreSprite 批处理回读与重新导出
- 已注册到 Gorest 资产库，作为当前最优先的角色候选批次

预览图：`art_library/02_concepts/pixel_assets/all_characters_handdrawn_detailed/all_characters_handdrawn_detailed_contact_sheet.png`

---

## 九、非主角重绘手绘统一批次

> 批次：`oyq-nonplayer-redesigned-handdrawn-batch-005`  
> 生成日期：2026-07-24  
> 生成工具：`tools/art_generation/regenerate_nonplayer_handdrawn_models_from_refs.mjs`  
> 源批次：`oyq-all-characters-handdrawn-detailed-batch-004`  
> 本地资产位置：`art_library/02_concepts/pixel_assets/nonplayer_redesigned_handdrawn/`  
> Gorest 接入位置：`tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_nonplayer_redesigned_handdrawn/`

本批次执行用户最新口径：**保留 `CHR_PLR_001` 主角建模，其余角色全部重新生成**。重绘参考来自 2026-07-24 用户提供的 Boss 图鉴、NPC 图鉴、敌人图鉴三张视觉参考，并已归档到：

`art_library/01_references/user_visual_refs/2026-07-24_nonplayer_redesign/`

| 类别 | 数量 | 处理方式 |
|------|------|----------|
| 主角 | 1 | `CHR_PLR_001` 直接保留上一批已接受的手绘细节版，不改动模型 |
| 普通敌人 | 26 | 按敌人图鉴风格重绘为小体型手绘像素剪影 |
| 精英敌人 | 12 | 强化区域符号、职业/怪物轮廓和发光核心 |
| Boss | 8 | 按参考图重绘结晶、熔炉、狂风、知识、薪王、始焰、灰烬龙、虚空核心 |
| NPC | 4 | 修正身份为守墓人埃德、铁匠艾拉、流浪商人米拉、图书管理员赛恩 |
| 合计 | 51 | 1 个保留，50 个重绘 |

输出预览：

- 全角色总览：`art_library/02_concepts/pixel_assets/nonplayer_redesigned_handdrawn/nonplayer_redesigned_handdrawn_contact_sheet.png`
- Boss/NPC 大预览：`art_library/02_concepts/pixel_assets/nonplayer_redesigned_handdrawn/nonplayer_redesigned_boss_npc_contact_sheet.png`
- 敌人总览：`art_library/02_concepts/pixel_assets/nonplayer_redesigned_handdrawn/nonplayer_redesigned_enemy_contact_sheet.png`

质量口径：

- 不再对旧块状模型做简单滤镜，而是按类型重新绘制结构。
- 使用不规则轮廓、手绘像素笔触、非均匀描边和透明背景。
- 保持 Gorest/Godot 可用的 frame grid、spritesheet 尺寸和底部根锚点。
- 当前仍为“待选稿”，确认后再进入完整动作组、头像、特效、Godot 导入与验收。

校验结果：

- 51 个 spritesheet 尺寸与透明角点检查通过。
- 51 个 spritesheet 均通过 LibreSprite 批处理回读与重新导出。
- Gorest manifest 可通过 `http://localhost:3000/generated/oyq_nonplayer_redesigned_handdrawn/nonplayer_redesigned_handdrawn_manifest.json` 访问。
- `game_asset_library.json` 已登记 51 条 `oyq-nonplayer-redesigned-handdrawn-batch-005` 资产。
- Gorest 前端 `npm run lint` 与 `npm run build` 通过；构建仅保留 Vite 大 chunk 提示。
