
# MemoryGame.spec

from PyInstaller.utils.hooks import collect_all

# PySide6의 Qt 모듈, QML 리소스 및 플러그인 수집
pyside6_datas, pyside6_binaries, pyside6_hiddenimports = collect_all("PySide6")

datas = pyside6_datas + [
    ("qml", "qml"),
    ("assets", "assets"),
]

a = Analysis(
    ["main.py"],
    pathex=[],
    binaries=pyside6_binaries,
    datas=datas,
    hiddenimports=pyside6_hiddenimports,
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
    name="MemoryGame",
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
    console=False,
    disable_windowed_traceback=False,
)
