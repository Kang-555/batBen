# 文件管理工具（renamePy）

基于 PySide6 的 Windows 桌面文件管理工具：目录树浏览、新建文件/文件夹、单个重命名、批量重命名（前缀/后缀/替换/编号/过滤，含预览与失败回滚）。

## 目录结构

```
renamePy/
├── main.py                    # 程序入口
├── core/                      # 业务逻辑层（不依赖 UI）
│   ├── file_ops.py            # 文件操作（新建/改名/校验/遍历）
│   ├── batch_rename.py        # 批量重命名规则 + 预览 + 冲突检测/回滚
│   ├── runner.py              # 调用外部 exe/ps1/bat 的统一封装
│   └── paths.py               # 开发环境/打包后路径统一解析
├── ui/                        # 界面层
│   ├── main_window.py         # 主窗口
│   ├── new_item_dialog.py     # 新建对话框
│   └── rename_dialog.py       # 批量重命名对话框
├── bin/                       # 外部可执行文件（打包时带上）
├── resources/                 # 图标、配置等静态资源
├── tests/                     # 测试
├── zdoc/                      # 文档
├── build.spec                 # PyInstaller 打包配置
└── requirements.txt           # 依赖列表
```

## 运行

```bat
.\.venv\Scripts\python.exe main.py
```

## 测试

```bat
.\.venv\Scripts\python.exe tests\test_file_ops.py
```

## 打包

```bat
.\.venv\Scripts\pyinstaller --noconfirm --clean build.spec
```

产物：`dist\RenameFile.exe`（onefile，双击即用）。