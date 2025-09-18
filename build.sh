#!/bin/bash

# Music Monitor Build Script

echo "🎵 Building Music Monitor..."

# 检查 Swift 版本
if ! command -v swift &> /dev/null; then
    echo "❌ Swift not found. Please install Swift from https://swift.org"
    exit 1
fi

# 构建 MediaRemote Adapter
echo "📦 Building MediaRemote Adapter..."
cd ../mediaremote-adapter
if [ ! -d "build" ]; then
    mkdir build
fi
cd build

# 检查 cmake
if command -v cmake &> /dev/null; then
    cmake .. && cmake --build .
    if [ $? -ne 0 ]; then
        echo "❌ Failed to build MediaRemote Adapter"
        exit 1
    fi
    echo "✅ MediaRemote Adapter built successfully"
else
    echo "⚠️  CMake not found. Please install MediaRemote Adapter manually"
fi

# 返回项目根目录
cd ../../MusicMonitor

# 构建 Swift 项目
echo "🚀 Building Swift project..."
swift build

if [ $? -eq 0 ]; then
    echo "✅ Music Monitor built successfully!"
    echo ""
    echo "📋 Usage Instructions:"
    echo "  GUI Mode:   swift run MusicMonitor --gui"
    echo "  CLI Mode:   swift run MusicMonitor --access-token <token> --refresh-token <token>"
    echo ""
    echo "🔧 Setup:"
    echo "  1. Build MediaRemote Adapter framework manually if cmake is not available"
    echo "  2. Get Feishu API tokens from Feishu Open Platform"
    echo "  3. Copy MediaRemoteAdapter.framework to /usr/local/Frameworks/ or app bundle"
else
    echo "❌ Failed to build Music Monitor"
    exit 1
fi