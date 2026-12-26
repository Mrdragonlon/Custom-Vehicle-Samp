# Custom Vehicle Skin (CVS) 更新说明

更新日期：2026-12-24  
适用平台：SA-MP / open.mp

> 本项目原由 derrick0930 开发，原 CVS 源码：https://github.com/derrick0930/Custom-Vehicle-Samp  
> 本项目已由国内作者 Mrdragonlon 接手维护与发布：https://github.com/Mrdragonlon/Custom-Vehicle-Samp  
> 共同创作者：a2664955622（https://github.com/a2664955622）

## 本次更新与修复

- 新增自定义武器模型，支持 43 种 SA-MP 武器；未安装插件的玩家仍看到原版武器。
- 修复自定义车辆维修后车门、引擎盖、后备箱、保险杠等部件错位。
- 修复部分自定义载具（坦克、飞机、直升机、船只）使用模型时闪退。
- 修复自定义载具上下车座位、车门位置与模型不一致。
- 修复退出重进后偶发 F3 无响应、车辆显示原版的问题。
- 修复中文及特殊字符昵称玩家无法下载模型或显示自定义模型的问题。
- 修复与 ENB、ReShade 等画面覆盖层可能冲突闪退的问题。
- 修复切换窗口、切换分辨率时可能崩溃的问题。
- 修复断线重连、连接普通服务器等场景的异常。
- 提升服务端并发稳定性，降低内存占用，优化模型下载与缓存。
- 支持 open.mp 原生组件与 SA-MP 插件共用同一份服务端文件。
- 客户端界面支持中英文自动切换。

## 安装

- 服务端：将 `server/cvs.dll` 放到 SA-MP 的 `plugins/` 或 open.mp 的 `components/`。
- 客户端：将 `client/vehskin.asi` 放到 `gta_sa.exe` 所在目录。
- 示例与接口：`example/cvs.inc`、`example/example.pwn`、`example/example_omp.pwn`。
- 完整使用说明见 [README.md](README.md)。
