# 方案2：像素资产生产流程

> 适用范围：主角、敌人、NPC、可动画道具  
> 当前基准资产：CHR_PLR_001 / 主角烬  
> 目标工具：免费优先使用 LibreSprite 或 Pixelorama；Krita 仅用于必要手绘精修  
> Godot 导入：PNG 序列帧或横向 spritesheet，Filter=Nearest

---

## 一、当前口径

本项目主角正式从 SVG 静态基准切换为像素序列帧流程。

当前 CHR_PLR_001 的第一批可用产物：

| 类型 | 路径 | 说明 |
|------|------|------|
| 48×80 单帧序列 | `art_library/02_concepts/pixel_assets/p0/characters/CHR_PLR_001/frames_48x80/` | 主角精灵基础尺寸 |
| 64×96 单帧序列 | `art_library/02_concepts/pixel_assets/p0/characters/CHR_PLR_001/canvas_64x96/` | Godot 工作画布，保留特效和动作偏移空间 |
| 48×80 spritesheet | `art_library/02_concepts/pixel_assets/p0/characters/CHR_PLR_001/spritesheets/CHR_PLR_001_IDLE_8f_48x80.png` | 横向 8 帧 |
| 64×96 spritesheet | `art_library/02_concepts/pixel_assets/p0/characters/CHR_PLR_001/spritesheets/CHR_PLR_001_IDLE_8f_64x96.png` | 推荐导入 Godot 的版本 |
| 帧数据 | `art_library/02_concepts/pixel_assets/p0/characters/CHR_PLR_001/CHR_PLR_001_IDLE_8f.spritesheet.json` | hframes=8, vframes=1 |
| 调色板 | `art_library/02_concepts/pixel_assets/p0/characters/CHR_PLR_001/palettes/CHR_PLR_001_Jin_32.gpl` | 32 色限制 |
| 生成脚本 | `tools/art_generation/extract_chr_plr_001_pixel_base.ps1` | 不使用 Python |

---

## 二、单个角色流程

1. 锁定参考图和授权边界。
2. 选定首帧安全裁剪区域，保留完整轮廓、武器和关键识别点。
3. 抠除背景，限制到 32 色调色板。
4. 生成 48×80 与 64×96 两套 PNG 序列。
5. 合并横向 spritesheet，并输出 JSON。
6. 在 LibreSprite 或 Pixelorama 中清理边缘、补破布像素、修蓝火和眼光。
7. 导入 Godot：Filter=Nearest，Mipmaps=Off，hframes 按 JSON 设置。
8. 在角色场景中验收锚点、碰撞框、动画节奏和缩放效果。

---

## 三、验收标准

| 项目 | 标准 |
|------|------|
| 轮廓 | 远看能识别兜帽、破斗篷、细剑、蓝焰 |
| 尺寸 | 48×80 可用于逻辑精灵，64×96 可用于 Godot 显示画布 |
| 调色板 | 单角色不超过 32 色，蓝火/眼光使用固定强调色 |
| 动画 | 循环帧无明显跳变，脚底锚点不漂移 |
| Godot | 最近邻采样清晰，无模糊边、无多余背景点 |

---

## 四、免费工具口径

| 工具 | 费用 | 用途 | 当前本机命令 |
|------|------|------|------|
| LibreSprite | 免费开源 | Aseprite 风格像素编辑、基础动画帧清理 | `libresprite` |
| Pixelorama | 免费开源 | 像素绘制、动画、spritesheet 编辑 | `pixelorama` |
| Krita | 免费开源 | 高分辨率手绘精修、概念图修补 | 如需再安装 |

---

## 五、下一批动作

CHR_PLR_001 下一步优先制作：

| 动画 | 帧数 | 重点 |
|------|------|------|
| PLR_RUN | 12 | 身体前倾、斗篷后摆、细剑低位稳定 |
| PLR_DASH | 6 | 低姿态冲刺、斗篷拉直、蓝色残影特效分离 |
| PLR_ATTACK_1 | 8 | 第5帧为主判定帧，剑身需要白蓝拖影 |
| PLR_HURT | 3 | 后仰、短闪白、蓝眼短暂变暗 |
| PLR_DEATH | 10 | 倒地后蓝火粒子消散 |
