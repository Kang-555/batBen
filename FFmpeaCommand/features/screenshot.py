"""截取视频截图：自动填入命令框。"""


class ScreenshotFeature:
    name = "截取视频截图"
    command = 'ffmpeg -ss 1 -i "{input}" -frames:v 1 -update 1 "{output}.png"'
