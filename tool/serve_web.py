#!/usr/bin/env python3
"""OnlyRecord Web 静态服务器。

`python -m http.server` 在本机把 .js 判为 text/plain，而 canvaskit 等 ESM
模块通过动态 import 加载、严格校验 MIME，导致应用白屏。这里显式注册 .js
的 MIME 后再启动服务（.wasm / .mjs 本机已映射正确），并禁止浏览器缓存
静态资源（避免缓存旧 MIME 或旧版 bootstrap）。

用法：
    python tool/serve_web.py [port]   # 服务 build/web，默认端口 8080
"""
import mimetypes
import os
import sys
from http.server import HTTPServer, SimpleHTTPRequestHandler

mimetypes.add_type('application/javascript', '.js')


class NoCacheHandler(SimpleHTTPRequestHandler):
    def end_headers(self):
        # 强制每次请求重新验证，避免浏览器缓存住 text/plain 的旧响应
        self.send_header('Cache-Control', 'no-cache')
        super().end_headers()


def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
    web_dir = os.path.normpath(
        os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'build', 'web')
    )
    os.chdir(web_dir)
    print(f'Serving {web_dir} at http://localhost:{port}')
    HTTPServer(('0.0.0.0', port), NoCacheHandler).serve_forever()


if __name__ == '__main__':
    main()
