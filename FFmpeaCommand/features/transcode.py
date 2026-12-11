"""转码：H.264 视频 + AAC 音频，压成 mp4。"""


class TranscodeFeature:
    name = "转码为 MP4"
    command = 'ffmpeg -i "{input}" -c:v libx264 -crf 23 -c:a aac "{output}.mp4"'
