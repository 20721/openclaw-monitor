#!/bin/sh
# OpenClaw Monitor - 主监控脚本
# 运行在 OpenWrt 软路由上

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/config.json"
LOG_FILE="$SCRIPT_DIR/logs/monitor.log"
PID_FILE="$SCRIPT_DIR/logs/monitor.pid"

# 加载配置
load_config() {
    if [ ! -f "$CONFIG_FILE" ]; then
        log "ERROR: 配置文件不存在 $CONFIG_FILE"
        exit 1
    fi
    
    GATEWAY_HOST=$(cat "$CONFIG_FILE" | grep -o '"gateway_host"[[:space:]]*:[[:space:]]*"[^"]*"' | cut -d'"' -f4)
    GATEWAY_PORT=$(cat "$CONFIG_FILE" | grep -o '"gateway_port"[[:space:]]*:[[:space:]]*[0-9]*' | grep -o '[0-9]*$')
    CHECK_INTERVAL=$(cat "$CONFIG_FILE" | grep -o '"check_interval"[[:space:]]*:[[:space:]]*[0-9]*' | grep -o '[0-9]*$')
    AUTO_RESTART=$(cat "$CONFIG_FILE" | grep -o '"auto_restart"[[:space:]]*:[[:space:]]*[a-z]*' | grep -o '[a-z]*$')
    
    # 默认值
    GATEWAY_HOST=${GATEWAY_HOST:-"192.168.1.100"}
    GATEWAY_PORT=${GATEWAY_PORT:-19000}
    CHECK_INTERVAL=${CHECK_INTERVAL:-60}
    AUTO_RESTART=${AUTO_RESTART:-true}
}

# 日志记录
log() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $1"
    echo "$msg" >> "$LOG_FILE"
    echo "$msg"
}

# 检查 Gateway 状态
check_gateway_status() {
    local response=$(curl -s -o /dev/null -w "%{http_code}" "http://$GATEWAY_HOST:$GATEWAY_PORT/health" 2>/dev/null)
    
    if [ "$response" = "200" ]; then
        return 0
    else
        return 1
    fi
}

# 获取 Gateway 详细信息
get_gateway_info() {
    curl -s "http://$GATEWAY_HOST:$GATEWAY_PORT/health" 2>/dev/null
}

# 重启 Gateway
restart_gateway() {
    log "正在重启 Gateway..."
    
    # 通过 SSH 或 API 重启（根据实际部署方式）
    # 这里假设 Gateway 在同一台机器上
    pkill -f "openclaw gateway" || true
    sleep 2
    openclaw gateway start
    
    if check_gateway_status; then
        log "Gateway 重启成功"
        return 0
    else
        log "ERROR: Gateway 重启失败"
        return 1
    fi
}

# 备份配置
backup_config() {
    local backup_dir="$SCRIPT_DIR/backup"
    local timestamp=$(date '+%Y%m%d_%H%M%S')
    local backup_file="$backup_dir/config_backup_$timestamp.tar.gz"
    
    mkdir -p "$backup_dir"
    
    # 备份 OpenClaw 配置
    tar -czf "$backup_file" -C /home/ubuntu/.openclaw/workspace . 2>/dev/null
    
    if [ $? -eq 0 ]; then
        log "配置备份成功：$backup_file"
        
        # 保留最近 7 个备份
        ls -t "$backup_dir"/config_backup_*.tar.gz | tail -n +8 | xargs rm -f 2>/dev/null
        
        return 0
    else
        log "ERROR: 配置备份失败"
        return 1
    fi
}

# 恢复配置
restore_config() {
    local backup_file="$1"
    
    if [ ! -f "$backup_file" ]; then
        log "ERROR: 备份文件不存在：$backup_file"
        return 1
    fi
    
    log "正在恢复配置：$backup_file"
    
    # 先备份当前配置
    backup_config
    
    # 恢复
    tar -xzf "$backup_file" -C /home/ubuntu/.openclaw/workspace
    
    if [ $? -eq 0 ]; then
        log "配置恢复成功"
        restart_gateway
        return 0
    else
        log "ERROR: 配置恢复失败"
        return 1
    fi
}

# 主监控循环
monitor_loop() {
    log "监控启动 - 检查间隔：${CHECK_INTERVAL}秒"
    
    local restart_count=0
    local last_restart=0
    
    while true; do
        if ! check_gateway_status; then
            log "WARNING: Gateway 无响应"
            
            if [ "$AUTO_RESTART" = "true" ]; then
                local now=$(date +%s)
                
                # 检查重启频率（1 分钟内最多 3 次）
                if [ $((now - last_restart)) -lt 60 ]; then
                    restart_count=$((restart_count + 1))
                else
                    restart_count=1
                    last_restart=$now
                fi
                
                if [ $restart_count -le 3 ]; then
                    log "尝试自动重启 (第 $restart_count 次)"
                    restart_gateway
                else
                    log "ERROR: 重启过于频繁，停止自动重启"
                fi
            fi
        fi
        
        sleep "$CHECK_INTERVAL"
    done
}

# 命令行接口
case "$1" in
    start)
        load_config
        log "启动监控服务"
        monitor_loop &
        echo $! > "$PID_FILE"
        ;;
    stop)
        if [ -f "$PID_FILE" ]; then
            kill $(cat "$PID_FILE") 2>/dev/null
            rm -f "$PID_FILE"
            log "停止监控服务"
        fi
        ;;
    restart)
        $0 stop
        sleep 1
        $0 start
        ;;
    status)
        if check_gateway_status; then
            echo "Gateway: 运行中"
            get_gateway_info
        else
            echo "Gateway: 未运行"
        fi
        ;;
    backup)
        backup_config
        ;;
    restore)
        restore_config "$2"
        ;;
    list-backups)
        ls -lh "$SCRIPT_DIR/backup"/config_backup_*.tar.gz 2>/dev/null || echo "无备份文件"
        ;;
    *)
        echo "用法：$0 {start|stop|restart|status|backup|restore <文件>|list-backups}"
        exit 1
        ;;
esac

exit 0
