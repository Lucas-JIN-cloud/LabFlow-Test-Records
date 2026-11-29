# 上传到 GitHub（三步）

这个文件夹已经是一个完整的 git 仓库（1 个提交，26 个文件），只差最后一步推送。

## 1. 创建空仓库

打开 <https://github.com/new>：

- Repository name：`LabFlow-Test-Records`
- 选 **Public**（Private 的话助教打不开博客里的链接）
- **不要**勾 “Add a README file”、不要选 .gitignore / license

## 2. 生成 token

<https://github.com/settings/tokens> → Generate new token（classic）→ 勾选 `repo` → 生成后复制。

GitHub 已经不支持用登录密码推送，必须用 token。

## 3. 一键推送

在文件夹里右键 → “使用 PowerShell 运行” `push-to-github.ps1`，粘贴 token 即可。

或者手动：

```powershell
cd <这个文件夹>
git remote add origin https://github.com/Lucas-JIN-cloud/LabFlow-Test-Records.git
git branch -M main
git push -u origin main
```

推送成功后，博客里的链接 <https://github.com/Lucas-JIN-cloud/LabFlow-Test-Records> 就能打开了。

## 如果改了仓库名或账号

告诉帮你写博客的人，把链接里的 `Lucas-JIN-cloud/LabFlow-Test-Records` 换掉即可（博客里有三处）。

## 网络提示

`github.com` 在国内经常连不上。如果 `git push` 卡住或超时：

- 先确认浏览器能打开 GitHub（必要时开代理）；
- 或在 GitHub 网页上用 “uploading an existing file” 直接拖入这个文件夹（不推荐，会丢提交历史）。
