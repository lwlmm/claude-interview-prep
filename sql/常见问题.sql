-- 之前建立的spark session 如果没有被正确清除的话可能导致AM资源耗尽无法创建新的session.运行如下命令：

docker exec resourcemanager yarn application -list 2>&1 | grep "application_" | awk '{print $1}' | while read app; do echo "Killing $app..."; docker exec resourcemanager yarn application -kill $app 2>&1; done

-- 或手动执行：
docker exec resourcemanager yarn application -list 2>&1 | grep "application_"

docker exec resourcemanager yarn application -kill app_xxxxxxxx