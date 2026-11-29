# Uploading to GitHub (three steps)

This folder is already a complete git repository (three commits, all files ready). Only the push is left.

## 1. Create an empty repository

Open <https://github.com/new>:

- Repository name: `LabFlow-Test-Records`
- Visibility: **Public** (a private repo would make the links in the blog unusable for graders)
- **Do not** add a README, .gitignore or license

## 2. Generate a token

<https://github.com/settings/tokens> → Generate new token (classic) → tick `repo` → copy the token.

GitHub no longer accepts account passwords for pushing; a token is required.

## 3. Push

Right-click `push-to-github.ps1` → Run with PowerShell, then paste the token. The script adds the remote, creates `main`, pushes, and removes the token from the git config afterwards.

Or do it manually:

```powershell
cd <this folder>
git remote add origin https://github.com/Lucas-JIN-cloud/LabFlow-Test-Records.git
git branch -M main
git push -u origin main
```

When the push succeeds, <https://github.com/Lucas-JIN-cloud/LabFlow-Test-Records> becomes available and the links in the testing post resolve.

## If the account or repository name differs

Change `Lucas-JIN-cloud/LabFlow-Test-Records` in the three links inside the testing post.

## Network note

`github.com` is often unreachable from mainland networks. If `git push` hangs or times out, confirm the repository page opens in a browser first (a proxy may be needed).
