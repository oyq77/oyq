# 《残烬回响》美术资产生产进度表

> 文档类型：轻量生产看板  
> 关联文档：artDetailprd.md  
> 用途：追踪每个美术资产从生成到导入 Godot 的状态  
> 更新规则：每次完成素材生成、选稿、确认、导入或验收后更新本表

---

## 一、状态定义

| 状态 | 含义 | 进入条件 |
|------|------|----------|
| 未开始 | 还没有生成或绘制 | 资产仅存在于清单中 |
| 生成中 | 正在由 Codex/AI/美术生产 | 已开始出图、拆帧或绘制 |
| 待选稿 | 已有候选图，等待用户选择 | 至少有1个候选版本 |
| 已确认 | 用户已确认最终视觉 | 选稿通过，可进入切图/整理 |
| 已导入 Godot | 已放入项目资源目录并配置导入 | Godot 能识别资源 |
| 已验收 | 已在场景中测试通过 | 尺寸、锚点、动画、显示效果均通过 |

---

## 二、优先级批次

| 批次 | 目标 | 说明 |
|------|------|------|
| P0 | 垂直切片 | 灰烬墓地 + 哭泣洞穴 + 主角 + 1 Boss + 基础HUD |
| P1 | Alpha | 熔炉之城、灰烬高塔、深渊图书馆主要资产 |
| P2 | Beta | 记忆回廊、始焰核心、隐藏内容、完整UI/VFX |
| P3 | 发行前 | Steam素材、成就图标、最终宣传图、细节打磨 |

---

## 三、P0 垂直切片资产

### 3.1 主角

| 资产ID | 名称 | 类型 | 数量 | 状态 | 备注 |
|--------|------|------|------|------|------|
| CHR_PLR_001 | 主角烬完整P0动作 | 角色动画 | 9组/约58帧 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，去除块状堆叠，统一为兜帽披风+蓝焰核心剪影；待确认后补齐移动、攻击、受击、死亡等完整动作 |
| VFX_PLR_CORE | 主角核心发光层 | 角色特效 | 1组 | 未开始 | 胸口蓝焰、眼睛光点、斗篷边缘微光 |

### 3.2 敌人

| 资产ID | 名称 | 类型 | 数量 | 状态 | 备注 |
|--------|------|------|------|------|------|
| ENM_NML_001 | 灰烬爬虫 | 普通敌人 | 5组动画 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，强化节肢/爬行动物剪影；待确认后补移动、攻击、受击、死亡 |
| ENM_NML_002 | 灰烬飞蛾 | 普通敌人 | 4组动画 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，强化翅膀与头部识别；待确认后补飞行、俯冲、受击、死亡 |
| ENM_NML_003 | 洞穴蝙蝠 | 普通敌人 | 4组动画 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，强化翼膜和眼光；待确认后补飞行、扑击、受击、死亡 |
| ENM_NML_004 | 结晶蜘蛛 | 普通敌人 | 5组动画 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，强化结晶背甲和多足轮廓；待确认后补爬行、跳扑、受击、死亡 |
| ENM_ELT_001 | 守墓石像鬼 | 精英敌人 | 6组动画 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，强化翼展、角和石质披挂；待确认后补爪击、俯冲、破防、死亡 |

### 3.3 Boss

| 资产ID | 名称 | 类型 | 数量 | 状态 | 备注 |
|--------|------|------|------|------|------|
| BOSS_001 | 结晶守卫 | Boss | 约140帧 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，强化大型结晶护甲轮廓；待确认后拆阶段1/阶段2攻击关键帧与 hitbox/hurtbox JSON |
| VFX_BOSS_001 | 结晶守卫专属特效 | Boss特效 | 3-5组 | 未开始 | 水晶突刺、水晶雨、水晶护盾破裂 |

### 3.4 NPC

| 资产ID | 名称 | 类型 | 数量 | 状态 | 备注 |
|--------|------|------|------|------|------|
| NPC_ED | 艾德 | NPC | 约32帧+3张头像 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，强化锻造师披风、工具和蓝焰核心；待确认后补对话头像、锻造动作和交互表情 |

### 3.5 场景与背景

| 资产ID | 名称 | 类型 | 数量 | 状态 | 备注 |
|--------|------|------|------|------|------|
| TLS_GRAVEYARD | 灰烬墓地 Tileset | Tileset | 约22块 | 未开始 | 地表、平台、墙体、转角、墓碑装饰 |
| TLS_CAVE | 哭泣洞穴 Tileset | Tileset | 约25块 | 未开始 | 岩石、水晶平台、尖刺、洞壁装饰 |
| BG_GRAVEYARD | 灰烬墓地背景 | 背景图层 | 5层 | 未开始 | 天空、远景、中景、近景、前景 |
| BG_CAVE | 哭泣洞穴背景 | 背景图层 | 4层 | 未开始 | 远景、中景、近景、前景 |

### 3.6 图标、UI 与特效

| 资产ID | 名称 | 类型 | 数量 | 状态 | 备注 |
|--------|------|------|------|------|------|
| ICO_P0_SET | P0道具图标组 | 图标 | 10个 | 生成中 | 已生成6个 SVG：余烬、远古余烬、生命碎片、能量碎片、生命药水、能量药水；剩余4个待补 |
| UI_HUD_P0 | P0 HUD组件 | UI | 15个 | 未开始 | HP条、能量条、Boss血条、小地图、按钮三态等 |
| VFX_SLASH_01 | 攻击挥砍1 | 特效 | 6帧 | 未开始 | 第1击刀光 |
| VFX_SLASH_02 | 攻击挥砍2 | 特效 | 6帧 | 未开始 | 可先做占位，P1打磨 |
| VFX_SLASH_03 | 攻击挥砍3 | 特效 | 8帧 | 未开始 | 可先做占位，P1打磨 |
| VFX_HIT_SPARK | 命中火花 | 特效 | 6帧 | 未开始 | 白金粒子爆散 |
| VFX_DASH_TRAIL | 冲刺轨迹 | 特效 | 8帧 | 未开始 | 水平拖尾 |
| VFX_DASH_GHOST | 冲刺残影 | 特效 | 4帧 | 未开始 | 主角剪影透明度递减 |
| VFX_JUMP_DOUBLE | 二段跳气旋 | 特效 | 6帧 | 未开始 | 脚下风旋 |
| VFX_DEATH_PARTICLES | 死亡粒子 | 特效 | 10帧 | 未开始 | 蓝色光点消散 |
| VFX_SAVE_HEAL | 存档回复 | 特效 | 8帧 | 未开始 | 蓝色火焰光环 |
| VFX_ITEM_PICKUP | 拾取物品 | 特效 | 6帧 | 未开始 | 金色光点飞向玩家 |
| VFX_CINDER_PICKUP | 余烬拾取 | 特效 | 4帧 | 未开始 | 橙色粒子吸入 |
| SHD_HURT_FLASH | 受击闪白 | Shader | 1个 | 未开始 | 代码实现，需实机场景验证 |

---

## 四、P1 Alpha 资产

| 资产ID | 名称 | 类型 | 数量 | 状态 | 备注 |
|--------|------|------|------|------|------|
| ENM_NML_005~012 | P1普通敌人组 | 普通敌人 | 8种 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，去除块状堆叠；需逐个确认后补完整动作 |
| ENM_ELT_002~004 | P1精英敌人组 | 精英敌人 | 3种 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，重绘高辨识剪影；需确认后补攻击关键帧 |
| BOSS_002 | 锻造巨像 | Boss | 约200帧 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，强化熔炉巨像体块与胸口火核；后续需阶段1/阶段2关键帧 |
| BOSS_003 | 狂风之翼 | Boss | 约195帧 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，强化大翼展剪影；后续需飞行与俯冲动作精修 |
| NPC_AYLA | 艾拉 | NPC | 约28帧+3张头像 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet；后续补头像和治疗动作 |
| NPC_MIRA | 米拉 | NPC | 约30帧+3张头像 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet；后续补头像和翻书动作 |
| TLS_FORGE | 熔炉之城 Tileset | Tileset | 约25块 | 未开始 | 金属、管道、熔岩 |
| TLS_TOWER | 灰烬高塔 Tileset | Tileset | 约25块 | 未开始 | 高塔、风场、碎瓦 |
| TLS_LIBRARY | 深渊图书馆 Tileset | Tileset | 约25块 | 未开始 | 书架、淹水、墨迹 |
| BG_FORGE | 熔炉之城背景 | 背景图层 | 5层 | 未开始 | 暗红烟云、熔炉塔 |
| BG_TOWER | 灰烬高塔背景 | 背景图层 | 5层 | 未开始 | 高空云海、断塔 |
| BG_LIBRARY | 深渊图书馆背景 | 背景图层 | 4层 | 未开始 | 巨大书架、漂浮书页 |
| ICO_P1_SET | P1技能/地图/护符图标 | 图标 | 20个 | 未开始 | 详见 artDetailprd.md |
| UI_P1_SET | P1菜单与地图UI | UI | 25个 | 未开始 | 物品栏、地图、对话、设置 |
| VFX_P1_SET | P1技能与环境特效 | 特效 | 约130帧 | 未开始 | 烈焰斩、护盾、熔炉火星等 |

---

## 五、P2 Beta 资产

| 资产ID | 名称 | 类型 | 数量 | 状态 | 备注 |
|--------|------|------|------|------|------|
| ENM_NML_013~026 | P2普通敌人组 | 普通敌人 | 14种 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，按区域重绘剪影；后续逐个确认并补动作 |
| ENM_ELT_005~012 | P2精英敌人组 | 精英敌人 | 8种 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet；后续补攻击关键帧 |
| BOSS_004 | 知识吞噬者 | Boss | 约220帧 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，强化书页/触手轮廓；后续需触手/墨汁机制关键帧 |
| BOSS_005 | 残影薪王 | Boss | 约170帧 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，向主角镜像风格靠拢；后续复用并变体化主角动作 |
| BOSS_006 | 始焰化身 | Boss | 约360帧 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，重绘为暗色人形核心+外焰饰片；后续拆小体型/大体型阶段 |
| BOSS_H01 | 灰烬之龙 | 隐藏Boss | 约280帧 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet，重绘龙体、背刺、翼与吐息点；后续补吐息关键帧 |
| NPC_SAYEN | 赛恩 | NPC | 约28帧+3张头像 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet；后续补显现/消散动作 |
| TLS_MEMORY | 记忆回廊 Shader模块 | Tileset/Shader | 约22块/模块 | 未开始 | 半透明记忆平台 |
| TLS_CORE | 始焰核心 Tileset | Tileset | 约25块 | 未开始 | 黑曜石、蓝焰裂隙 |
| BG_MEMORY | 记忆回廊背景 | 背景图层 | 4层 | 未开始 | 纯白空间、残影、光带 |
| BG_CORE | 始焰核心背景 | 背景图层 | 5层 | 未开始 | 火核、王座、黑曜石 |
| ICO_P2_SET | P2护符/记忆图标 | 图标 | 15个 | 未开始 | 高阶护符与六位薪王记忆 |
| UI_P2_SET | P2结局/存档/辅助UI | UI | 20个 | 未开始 | 主菜单、结局、存档、按键提示 |
| VFX_P2_SET | P2高阶能力与Boss特效 | 特效 | 约120帧 | 未开始 | 传送、虚空弹幕、Boss核心特效 |

---

## 六、P3 发行资产

| 资产ID | 名称 | 类型 | 数量 | 状态 | 备注 |
|--------|------|------|------|------|------|
| BOSS_H02 | 虚空残响 | 隐藏Boss | 约235帧 | 待选稿 | 已生成全角色建模优化版 8帧待机 spritesheet；发行前完整打磨 |
| STM_STORE_SET | Steam商店胶囊图 | 宣传素材 | 8张 | 未开始 | 小胶囊、头部胶囊、主胶囊、竖版、库资产等 |
| STM_SCREENSHOT_01~10 | Steam截图 | 宣传素材 | 10张 | 未开始 | 覆盖7个区域、Boss战、地图和UI |
| STM_ACHIEVEMENT_01~20 | Steam成就图标 | 宣传素材 | 20个 | 未开始 | 与20个成就一一对应 |
| ART_KEY_VISUAL | 主视觉Key Art | 宣传素材 | 1张 | 未开始 | 可复用于商店页、社媒、新闻稿 |

---

## 七、每次更新模板

```markdown
### YYYY-MM-DD 更新记录

- 资产ID：
- 原状态：
- 新状态：
- 文件位置：
- 验收结果：
- 问题/下一步：
```

---

## 八、2026-07-24 更新记录

- 资产ID：全角色 51 个单位
- 原状态：待选稿
- 新状态：待选稿
- 文件位置：`art_library/02_concepts/pixel_assets/nonplayer_redesigned_handdrawn/`
- Gorest 预览位置：`tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_nonplayer_redesigned_handdrawn/`
- 验收结果：已生成 `oyq-nonplayer-redesigned-handdrawn-batch-005`；`CHR_PLR_001` 主角保持上一批模型不变，其余 50 个 Boss/NPC/敌人按用户提供的 Boss 图鉴、NPC 图鉴和敌人图鉴参考重新生成；Gorest manifest 已可访问，资产库已登记 51 条；51 个 spritesheet 通过尺寸/透明角点检查和 LibreSprite 回读导出；`npm run lint`、`npm run build` 通过
- 问题/下一步：作为当前优先待选稿；确认视觉后进入完整动作组、头像、Boss 关键帧、Godot 导入与实机场景验收

---

- 资产ID：全角色 51 个单位
- 原状态：待选稿
- 新状态：待选稿
- 文件位置：`art_library/02_concepts/pixel_assets/all_characters_handdrawn_detailed/`
- Gorest 预览位置：`tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_all_characters_handdrawn_detailed/`
- 验收结果：已生成 `oyq-all-characters-handdrawn-detailed-batch-004`，在手绘风基础上增加兜帽缝线、披风折痕、甲片裂纹、翼脉、虫节、晶体切面和 Boss 饰片；51 个 spritesheet 均通过 LibreSprite 回读导出
- 问题/下一步：作为当前优先待选稿；确认后进入完整动作补帧和 Godot 导入

---

- 资产ID：全角色 51 个单位
- 原状态：待选稿
- 新状态：待选稿
- 文件位置：`art_library/02_concepts/pixel_assets/all_characters_handdrawn_style/`
- Gorest 预览位置：`tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_all_characters_handdrawn_style/`
- 验收结果：已生成 `oyq-all-characters-handdrawn-style-batch-003`，在 `batch-002` 基础上加入不规则轮廓、笔触纹理、线条宽度变化和边缘粗糙感；51 个 spritesheet 均通过 LibreSprite 回读导出
- 问题/下一步：当前仍是 8 帧待机候选稿；确认视觉方向后，优先给 `CHR_PLR_001`、P0敌人、`BOSS_001`、`NPC_ED` 补完整动作组

---

- 资产ID：全角色 51 个单位
- 原状态：生成中/待选稿
- 新状态：待选稿
- 文件位置：`art_library/02_concepts/pixel_assets/all_characters_model_optimized/`
- Gorest 预览位置：`tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_all_characters_model_optimized/`
- 验收结果：已生成 `oyq-all-characters-model-optimized-batch-002`，用于替换早期块状堆叠原型；等待选稿确认
- 问题/下一步：当前仅完成待机建模优化，完整动作组仍需按资产确认后逐个补齐

---

- 资产ID：`CHR_PLR_001`、`ENM_NML_001`、`ENM_NML_002`、`ENM_NML_003`、`ENM_NML_004`、`ENM_ELT_001`、`BOSS_001`、`NPC_ED`
- 原状态：生成中
- 新状态：待选稿
- 文件位置：`art_library/02_concepts/pixel_assets/p0_refined/`
- Gorest 预览位置：`tools/external/gorest-2d-animation-spritesheet-generator/public/generated/oyq_p0_refined_pixel/`
- 验收结果：8个 spritesheet 均通过 LibreSprite 批处理回读与重新导出；透明背景角点 alpha 为 0
- 问题/下一步：等待选稿确认后补齐完整动作组、头像、攻击特效和 Godot 导入配置

---

## 九、当前汇总

| 状态 | 数量 |
|------|------|
| 未开始 | 39 |
| 生成中 | 1 |
| 待选稿 | 22 |
| 已确认 | 0 |
| 已导入 Godot | 0 |
| 已验收 | 0 |

> 初始状态：所有资产均为“未开始”。后续每完成一个资产批次，即同步更新本表。
