# Godot 导入检查单

> 本目录只放“已确认、准备导入Godot”的素材。

## 导入前检查

| 检查项 | 要求 |
|--------|------|
| 授权登记 | 已登记到 `06_license_records/license_register.csv` |
| 文件名 | 符合 `artDetailprd.md` 命名规则 |
| 尺寸 | 与 `artDetailprd.md` 对应资产规格一致 |
| 背景 | 精灵、UI、特效为透明背景 |
| 帧数 | 与动画清单一致 |
| 锚点 | data.json 中记录脚底中心或指定锚点 |
| 图集 | Spritesheet 与 JSON 同步 |
| 源文件 | Aseprite/Krita/PSD/Blender源文件已保留 |

## 导入后检查

| 检查项 | 要求 |
|--------|------|
| Godot识别 | 资源能在Godot文件系统中正常显示 |
| 过滤设置 | 手绘风使用Linear，像素风才使用Nearest |
| Mipmaps | 2D精灵默认关闭 |
| 动画播放 | 帧率与循环设置正确 |
| 碰撞/受击框 | 与角色或敌人规格一致 |
| 场景预览 | 不穿帮、不糊、不超出画布 |
| 状态更新 | `artProductionPlan.md` 改为“已导入 Godot”或“已验收” |
