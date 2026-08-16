{{flutter_js}}
{{flutter_build_config}}
_flutter.loader.load({
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}}
  },
  config: {
    // 本地加载 canvaskit 渲染引擎，避免从 gstatic CDN 下载（国内网络不稳定，
    // 与 sql-wasm.js 本地化同理）。对应文件由 flutter build 复制到 build/web/canvaskit/。
    canvasKitBaseUrl: "/canvaskit/"
  }
});
