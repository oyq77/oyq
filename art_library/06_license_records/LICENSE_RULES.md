# 授权登记规则

## 基本原则

- 没有来源URL的素材不能进入正式项目。
- 没有明确商业授权的素材不能进入 `07_selected_for_godot`。
- 非CC0素材必须记录作者、授权类型、署名要求和购买/下载凭证。
- 只做参考的图片也要尽量记录来源，避免后续误当成可用素材。
- AI生成素材需要记录生成日期、提示词文件和参考来源。

## 推荐状态

| 状态 | 含义 |
|------|------|
| candidate | 候选，还没确认授权 |
| reference_only | 只做参考，不进游戏 |
| approved_source | 授权确认，可以用于生产 |
| selected | 已选中，准备进入Godot导入版 |
| rejected | 弃用 |

## 许可处理建议

| 许可 | 处理方式 |
|------|----------|
| CC0 | 可作为优先素材，但仍登记来源 |
| CC-BY | 可用但必须署名，记录署名文本 |
| CC-BY-SA | 谨慎使用，可能要求衍生作品同协议 |
| 商业授权 | 保留购买记录、订单号或授权截图 |
| 个人学习授权 | 不进入正式项目 |
| 来源不明 | 不使用 |

## 登记字段说明

| 字段 | 说明 |
|------|------|
| asset_id | 项目内资产ID或临时ID |
| name | 素材名称 |
| source | 来源平台 |
| source_url | 资源页URL |
| license | 授权类型 |
| author | 作者或平台 |
| attribution_required | 是否需要署名 |
| usage | 用途：reference/prototype/final/ui/vfx/material |
| downloaded_at | 下载日期 |
| status | candidate/reference_only/approved_source/selected/rejected |
| notes | 备注 |
