#!/bin/bash

# Music Monitor Manager - 一键管理脚本
# 支持安装、运行、终止等操作

set -e  # 遇到错误立即退出

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$SCRIPT_DIR"
PID_FILE="$PROJECT_DIR/music_monitor.pid"
LOG_FILE="$PROJECT_DIR/music_monitor.log"
CONFIG_FILE="$PROJECT_DIR/music_monitor.conf"

# 日志轮转配置
MAX_LOG_SIZE_MB=10  # 最大日志文件大小（MB）
MAX_LOG_FILES=5     # 保留的日志文件数量

# 颜色输出函数
print_info() {
    echo -e "\033[36mℹ️  $1\033[0m"
}

print_success() {
    echo -e "\033[32m✅ $1\033[0m"
}

print_warning() {
    echo -e "\033[33m⚠️  $1\033[0m"
}

print_error() {
    echo -e "\033[31m❌ $1\033[0m"
}

# 日志轮转函数
rotate_log() {
    if [ ! -f "$LOG_FILE" ]; then
        return 0
    fi
    
    # 获取日志文件大小（MB）
    local log_size_mb=$(du -m "$LOG_FILE" 2>/dev/null | cut -f1)
    
    if [ "$log_size_mb" -ge "$MAX_LOG_SIZE_MB" ]; then
        print_info "日志文件大小 ${log_size_mb}MB，开始轮转..."
        
        # 轮转现有日志文件
        for i in $(seq $((MAX_LOG_FILES - 1)) -1 1); do
            if [ -f "${LOG_FILE}.$i" ]; then
                mv "${LOG_FILE}.$i" "${LOG_FILE}.$((i + 1))"
            fi
        done
        
        # 移动当前日志文件
        mv "$LOG_FILE" "${LOG_FILE}.1"
        
        # 删除过期的日志文件
        if [ -f "${LOG_FILE}.$((MAX_LOG_FILES + 1))" ]; then
            rm -f "${LOG_FILE}.$((MAX_LOG_FILES + 1))"
        fi
        
        print_success "日志轮转完成"
    fi
}

# 加载配置文件
load_config() {
    if [ -f "$CONFIG_FILE" ]; then
        print_info "加载配置文件: $CONFIG_FILE"
        source "$CONFIG_FILE"
        return 0
    fi
    return 1
}

# 创建默认配置文件
create_default_config() {
    cat > "$CONFIG_FILE" << 'EOF'
# Music Monitor 配置文件
# 此文件包含常用的配置参数，避免每次运行时手动输入

# 飞书认证配置（选择一种方式）
# 方式1：会话令牌（推荐）
# FEISHU_SESSION=""

# 方式2：访问令牌和刷新令牌（旧模式）
# FEISHU_ACCESS_TOKEN=""
# FEISHU_REFRESH_TOKEN=""

# 运行模式配置
# GUI_MODE=false  # 设置为 true 启用 GUI 模式

# 日志配置
# MAX_LOG_SIZE_MB=10  # 日志文件最大大小（MB）
# MAX_LOG_FILES=5     # 保留的日志文件数量

# 监控配置
# HEALTH_CHECK_INTERVAL=60  # 健康检查间隔（秒）
# AUTO_RESTART=true         # 是否启用自动重启
# MAX_RESTART_ATTEMPTS=3    # 最大重启尝试次数
EOF
    
    print_success "已创建默认配置文件: $CONFIG_FILE"
    print_info "请编辑配置文件设置您的参数"
}

# 健康检查函数
health_check() {
    if [ ! -f "$PID_FILE" ]; then
        return 1
    fi
    
    local pid=$(cat "$PID_FILE")
    
    # 检查进程是否存在
    if ! ps -p $pid > /dev/null 2>&1; then
        return 1
    fi
    
    # 检查日志文件是否有最近的活动（5分钟内）
    if [ -f "$LOG_FILE" ]; then
        local last_activity=$(stat -f %m "$LOG_FILE" 2>/dev/null || echo 0)
        local current_time=$(date +%s)
        local time_diff=$((current_time - last_activity))
        
        # 如果超过5分钟没有日志活动，认为可能有问题
        if [ $time_diff -gt 300 ]; then
            print_warning "检测到进程可能无响应（日志超过5分钟无更新）"
            return 2
        fi
    fi
    
    return 0
}

# 监控守护进程
monitor_daemon() {
    local restart_count=0
    local max_restarts=${MAX_RESTART_ATTEMPTS:-3}
    local check_interval=${HEALTH_CHECK_INTERVAL:-60}
    
    print_info "启动监控守护进程（检查间隔: ${check_interval}秒）"
    
    while true; do
        sleep $check_interval
        
        health_check
        local health_status=$?
        
        case $health_status in
            0)
                # 健康状态，继续监控
                ;;
            1)
                # 进程不存在
                print_warning "检测到进程已停止"
                if [ "$restart_count" -lt "$max_restarts" ]; then
                    print_info "尝试自动重启 ($((restart_count + 1))/$max_restarts)"
                    restart_count=$((restart_count + 1))
                    
                    # 尝试重启
                    if restart_with_saved_args; then
                        print_success "自动重启成功"
                        restart_count=0  # 重置计数器
                    else
                        print_error "自动重启失败"
                    fi
                else
                    print_error "达到最大重启次数，停止监控"
                    break
                fi
                ;;
            2)
                # 进程可能无响应
                print_warning "进程可能无响应，但仍在运行"
                ;;
        esac
    done
}

# 使用保存的参数重启
restart_with_saved_args() {
    local saved_args_file="$PROJECT_DIR/.last_run_args"
    
    if [ -f "$saved_args_file" ]; then
        local saved_args=$(cat "$saved_args_file")
        print_info "使用保存的参数重启: $saved_args"
        eval "run_command $saved_args"
        return $?
    else
        print_error "未找到保存的启动参数"
        return 1
    fi
}
show_help() {
    cat << EOF
Music Monitor Manager - 一键管理脚本

使用方法:
    $0 <command> [options]

命令:
    install        安装依赖和构建项目（支持自动下载）
    run            运行音乐监控器
    stop           停止音乐监控器（会先清空飞书签名）
    restart        重启音乐监控器
    status         查看运行状态
    clean          清理构建文件
    config         创建或编辑配置文件
    monitor        启动监控守护进程（自动重启功能）
    help           显示帮助信息

运行命令选项:
    --session SESSION     飞书会话令牌
    --access-token TOKEN  访问令牌（旧模式）
    --refresh-token TOKEN 刷新令牌（旧模式）
    --gui                 启用GUI模式
    --monitor             启用监控模式（自动重启）

示例:
    $0 install                                  # 安装并构建
    $0 config                                   # 创建配置文件
    $0 run --session "your_session"            # 运行（会话模式）
    $0 run --access-token "token" --refresh-token "token"  # 运行（令牌模式）
    $0 run --gui --session "your_session"      # 运行GUI模式
    $0 run --monitor --session "your_session"  # 运行并启用监控
    $0 monitor                                  # 启动监控守护进程
    $0 stop                                     # 停止并清空签名
    $0 status                                   # 查看状态

配置文件:
    配置文件位于: $CONFIG_FILE
    可以在配置文件中设置常用参数，避免每次手动输入

EOF
}

# 检查并安装 Homebrew
install_homebrew() {
    print_info "检查 Homebrew..."
    
    if command -v brew &> /dev/null; then
        print_success "Homebrew 已安装"
        return 0
    fi
    
    print_info "Homebrew 未安装，正在自动下载并安装..."
    print_info "这可能需要几分钟时间和用户密码授权"
    
    # 检查是否为 macOS
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # 下载并安装 Homebrew
        if /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; then
            print_success "Homebrew 安装成功"
            
            # 添加 Homebrew 到 PATH（针对 Apple Silicon Mac）
            if [[ -d "/opt/homebrew/bin" ]]; then
                echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zshrc
                echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.bash_profile
                eval "$(/opt/homebrew/bin/brew shellenv)"
                print_info "Homebrew 已添加到 PATH"
            fi
            
            return 0
        else
            print_error "Homebrew 安装失败"
            return 1
        fi
    else
        print_error "自动安装 Homebrew 仅支持 macOS"
        return 1
    fi
}

# 检查并安装 Xcode Command Line Tools
install_xcode_tools() {
    print_info "检查 Xcode Command Line Tools..."
    
    if command -v swift &> /dev/null && command -v xcode-select &> /dev/null; then
        print_success "Xcode Command Line Tools 已安装"
        return 0
    fi
    
    print_info "Xcode Command Line Tools 未安装，正在自动安装..."
    print_info "系统将弹出安装提示，请按提示完成安装"
    
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # 触发 Xcode Command Line Tools 安装
        xcode-select --install
        
        print_info "等待 Xcode Command Line Tools 安装完成..."
        print_info "请在弹出窗口中点击"安装"并等待完成"
        
        # 等待用户完成安装
        local max_wait=300  # 5分钟
        local wait_count=0
        
        while [ $wait_count -lt $max_wait ]; do
            if command -v swift &> /dev/null && command -v xcode-select &> /dev/null; then
                print_success "Xcode Command Line Tools 安装完成"
                return 0
            fi
            
            sleep 2
            wait_count=$((wait_count + 2))
            
            if [ $((wait_count % 30)) -eq 0 ]; then
                print_info "仍在等待安装完成... (${wait_count}s / ${max_wait}s)"
            fi
        done
        
        print_error "Xcode Command Line Tools 安装超时"
        return 1
    else
        print_error "自动安装 Xcode Command Line Tools 仅支持 macOS"
        return 1
    fi
}

# 检查并安装 CMake
install_cmake() {
    print_info "检查 CMake..."
    
    if command -v cmake &> /dev/null; then
        print_success "CMake 已安装"
        return 0
    fi
    
    # 尝试使用 Homebrew 安装 CMake
    if command -v brew &> /dev/null; then
        print_info "正在使用 Homebrew 安装 CMake..."
        if brew install cmake; then
            print_success "CMake 安装成功"
            return 0
        else
            print_error "使用 Homebrew 安装 CMake 失败"
            return 1
        fi
    else
        print_error "CMake 未安装且 Homebrew 不可用"
        print_info "请先运行脚本安装 Homebrew 或手动安装 CMake"
        return 1
    fi
}

# 检查并安装 Perl
install_perl() {
    print_info "检查 Perl..."
    
    if command -v perl &> /dev/null; then
        # 检查 Perl 版本
        local perl_version=$(perl -e 'print $^V' 2>/dev/null || echo "unknown")
        print_success "Perl 已安装 (版本: $perl_version)"
        return 0
    fi
    
    # 在 macOS 上，Perl 通常是系统自带，这里我们尝试使用 Homebrew
    if [[ "$OSTYPE" == "darwin"* ]]; then
        print_warning "系统 Perl 未找到，尝试使用 Homebrew 安装..."
        
        if command -v brew &> /dev/null; then
            if brew install perl; then
                print_success "Perl 安装成功"
                return 0
            else
                print_error "Homebrew 安装 Perl 失败"
                return 1
            fi
        else
            print_error "Perl 未安装且 Homebrew 不可用"
            print_info "请先运行脚本安装 Homebrew"
            return 1
        fi
    else
        print_error "自动安装 Perl 仅支持 macOS"
        return 1
    fi
}

# 检查并安装系统依赖
check_dependencies() {
    print_info "检查系统依赖并自动安装缺失组件..."
    
    local install_failed=false
    
    # 检查/安装 Homebrew（优先安装，因为其他工具可能依赖它）
    if ! install_homebrew; then
        print_warning "Homebrew 安装失败，某些功能可能受限"
        install_failed=true
    fi
    
    # 检查/安装 Xcode Command Line Tools（包含 Swift）
    if ! install_xcode_tools; then
        print_error "Xcode Command Line Tools 安装失败，这是必需的依赖"
        return 1
    fi
    
    # 检查/安装 CMake
    if ! install_cmake; then
        print_error "CMake 安装失败，这是必需的依赖"
        return 1
    fi
    
    # 检查/安装 Perl
    if ! install_perl; then
        print_error "Perl 安装失败，这是必需的依赖"
        return 1
    fi
    
    # 最终验证
    local all_deps_ok=true
    
    if ! command -v swift &> /dev/null; then
        print_error "Swift 仍然不可用"
        all_deps_ok=false
    fi
    
    if ! command -v cmake &> /dev/null; then
        print_error "CMake 仍然不可用"
        all_deps_ok=false
    fi
    
    if ! command -v perl &> /dev/null; then
        print_error "Perl 仍然不可用"
        all_deps_ok=false
    fi
    
    if [ "$all_deps_ok" = true ]; then
        print_success "所有系统依赖检查完成并已安装"
        return 0
    else
        print_error "某些依赖安装失败，请手动检查并安装"
        return 1
    fi
}

# 构建 MediaRemote Adapter
build_adapter() {
    print_info "构建 MediaRemote Adapter..."
    
    cd "$PROJECT_DIR/mediaremote-adapter"
    
    # 创建构建目录
    if [ ! -d "build" ]; then
        mkdir build
    fi
    
    cd build
    
    # 运行 CMake
    if ! cmake .. > build.log 2>&1; then
        print_error "MediaRemote Adapter CMake 配置失败"
        cat build.log
        exit 1
    fi
    
    # 构建项目
    if ! cmake --build . >> build.log 2>&1; then
        print_error "MediaRemote Adapter 构建失败"
        cat build.log
        exit 1
    fi
    
    cd "$PROJECT_DIR"
    print_success "MediaRemote Adapter 构建完成"
}

# 构建主项目
build_project() {
    print_info "构建主项目..."
    
    if ! swift build > build.log 2>&1; then
        print_error "主项目构建失败"
        cat build.log
        exit 1
    fi
    
    print_success "主项目构建完成"
}

# 安装命令
install_command() {
    print_info "开始安装 Music Monitor..."
    
    check_dependencies
    build_adapter
    build_project
    
    print_success "Music Monitor 安装完成！"
    echo ""
    echo "现在可以使用以下命令运行："
    echo "  $0 run --session \"your_session\""
    echo "  $0 run --gui --session \"your_session\""
}

# 运行命令
run_command() {
    local args=()
    local session=""
    local access_token=""
    local refresh_token=""
    local gui_mode=false
    local monitor_mode=false
    local saved_args_file="$PROJECT_DIR/.last_run_args"
    
    # 首先尝试加载配置文件
    load_config
    
    # 从配置文件中读取默认值
    if [ -n "$FEISHU_SESSION" ]; then
        session="$FEISHU_SESSION"
    fi
    if [ -n "$FEISHU_ACCESS_TOKEN" ]; then
        access_token="$FEISHU_ACCESS_TOKEN"
    fi
    if [ -n "$FEISHU_REFRESH_TOKEN" ]; then
        refresh_token="$FEISHU_REFRESH_TOKEN"
    fi
    if [ "$GUI_MODE" = "true" ]; then
        gui_mode=true
    fi
    
    # 解析命令行参数（会覆盖配置文件中的值）
    while [[ $# -gt 0 ]]; do
        case $1 in
            --session)
                session="$2"
                shift 2
                ;;
            --access-token)
                access_token="$2"
                shift 2
                ;;
            --refresh-token)
                refresh_token="$2"
                shift 2
                ;;
            --gui)
                gui_mode=true
                shift
                ;;
            --monitor)
                monitor_mode=true
                shift
                ;;
            *)
                print_error "未知参数: $1"
                exit 1
                ;;
        esac
    done
    
    # 保存启动参数供监控功能使用
    echo "$*" > "$saved_args_file"
    
    # 检查是否已经在运行
    if [ -f "$PID_FILE" ]; then
        local pid=$(cat "$PID_FILE")
        if ps -p $pid > /dev/null 2>&1; then
            print_error "Music Monitor 已经在运行 (PID: $pid)"
            echo "请先运行 '$0 stop' 停止现有进程"
            exit 1
        else
            print_warning "发现过时的 PID 文件，正在清理..."
            rm -f "$PID_FILE"
        fi
    fi
    
    # 执行日志轮转
    rotate_log
    
    # 构建运行参数
    if [ "$gui_mode" = true ]; then
        args+=("--gui")
    fi
    
    if [ -n "$session" ]; then
        args+=("--session" "$session")
    fi
    
    if [ -n "$access_token" ] && [ -n "$refresh_token" ]; then
        args+=("--access-token" "$access_token" "--refresh-token" "$refresh_token")
    fi
    
    print_info "启动 Music Monitor..."
    
    # 启动程序
    if [ "$gui_mode" = true ]; then
        # GUI 模式：后台运行
        nohup swift run MusicMonitor "${args[@]}" > "$LOG_FILE" 2>&1 &
        local pid=$!
        echo $pid > "$PID_FILE"
        print_success "Music Monitor GUI 模式已启动 (PID: $pid)"
        print_info "日志文件: $LOG_FILE"
        
        # 如果启用监控模式，启动监控守护进程
        if [ "$monitor_mode" = true ]; then
            print_info "启用监控模式..."
            monitor_daemon &
            local monitor_pid=$!
            echo $monitor_pid > "$PROJECT_DIR/monitor.pid"
            print_success "监控守护进程已启动 (PID: $monitor_pid)"
        fi
    else
        # CLI 模式：前台运行
        print_info "按 Ctrl+C 可安全退出（会自动清空飞书签名）"
        
        if [ "$monitor_mode" = true ]; then
            # CLI 监控模式：后台运行主程序，前台运行监控
            swift run MusicMonitor "${args[@]}" > "$LOG_FILE" 2>&1 &
            local pid=$!
            echo $pid > "$PID_FILE"
            print_success "Music Monitor CLI 模式已启动 (PID: $pid)"
            print_info "启用监控模式，按 Ctrl+C 停止监控..."
            monitor_daemon
        else
            # 普通 CLI 模式：前台运行
            swift run MusicMonitor "${args[@]}"
        fi
        
        # 清理 PID 文件（如果正常退出）
        rm -f "$PID_FILE"
    fi
}

# 停止命令
stop_command() {
    local stop_monitor=false
    
    # 停止监控守护进程
    if [ -f "$PROJECT_DIR/monitor.pid" ]; then
        local monitor_pid=$(cat "$PROJECT_DIR/monitor.pid")
        if ps -p $monitor_pid > /dev/null 2>&1; then
            print_info "停止监控守护进程 (PID: $monitor_pid)..."
            kill -TERM $monitor_pid 2>/dev/null || true
            stop_monitor=true
        fi
        rm -f "$PROJECT_DIR/monitor.pid"
    fi
    
    if [ ! -f "$PID_FILE" ]; then
        if [ "$stop_monitor" = true ]; then
            print_success "监控守护进程已停止"
        else
            print_warning "未找到运行中的 Music Monitor 进程"
        fi
        return 0
    fi
    
    local pid=$(cat "$PID_FILE")
    
    if ! ps -p $pid > /dev/null 2>&1; then
        print_warning "进程 $pid 不存在，清理过时的 PID 文件"
        rm -f "$PID_FILE"
        return 0
    fi
    
    print_info "正在停止 Music Monitor (PID: $pid)..."
    print_info "会先清空飞书签名，然后退出..."
    
    # 发送 SIGINT 信号，触发优雅退出
    kill -INT $pid 2>/dev/null
    
    # 等待进程退出
    local count=0
    while ps -p $pid > /dev/null 2>&1 && [ $count -lt 15 ]; do
        sleep 1
        count=$((count + 1))
        echo -n "."
    done
    
    echo ""
    
    # 检查是否已经退出
    if ps -p $pid > /dev/null 2>&1; then
        print_warning "进程未在规定时间内退出，强制终止"
        kill -KILL $pid 2>/dev/null || true
    else
        print_success "Music Monitor 已安全停止（飞书签名已清空）"
    fi
    
    # 清理文件
    rm -f "$PID_FILE"
    
    if [ "$stop_monitor" = true ]; then
        print_success "监控守护进程已停止"
    fi
}

# 重启命令
restart_command() {
    print_info "重启 Music Monitor..."
    
    # 保存当前参数
    local current_args=""
    if [ -f "$PID_FILE" ]; then
        # 尝试从日志中恢复启动参数
        if grep -q "swift run.*--session" "$LOG_FILE"; then
            current_args=$(grep "swift run.*--session" "$LOG_FILE" | tail -1 | sed 's/.*swift run.*MusicMonitor//')
        fi
    fi
    
    # 停止现有进程
    stop_command
    
    # 等待一秒
    sleep 1
    
    # 重新启动
    if [ -n "$current_args" ]; then
        print_info "使用之前的参数重新启动..."
        # 重新解析参数并运行
        eval "run_command $current_args"
    else
        print_warning "无法获取之前的启动参数，请手动指定"
        print_info "例如：$0 run --session \"your_session\""
    fi
}

# 状态命令
status_command() {
    local has_process=false
    
    # 检查主进程
    if [ -f "$PID_FILE" ]; then
        local pid=$(cat "$PID_FILE")
        if ps -p $pid > /dev/null 2>&1; then
            print_success "Music Monitor 正在运行 (PID: $pid)"
            has_process=true
        else
            print_warning "PID 文件存在但进程不存在，清理过时文件"
            rm -f "$PID_FILE"
        fi
    fi
    
    # 检查监控守护进程
    if [ -f "$PROJECT_DIR/monitor.pid" ]; then
        local monitor_pid=$(cat "$PROJECT_DIR/monitor.pid")
        if ps -p $monitor_pid > /dev/null 2>&1; then
            print_success "监控守护进程正在运行 (PID: $monitor_pid)"
            has_process=true
        else
            print_warning "监控 PID 文件存在但进程不存在，清理过时文件"
            rm -f "$PROJECT_DIR/monitor.pid"
        fi
    fi
    
    if [ "$has_process" = false ]; then
        print_info "Music Monitor 未运行"
    fi
    
    # 显示配置信息
    if [ -f "$CONFIG_FILE" ]; then
        print_info "配置文件: $CONFIG_FILE"
    fi
    
    # 显示日志信息
    if [ -f "$LOG_FILE" ]; then
        local log_size=$(du -h "$LOG_FILE" 2>/dev/null | cut -f1)
        print_info "日志文件: $LOG_FILE (大小: $log_size)"
    fi
}

# 配置命令
config_command() {
    create_default_config
    print_success "配置文件已创建: $CONFIG_FILE"
    print_info "请编辑配置文件设置默认参数"
}

# 监控命令
monitor_command() {
    if [ -f "$PROJECT_DIR/monitor.pid" ]; then
        local monitor_pid=$(cat "$PROJECT_DIR/monitor.pid")
        if ps -p $monitor_pid > /dev/null 2>&1; then
            print_warning "监控守护进程已在运行 (PID: $monitor_pid)"
            return 0
        else
            rm -f "$PROJECT_DIR/monitor.pid"
        fi
    fi
    
    print_info "启动监控守护进程..."
    monitor_daemon &
    echo $! > "$PROJECT_DIR/monitor.pid"
    print_success "监控守护进程已启动"
}

# 清理命令
clean_command() {
    print_info "清理构建文件和缓存..."
    
    # 停止运行中的进程
    if [ -f "$PID_FILE" ]; then
        print_info "先停止运行中的进程..."
        stop_command
    fi
    
    # 清理构建文件
    if [ -d "$PROJECT_DIR/.build" ]; then
        rm -rf "$PROJECT_DIR/.build"
        print_success "已清理 .build 目录"
    fi
    
    # 清理适配器构建文件
    if [ -d "$PROJECT_DIR/mediaremote-adapter/build" ]; then
        rm -rf "$PROJECT_DIR/mediaremote-adapter/build"
        print_success "已清理 mediaremote-adapter/build 目录"
    fi
    
    # 清理日志文件和轮转日志
    if [ -f "$LOG_FILE" ]; then
        rm -f "$LOG_FILE"
        print_success "已清理日志文件"
    fi
    
    # 清理轮转的日志文件
    for i in $(seq 1 $MAX_LOG_FILES); do
        if [ -f "${LOG_FILE}.$i" ]; then
            rm -f "${LOG_FILE}.$i"
        fi
    done
    
    # 清理 PID 文件
    if [ -f "$PID_FILE" ]; then
        rm -f "$PID_FILE"
        print_success "已清理 PID 文件"
    fi
    
    # 清理监控 PID 文件
    if [ -f "$PROJECT_DIR/monitor.pid" ]; then
        rm -f "$PROJECT_DIR/monitor.pid"
        print_success "已清理监控 PID 文件"
    fi
    
    # 清理保存的启动参数
    if [ -f "$PROJECT_DIR/.last_run_args" ]; then
        rm -f "$PROJECT_DIR/.last_run_args"
        print_success "已清理保存的启动参数"
    fi
    
    print_success "清理完成"
}

# 主函数
main() {
    # 切换到项目目录
    cd "$PROJECT_DIR"
    
    # 检查参数
    if [ $# -eq 0 ]; then
        show_help
        exit 1
    fi
    
    # 解析命令
    case $1 in
        install)
            install_command
            ;;
        run)
            shift
            run_command "$@"
            ;;
        stop)
            stop_command
            ;;
        restart)
            restart_command
            ;;
        status)
            status_command
            ;;
        clean)
            clean_command
            ;;
        config)
            config_command
            ;;
        monitor)
            monitor_command
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            print_error "未知命令: $1"
            echo ""
            show_help
            exit 1
            ;;
    esac
}

# 脚本入口点
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi