# OpenClaw Monitor 🦞

OpenClaw Gateway 监控管理工具，运行在 OpenWrt 软路由上。

## ✨ 功能

- 📊 **状态监控** - 实时查看 Gateway 运行状态
- 🔄 **进程管理** - 启动/停止/重启 Gateway
- 🤖 **模型管理** - 切换模型提供商和模型
- 💾 **备份恢复** - 自动备份配置，崩溃后恢复
- 📝 **日志查看** - 实时查看运行日志
- 🌐 **Web 界面** - 简单的管理面板

## 📦 安装

### 要求

- OpenWrt 软路由
- OpenClaw Gateway 已安装
- 网络可访问 Gateway 服务器

### 步骤

```bash
# 1. 克隆项目
git clone https://github.com/20721/openclaw-monitor.git
cd openclaw-monitor

# 2. 配置 Gateway 地址
cp config.example.json config.json
vi config.json  # 修改 Gateway 地址和端口

# 3. 安装服务
cp service/openclaw.init /etc/init.d/openclaw-monitor
chmod +x /etc/init.d/openclaw-monitor
/etc/init.d/openclaw-monitor enable

# 4. 启动服务
/etc/init.d/openclaw-monitor start
```

## 🌐 Web 界面

访问：`http://你的路由器 IP:8080`

默认端口 8080，可在配置中修改。

## 📋 功能说明

### 状态监控

- Gateway 运行状态
- CPU/内存占用
- 当前模型信息
- 正常运行时间

### 进程控制

- 启动 Gateway
- 停止 Gateway
- 重启 Gateway
- 查看日志

### 模型管理

- 查看可用模型
- 切换模型提供商
- 配置默认模型

### 备份恢复

- 手动备份配置
- 自动备份（每天）
- 从备份恢复

## 🔧 配置

编辑 `config.json`:

```json
{
  "gateway_host": "192.168.1.100",
  "gateway_port": 19000,
  "web_port": 8080,
  "backup_dir": "/path/to/backup",
  "auto_backup": true,
  "backup_time": "03:00"
}
```

## 📞 问题反馈

提交 Issue 到 GitHub。

## 📄 License

MIT License
