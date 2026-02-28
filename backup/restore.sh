#!/bin/sh
# OpenClaw Monitor - 恢复脚本

BACKUP_DIR="/etc/openclaw-monitor/backup"
WORKSPACE="/home/ubuntu/.openclaw/workspace"

if [ -z "$1" ]; then
    echo "用法：$0 <备份文件>"
    echo ""
    echo "可用备份:"
    ls -lh "$BACKUP_DIR"/openclaw_backup_*.tar.gz 2>/dev/null || echo "  无备份文件"
    exit 1
fi

BACKUP_FILE="$1"

# 如果只提供了文件名，添加完整路径
if [ ! -f "$BACKUP_FILE" ]; then
    BACKUP_FILE="$BACKUP_DIR/$1"
fi

if [ ! -f "$BACKUP_FILE" ]; then
    echo "✗ 备份文件不存在：$BACKUP_FILE"
    exit 1
fi

echo "开始恢复..."
echo "源文件：$BACKUP_FILE"
echo "目标：$WORKSPACE"

# 先备份当前配置（防止恢复失败）
echo "创建当前配置的安全备份..."
CURRENT_BACKUP="$BACKUP_DIR/pre_restore_backup_$(date '+%Y%m%d_%H%M%S').tar.gz"
tar -czf "$CURRENT_BACKUP" -C "$(dirname $WORKSPACE)" "$(basename $WORKSPACE)" 2>/dev/null
echo "✓ 安全备份：$CURRENT_BACKUP"

# 停止 Gateway
echo "停止 Gateway..."
pkill -f "openclaw gateway" 2>/dev/null || true
sleep 2

# 恢复文件
echo "恢复文件..."
tar -xzf "$BACKUP_FILE" -C "$(dirname $WORKSPACE)"

if [ $? -eq 0 ]; then
    echo "✓ 恢复成功"
    
    # 重启 Gateway
    echo "重启 Gateway..."
    openclaw gateway start
    
    echo "完成"
else
    echo "✗ 恢复失败"
    echo "尝试从安全备份恢复..."
    tar -xzf "$CURRENT_BACKUP" -C "$(dirname $WORKSPACE)"
    exit 1
fi
