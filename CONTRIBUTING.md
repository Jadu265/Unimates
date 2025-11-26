# Contributing

Short guide so teammates can push branches to this repository.

1) Branches already created for you
- `adiba-zahin-prattasha`
- `najir4321`
- `jadu265`

2) If you have Write access — copy-paste these commands (PowerShell)

```powershell
git clone https://github.com/ahalimcse20-droid/unimatesapps.git
cd unimatesapps

# Checkout your assigned branch (example: Adiba)
git fetch origin
git checkout -b adiba-zahin-prattasha origin/adiba-zahin-prattasha

# Make changes, then:
git add .
git commit -m "feat: short description"
git push --set-upstream origin adiba-zahin-prattasha
```

Or create your own feature branch and push:

```powershell
git checkout -b yourname/feature
git push --set-upstream origin yourname/feature
```

3) If push fails
- Check you have `Write` permission: Repository → `Settings` → `Manage access` (owner can set role to `Write`).
- If you see "permission denied", you are not allowed to push — ask the repo owner to give `Write` permission.
- If branch-protection blocks direct push, open a Pull Request instead.

4) Owner: Quick API (optional)
- To add a collaborator with `push` permission via API:

```bash
curl -X PUT -H "Authorization: token <PAT>" -H "Accept: application/vnd.github+json" \
  -d '{"permission":"push"}' \
  "https://api.github.com/repos/ahalimcse20-droid/unimatesapps/collaborators/USERNAME"
```

5) Contact
- If something still doesn't work, ping the owner `ahalimcse20-droid` on the team chat and include the exact error message.

Thank you — keep commits small and open PRs for review.
