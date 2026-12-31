# 更新说明（2027-01-01 用户版）

> 共同创作者：[a2664955622](https://github.com/a2664955622)

## 修复

- 25012（底车 469）：保留 BTTF MOD 外观与 MOD 碰撞，改为把 `bttf2ffl` 自动部署到原版 Sparrow(469) 槽位（`modloader\bttf469\sparrow.dff/txd`），不再运行时重建 clump，避免 `0x5E26F1 (CPed::ProcessEntityCollision)` 崩溃；玩家无需手动放 modloader 文件，模型由服务器下发。
- 修复“有时候看不见别人的 MOD 车辆”：只对存在合理同底车待绑定映射的车辆隐藏原版外观，其余保持原版车可见。
- 自定义 IFP 动作：24 段（人物 4 + 舞蹈 14 + 宠物 6）合并为 1 个动画块合集，避免 180 动画块表被其他模组占满后动作退回原版；继续支持单 IFP 多段动画映射。
- 兼容 SA Stories Sprinting（Core）：其 `ped.ifp` / `fat.ifp` / `muscular.ifp` 改动与新版客户端可共存，无需删除 Core。

## 用户版说明

- 附件均**不包含 IFP 文件**。
  - 完整用户版：`client/` + `server/` + `example/` + 文档；服主/玩家按需安装。
  - 客户端版：仅 `vehskin.asi` + 中文使用说明；只装客户端的玩家下载即可。
- `models/cvs_actions_all.ifp` 合集与服务器 include 请由服主在服务端另行部署；25012 的外观模型由服务器下发。
