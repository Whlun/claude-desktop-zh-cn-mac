# Claude Desktop 中文汉化

一键将 Claude Desktop macOS 界面汉化为简体中文，覆盖 16,000+ 词条。

## 使用方法

1. 下载仓库（Code → Download ZIP）
2. 解压后双击 `install.command`
3. 输入 Mac 管理员密码
4. 等待完成，重新打开 Claude Desktop

每次 Claude 更新后，重新运行 `install.command` 即可恢复汉化。

## 特性

- **前端界面 94.5%** 覆盖率
- 菜单栏、设置页、对话界面全部汉化
- macOS 原生菜单汉化
- 自动禁用 Claude 自动更新
- 自包含脚本，无需安装任何依赖

## 文件结构

```
├── install.command          ← 双击运行
├── resources/
│   ├── frontend-zh-CN.json  ← 前端翻译 (12,000+ 条)
│   ├── desktop-zh-CN.json   ← 桌面菜单翻译
│   └── Localizable.strings  ← macOS 原生菜单翻译
└── README.md
```

## 原理

脚本直接修改 `/Applications/Claude.app`：

1. 添加中文语言资源文件（`zh-CN.json`、`Localizable.strings`）
2. 在语言白名单中注册 `zh-CN`
3. 替换 `app.asar` 中的自动更新 URL

## 致谢

翻译来自 [claude-desktop-zh-cn-cover](https://github.com/kilig6666/claude-desktop-zh-cn-cover) 社区项目。
