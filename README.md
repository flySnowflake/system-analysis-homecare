# 居家养老管理系统 · 系统分析与设计大作业（第五组）

课程：系统分析与设计　班级：软件工程2班　指导教师：王建文

| 成员 | 学号 | 分工 | 贡献 | 分支 |
|---|---|---|---|---|
| 陈孝游（组长） | 121052024044 | 第7～9章、统稿与版式、SQL、原型联调与打包 | 34% | `feature/chenxiaoyou` |
| 罗文杰 | 121052024040 | 第1～4章、图2-1～图4-1、用户端 5 页原型 | 33% | `feature/luowenjie` |
| 李宇轩 | 121052024073 | 第5～6章、13 张图表（含 SVG）、管理端 4 页原型、汇报材料 | 33% | `feature/liyuxuan` |

## 仓库结构

```
docs/chapters/    各成员负责的章节（未整合稿）
docs/figures/     图2-1～图9-9，figures/svg 为组员二的可编辑矢量图
docs/final/       最终整合报告（docx / pdf）
prototypes/       组员一用户端 5 页、组员二管理端 4 页（各自原始版本）
code/             整合后的单页应用与 MySQL 脚本
deliverables/     组长个人实验报告
```

## 分支说明

- `main`：整合后的最终版本，含完整报告与可运行代码
- `feature/luowenjie`：罗文杰交付（第1～4章、图2-1～图4-1、用户端原型、交接清单）
- `feature/liyuxuan`：李宇轩交付（第5～6章、13 张图表、管理端原型、汇报材料）
- `feature/chenxiaoyou`：陈孝游交付（第7～9章、架构图、9 张界面截图、图3-3 修订版）

## 运行方式

直接双击 `code/index.html`，或在 `code/` 目录执行 `python -m http.server 8791` 后访问 `http://localhost:8791`。
演示验证码 `123456`，用户端为手机外壳、管理端为宽屏。

## 数据库

`code/db/schema.sql` → `code/db/init.sql` → `code/db/query.sql`，按顺序在 MySQL 8.0 执行。
