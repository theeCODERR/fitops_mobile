# Publish this repo to GitHub

The app is already a local Git repo with an initial commit on `main`.

## 1. Log in to GitHub (once)

```bash
gh auth login -h github.com
```

Choose **GitHub.com** → **HTTPS** → authenticate in the browser.

## 2. Create the remote repo and push

From this directory (`fitops_mobile`):

```bash
gh repo create fitops_mobile \
  --public \
  --description "FitOps gym management — Flutter Android app (Firebase, shared with FitOps web)" \
  --source=. \
  --remote=origin \
  --push
```

Repo URL will be: **https://github.com/theeCODERR/fitops_mobile**

### Already created the empty repo on GitHub?

```bash
git remote add origin https://github.com/theeCODERR/fitops_mobile.git
git push -u origin main
```

## 3. Optional — SSH instead of HTTPS

```bash
git remote set-url origin git@github.com:theeCODERR/fitops_mobile.git
git push -u origin main
```
