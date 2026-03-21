#!/bin/bash
echo "正在配置 Docker 代理并拉取镜像..."
echo "代理地址: http://192.168.8.11:7890"
echo ""

# 设置临时环境变量
export HTTP_PROXY="http://192.168.8.11:7890"
export HTTPS_PROXY="http://192.168.8.11:7890"
export http_proxy="http://192.168.8.11:7890"
export https_proxy="http://192.168.8.11:7890"

echo "开始拉取 jupyter/pyspark-notebook 镜像..."
docker pull jupyter/pyspark-notebook:latest

echo ""
if [ $? -eq 0 ]; then
    echo "✅ 镜像拉取成功！"
else
    echo "❌ 镜像拉取失败"
fi
