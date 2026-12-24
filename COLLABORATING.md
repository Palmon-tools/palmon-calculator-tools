# Working together on the Palmon calculator tools (beginner guide)

No programming tools or Git experience needed. You only need a free GitHub account and **GitHub Desktop**.

Repository: https://github.com/Palmon-tools/palmon-calculator-tools

## Part A – One-time setup

### 1. Create a GitHub account
1. Go to https://github.com and click **Sign up**.
2. Send your **GitHub username** to the repository owner.

### 2. Accept the invitation
The owner adds you as a collaborator (see "For the owner" below). You get an email – click **Accept invitation**. Without this step you can look at the project but not change it.

### 3. Install GitHub Desktop
1. Download it from https://desktop.github.com and install it.
2. Open it and click **Sign in to GitHub.com** (use the account from step 1).

### 4. Download ("clone") the project
1. In GitHub Desktop: **File → Clone repository…**
2. Select the tab **GitHub.com**, pick `Palmon-tools/palmon-calculator-tools`.
3. Choose a folder on your computer (e.g. `Documents\GitHub`) and click **Clone**.

You now have a full copy of the project on your computer.

### 5. (Only if you want to regenerate the calculators) Install Python
The `.html` calculators are generated from the `build_*.py` scripts.
1. Install Python from https://www.python.org/downloads/ (tick **Add Python to PATH** in the installer).
2. Open the project folder, click in the address bar of Explorer, type `cmd`, press Enter.
3. Run: `python build_building_calculator.py`

If you only change data files, images or text, you do not need Python.

For editing code, any text editor works (e.g. Notepad++ or the free VS Code: https://code.visualstudio.com).

## Part B – Daily workflow (the 5 steps)

Always follow this order, it avoids almost all problems:

1. **Get the latest changes first**
   In GitHub Desktop click **Fetch origin**, and if it shows **Pull origin**, click that.
2. **Make your changes** in the project folder (edit files, run the build script, …).
3. **Review**: GitHub Desktop lists all changed files on the left. Untick files you do not want to include.
4. **Commit** (= save a snapshot): bottom left, write a short summary, e.g. `Add target level per building`, click **Commit to main**.
5. **Push** (= upload): click **Push origin**. Now the owner can see your work.

> If you changed a `build_*.py` script, run it and commit the regenerated `.html` too – the website uses the `.html` files.

## Part C – Safer way: use a branch (recommended)

Instead of committing directly to `main`, work on your own branch so nothing breaks the main version:

1. **Current Branch → New Branch**, give it a name like `anna-target-levels`.
2. Do steps 2–5 above (commit and push as usual).
3. In GitHub Desktop click **Create Pull Request** – this opens GitHub in your browser. Click **Create pull request**.
4. The owner reviews it and clicks **Merge**. Afterwards switch back to `main` and click **Pull origin**.

## Part D – Changing a small thing without installing anything

Directly on GitHub: open the file in the repository → click the **pencil icon** (Edit) → change it → **Commit changes**. Good for typos or small text edits. Not suitable for the large generated `.html`/`.json` files.

## Troubleshooting

| Problem | What to do |
|---|---|
| "Push" is rejected / says you are behind | Click **Fetch origin → Pull origin**, then **Push origin** again. |
| Merge conflict message | Don't panic, don't force anything – message the owner. GitHub Desktop can open the conflicting file in your editor; keep both changes' intent, save, and commit. |
| You made a mistake before committing | Right-click the file in GitHub Desktop → **Discard changes**. |
| You made a mistake after committing | Right-click the commit in the **History** tab → **Revert changes in commit**. |
| 403 / "permission denied" | The invitation was not accepted yet, or you are signed in with the wrong account. |

Rules of thumb: pull before you start, commit small and often, never edit the same file at the same time as the other person without telling them.

---

## For the owner: adding your friend

1. Open https://github.com/Palmon-tools/palmon-calculator-tools → **Settings → Collaborators** (for an organization repo: **Settings → Collaborators and teams**, or invite her to the organization **Palmon-tools** under **People → Invite member**).
2. Click **Add people**, enter her GitHub username, choose the role **Write**.
3. She receives an email invitation and must accept it.
4. Optional safety: under **Settings → Branches** add a branch protection rule for `main` requiring a pull request before merging, so changes are always reviewed.
