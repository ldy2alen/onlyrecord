// Web：恢复不适用（FilePicker 在 Web 返回 null，走不到恢复逻辑）。
// 不编译 sqlite3，避免 dart:ffi 破坏 dart2js 构建。
bool isBackupValid(String path) => throw UnsupportedError('Web 不支持数据库恢复');
