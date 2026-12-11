# -*- mode: python ; coding: utf-8 -*-
# 打包配置：pyinstaller --noconfirm --clean build.spec


a = Analysis(
    ['main.py'],
    pathex=[],
    # 外部 exe/dll： ('bin/rename.exe', 'bin') 形式
    binaries=[
        # ('bin/rename.exe', 'bin'),
    ],
    # 脚本/资源文件：形式
    datas=[
        # ('bin/*.ps1', 'bin'),
        # ('bin/*.bat', 'bin'),
         ('resources/icon.ico', 'resources') 
    ],
    hiddenimports=[],
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    noarchive=False,
    optimize=0,
)
pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    [],
    name='RenameFile',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
    upx_exclude=[],
    runtime_tmpdir=None,
    console=False,
    disable_windowed_traceback=False,
    icon='resources/icon.ico',
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
)