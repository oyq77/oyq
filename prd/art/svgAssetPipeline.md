# 《残烬回响》SVG 美术资产生产规范

> 文档类型：SVG 资产生产口径  
> 状态：已启用  
> 首批产物：`art_library/02_concepts/svg_assets/p0/`

## 一、使用口径

- 禁止使用 Godot `draw_*` API 生成角色、敌人、道具可见美术。
- 角色、敌人、道具优先输出为 Inkscape 兼容 SVG。
- 每个资产一个独立 SVG 文件，不把多个角色塞进同一 SVG。
- SVG 作为源资产进入 Godot，由 Godot 自动转为 Texture2D。
- 纸张纹理、边缘粗糙化、局部闪烁、蓝焰呼吸等动态效果由 CanvasItem Shader 处理。

## 二、SVG 绘制规范

| 项目 | 要求 |
|------|------|
| 形状元素 | 只使用 `<path>` |
| 禁用元素 | `<rect>`、`<circle>`、`<ellipse>`、`<line>`、`<polygon>`、`<polyline>` |
| 路径命令 | 使用贝塞尔曲线 `C/S/Q`；禁止 `L/H/V` 直线命令 |
| 轮廓线 | 1.5-3px，`stroke-linecap="round"`，`stroke-linejoin="round"` |
| 色彩 | 纯色填充；禁止 SVG 渐变 |
| 层次 | 每个资产至少 2-3 层：底色、阴影、高光 |
| 抖动 | 控制点轻微偏移 0.5-2px，形成手绘边缘 |
| viewBox | 按资产实际尺寸设置，如主角 64×96、图标 32×32/48×48 |

## 三、已确认调色板

| 用途 | 色值 |
|------|------|
| 黑色 | `#1a1a1a` |
| 深灰 | `#2d2d2d` |
| 暗蓝 | `#1a5276` |
| 灰色 | `#8c8279` |
| 灰白 | `#d5d8dc` |
| 强调蓝 | `#6ba4b8` |
| 深蓝火 | `#2980b9` |
| 亮蓝火 | `#85c1e9` |
| 白色火芯 | `#ffffff` |
| 橙色 | `#e67e22` |
| 金色 | `#d4ac0d` |

## 四、目录规范

```text
art_library/02_concepts/svg_assets/p0/
├── characters/
├── enemies/
├── items/
├── README.md
└── svg_asset_manifest.json
```

## 五、Godot 导入建议

- SVG 导入为 `Texture2D`。
- 角色、敌人、图标统一关闭 Mipmaps。
- 角色与敌人使用 `Filter=Linear` 保留手绘平滑边缘；若转像素风再单独导出 PNG 并改为 `Nearest`。
- Shader 模板：`art_library/07_selected_for_godot/shaders/svg_paper_edge_roughen.gdshader`。
- 动画方式：优先替换不同 SVG 帧；复杂动作再考虑 2D 骨骼变形。

## 六、首批资产

首批 P0 静态基准资产共 14 个，见：

`art_library/02_concepts/svg_assets/p0/README.md`

这些资产只代表视觉方向和静态基准，不等于完整动画验收。
