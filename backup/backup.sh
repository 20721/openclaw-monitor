#!/bin/sh
# OpenClaw Monitor - 备份脚本

BACKUP_DIR="/etc/openclaw-monitor/backup"
WORKSPACE="/home/ubuntu/.openclaw/workspace"
MAX_BACKUPS=7

# 创建备份目录
mkdir -p "$BACKUP_DIR"

# 生成备份文件名
TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
BACKUP_FILE="$BACKUP_DIR/openclaw_backup_$TIMESTAMP.tar.gz"

echo "开始备份..."
echo "目标：$BACKUP_FILE"

# 备份工作区
tar -czf "$BACKUP_FILE" -C "$(dirname $WORKSPACE)" "$(basename $WORKSPACE)" 2>/dev/null

if [ $? -eq 0 ]; then
    echo "✓ 备份成功：$BACKUP_FILE"
    
    # 显示备份大小
    ls -lh "$BACKUP_FILE" | awk '{print "大小：" $5}'
    
    # 清理旧备份（保留最近 7 个）
    BACKUP_COUNT=$(ls -1 "$BACKUP_DIR"/openclaw_backup_*.tar.gz 2>/dev/null | wc -l)
    
    if [ $BACKUP_COUNT -gt $MAX_BACKUPS ]; then
        echo "清理旧备份..."
        ls -t "$BACKUP_DIR"/openclaw_backup_*.tar.gz | tail -n +$((MAX_BACKUPS + 1)) | xargs rm -f
        echo "✓ 已删除 $((BACKUP_COUNT - MAX_BACKUPS)) 个旧备份"
    fi
else
    echo "✗ 备份失败"
    exit 1
fi

echo "完成"
