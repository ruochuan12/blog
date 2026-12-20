#!/usr/bin/env bash

# 确保脚本抛出遇到的错误
set -euo pipefail

VERSION=$(grep version package.json | sed -E 's/^.*"([^"]+)".*$/\1/')

# 生成静态文件
# CI 中已单独执行过构建，可用 SKIP_BUILD=1 跳过，避免重复构建
if [ "${SKIP_BUILD:-0}" != "1" ]; then
	npm run build
fi

# 进入生成的文件夹
# cd docs/.vuepress/dist
cd doc_build

# 如果是发布到自定义域名
# echo 'www.lxchuan12.cn' > CNAME
# echo 'ruochuan12.github.io' > CNAME

git init
git config user.name 'ruochuan'
git config user.email 'lxchuan12@163.com'
git add -A

if git diff --cached --quiet; then
	echo "构建产物没有变化，跳过提交"
else
	git commit -m "Release $VERSION"
fi

# 推送依赖 secrets.TOKEN_GITHUB，缺失时 git 只会返回 128，这里提前给出明确提示
if [ -z "${GITHUB_TOKEN:-}" ]; then
	echo "错误：环境变量 GITHUB_TOKEN 为空，无法推送到 ruochuan12/ruochuan12.github.io" >&2
	echo "请在仓库 Settings -> Secrets and variables -> Actions 中配置 TOKEN_GITHUB，" >&2
	echo "该 token 需要对 ruochuan12/ruochuan12.github.io 有 Contents: Read and write 权限。" >&2
	exit 1
fi

# 如果发布到 https://ruochuan12.github.io
# git push -f git@github.com:ruochuan12/ruochuan12.github.io.git master
git push -f "https://x-access-token:${GITHUB_TOKEN}@github.com/ruochuan12/ruochuan12.github.io.git" master

# 暂时手动同步，直接push不会自动部署
# git remote add origin https://ruochuan12:${GITEE_TOKEN}@gitee.com/lxchuan12/lxchuan12.git
# git push origin HEAD:master --force

# 同步gitee.com/lxchuan12/lxchuan12
# git push -f https://lxchuan12:${GITEE_TOKEN}@gitee.com/lxchuan12/lxchuan12.git master
# 如果发布到 https://<USERNAME>.github.io/<REPO>
# git push -f git@github.com:<USERNAME>/<REPO>.git master:gh-pages

cd -
