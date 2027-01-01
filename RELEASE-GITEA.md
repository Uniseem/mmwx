# 发版

在[个人 Gitea](https://gitea.anylocate.cc/anylocate/mmwx/actions) 选择 `main`，设置 `release_tag` 为本次版本标签。推送受保护的版本标签也会启动发版。使用同一提交构建。日常推送不发版。

## macOS

在本机先构建 controller/web，再分别编译 controller 和 agent 的 darwin/amd64、darwin/arm64 成品。版本号与 Gitea 的 release_tag 一致。打包、签名和公证均由维护者在自己的 Mac 上完成。

## 下载和发布

从同一条成功的 Gitea 流水线下载 `binaries` 的作业归档。只取各归档中 `release-files/` 目录内的文件，核对版本、提交和架构。加入本机生成的 macOS 成品。将成品原样上传到同一标签的 GitHub Release 草稿，检查校验值后再发布。GitHub Actions 不构建发布包。

## 容器镜像

- ghcr.io/fengyuchen1314/mmwx-agent（linux/amd64）。可用 IMAGE_OVERRIDE_AGENT 指定有权限的目标。
- ghcr.io/fengyuchen1314/mmwx-controller（linux/amd64）。可用 IMAGE_OVERRIDE_CONTROLLER 指定有权限的目标。

## 构建条件

- 默认生成 OCI 归档。需要推送时，在个人 Gitea 设置 Actions Secrets 中的 GHCR_USER 和 GHCR_TOKEN，将令牌设为掩码，发版流水线传 push_images=1。

使用 Release 工作流。核对归档内的 commit、tag 和 sha256 后解开 bundle.tar.gz，发版产物保留 14 天。仅在明确授权时填写推送开关或手动发布作业名。
