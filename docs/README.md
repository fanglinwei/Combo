# Combo 开发维护文档

此目录面向开发维护者：产品规格描述当前行为，工程文档解释实现和能力边界，研究记录保存未完成方向与进入条件，发布文档负责更新维护。用户安装和使用说明见 [中文 README](../README.zh-CN.md) / [English README](../README.md)。

| 分类 | 文档 | 内容 |
| --- | --- | --- |
| 界面设计 | [界面与图标设计汇总](design/liquid-glass/README.md) | 总览、三页详情、设置、引导、AppIcon、中央／音频／充电图标及 README 配图来源 |
| 产品规格 | [产品行为与设置](product/behavior.md) | 图标语义、优先级与时序、设置默认值、持久化、权限与恢复 |
| 产品规格 | [图标状态示例](product/icon-gallery.md) | 原生图标演示 GIF、当前规则入口与重绘命令 |
| 需求提案 | [版本规划与产品需求](product/roadmap.html) | 1.4–1.7 分阶段需求、验收用例与后续预研。下载 HTML 后可离线浏览或打印 |
| 实施计划 | [1.4 功能落地计划](product/plan-1.4.html) | 电池估算、网络与本机地址、悬停摘要、全局快捷键的实施顺序、工作量与验收条件 |
| 工程实现 | [应用入口与窗口](engineering/app.md) | SwiftUI App / Settings / Commands、AppKit 面板和测试宿主隔离 |
| 工程实现 | [电池](engineering/battery.md) | 电源模式、临时充满、高耗能应用、私有 ABI 与验证边界 |
| 工程实现 | [网络](engineering/network.md) | 默认路径、Wi-Fi 扫描与连接、密码与权限、个人热点 |
| 工程实现 | [音频](engineering/audio.md) | 默认输出身份、AirPods 读写、蓝牙分类、AirPlay 路由和附近发现 |
| 工程实现 | [媒体](engineering/media.md) | 系统媒体 helper、显示与隐私、未采用方案和兼容限制 |
| 后续研究 | [路线图与研究](research/roadmap.md) | 关联电量来源、iPhone 查询、已废弃的菜单栏自动折叠研究 |
| 测试设计 | [测试设计与问题记录](research/xcode-testing.md) | 已采用的框架与隔离边界、可复用排查结论、待复核的历史问题 |
| 发布维护 | [更新发布](release/updates.md) | Sparkle 行为、候选准备、发布顺序、签名备份恢复与验收 |

## 阅读与维护规则

- 修改行为时更新对应产品规格；实现能力或限制变化时同步工程文档，避免路线图重复维护已实现细节。
- “已实现”指仓库代码，“历史实测”带环境与日期，“待验收”不作为当前兼容保证；历史构建或设备记录不代表本次检查通过。
- 研究先满足进入条件，再决定实施；过期方案只保留独有的选型理由、失败证据和来源，不保留重复流水账。
- 版本和发布状态以源码、清单及实际线上验证为准；更新源地址保持稳定。

## 资源与验证入口

[界面设计目录](design/liquid-glass/README.md) 管理可编辑源稿、Pages 导出版及[配图来源](assets/ui-1.3.0/README.md)；[图标状态示例](product/icon-gallery.md)管理原生绘图动图。`assets/render_design.py` 是当前 Wi-Fi 轮廓的几何参考。[更新源目录](updates/README.md) 是客户端部署资源，清单、公钥、版本说明及 `.nojekyll` 保持原路径。

自动检查入口为仓库根目录 `./verify.sh`，具体测试与实机命令见 [Tests/README.md](../Tests/README.md)。文档整理只检查内容、路径与引用，不代替运行应用、真实授权、设备控制或发布演练。
