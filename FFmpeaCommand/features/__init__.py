"""功能注册表：新增功能只需在此登记，UI 自动列出按钮。"""
from features.screenshot import ScreenshotFeature
from features.transcode import TranscodeFeature

FEATURES = [ScreenshotFeature(), TranscodeFeature()]
