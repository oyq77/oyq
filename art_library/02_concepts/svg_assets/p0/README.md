# P0 SVG 美术资产批次 001

> 生成日期：2026-07-24  
> 生成方式：Inkscape 兼容纯 SVG 代码  
> 生成脚本：`tools/art_generation/generate_p0_svg_assets.mjs`  
> 状态：静态基准资产 / 待后续动画拆帧

## 主角参考授权口径

用户已明确允许 `CHR_PLR_001` 直接临摹参考图外观结构、构图和角色细节。当前主角 SVG 已按 reference-locked 方向更新：低兜帽、黑脸、两点蓝眼、胸口蓝焰、层叠破损斗篷、腰带/小包、暗色靴甲和左侧下垂细剑。

## 规则执行

- 不使用 Godot `draw_*` API。
- 每个角色、敌人、道具均输出为独立 SVG 文件。
- 所有可见形状均为 `<path>`。
- 未使用 `<rect>`、`<circle>`、`<ellipse>`、`<line>`、`<polygon>`、`<polyline>`。
- 路径 `d` 只使用贝塞尔曲线命令，未使用 `L/H/V/A`。
- 纯色填充，无渐变；后续纸张纹理、边缘粗糙和色彩变化交给 Godot Shader。
- 轮廓线宽度控制在 1.5-3px，统一 `stroke-linecap="round"` 与 `stroke-linejoin="round"`。
- 调色板沿用已确认暗色方案：深灰、暗蓝、黑、灰白、蓝焰、橙、金等。

## 已生成资产

### 角色

- `characters/CHR_PLR_001_JIN_IDLE.svg`
- `characters/NPC_ED_FORGEMASTER_IDLE.svg`

### 敌人

- `enemies/ENM_NML_001_ASH_CRAWLER.svg`
- `enemies/ENM_NML_002_ASH_MOTH.svg`
- `enemies/ENM_NML_003_CAVE_BAT.svg`
- `enemies/ENM_NML_004_CRYSTAL_SPIDER.svg`
- `enemies/ENM_ELT_001_GRAVE_GARGOYLE.svg`
- `enemies/BOSS_001_CRYSTAL_GUARDIAN.svg`

### 道具

- `items/ICO_CINDER.svg`
- `items/ICO_ANCIENT_EMBER.svg`
- `items/ICO_LIFE_SHARD.svg`
- `items/ICO_ENERGY_SHARD.svg`
- `items/ICO_HP_POTION.svg`
- `items/ICO_EP_POTION.svg`

## 预览抽检

Krita 可正常打开并导出 SVG。已抽检：

- 主角烬：兜帽、黑脸、蓝眼、胸焰、细剑可读。
- 结晶蜘蛛：核心可读，但腿部略收，后续动画帧需要外扩轮廓。
- 远古余烬：图标清晰，适合继续做一组 UI 图标。

## 下一步

1. 主角先做 `PLR_IDLE` 的 SVG 帧序列：8 帧。
2. 敌人先做 `ENM_NML_001` 与 `ENM_NML_004` 的待机/移动帧。
3. P0 图标补齐剩余：槽位扩展器、解毒剂、灰烬之心、结晶碎片。
4. 为 Godot 增加 SVG 导入命名规则与 Shader 使用说明。
