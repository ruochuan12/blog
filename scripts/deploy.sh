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

# GitHub Pages 默认走 Jekyll，会跳过 _ 开头的文件（如 create-vue/examples/__dirname.html）
touch .nojekyll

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

# 推送使用 SSH deploy key（添加在 ruochuan12/ruochuan12.github.io 的 Settings -> Deploy keys，需勾选 Allow write access）
SSH_KEY_PATH="${SSH_KEY_PATH:-$HOME/.ssh/blog_deploy_key}"

if [ ! -f "$SSH_KEY_PATH" ]; then
	echo "错误：找不到 SSH 私钥 $SSH_KEY_PATH，无法推送到 ruochuan12/ruochuan12.github.io" >&2
	echo "本地部署：把 deploy key 私钥放到 $SSH_KEY_PATH，或用 SSH_KEY_PATH=... 指定路径。" >&2
	echo "CI 部署：在仓库 Secrets 中配置 SSH_DEPLOY_KEY（私钥内容），workflow 会写入 $SSH_KEY_PATH。" >&2
	exit 1
fi

# 默认忽略 ~/.ssh/config，确保本地和 CI 都只用这把 deploy key（需要 ProxyCommand 等自定义配置时用 SSH_CONFIG_FILE 指定）
SSH_CONFIG_FILE="${SSH_CONFIG_FILE:-/dev/null}"

export GIT_SSH_COMMAND="ssh -F ${SSH_CONFIG_FILE} -i ${SSH_KEY_PATH} -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new"

# 如果发布到 https://ruochuan12.github.io
# 站点仓库是纯构建产物，保持单提交历史，所以仍需 force push；
# 但先用 ls-remote 取远端当前提交作为 lease，远端被别人改过时推送会被拒绝，而不是直接覆盖
git remote add origin git@github.com:ruochuan12/ruochuan12.github.io.git
REMOTE_SHA=$(git ls-remote origin master | cut -f1)

if [ -n "$REMOTE_SHA" ]; then
	git push --force-with-lease=master:"$REMOTE_SHA" origin master
else
	# 远端还没有 master（空仓库）时没有可 lease 的提交
	git push origin master
fi

# 暂时手动同步，直接push不会自动部署
# git remote add origin https://ruochuan12:${GITEE_TOKEN}@gitee.com/lxchuan12/lxchuan12.git
# git push origin HEAD:master --force

# 同步gitee.com/lxchuan12/lxchuan12
# git push -f https://lxchuan12:${GITEE_TOKEN}@gitee.com/lxchuan12/lxchuan12.git master
# 如果发布到 https://<USERNAME>.github.io/<REPO>
# git push -f git@github.com:<USERNAME>/<REPO>.git master:gh-pages

cd -
