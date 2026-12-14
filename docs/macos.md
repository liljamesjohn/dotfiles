# macOS: manual setup

Settings that `defaults` can't make reliably, so they're done by hand on each new Mac, after the first `chezmoi apply` (the rest: `home/.chezmoiscripts/run_onchange_after_40-macos-defaults.sh.tmpl`).

## 1. Finder sidebar

**Finder → Settings… (⌘,) → Sidebar.** Finder stores the sidebar in binary files under `~/Library/Application Support/com.apple.sharedfilelist/`, which `defaults` can't edit.

| Section | Item | Show |
|---|---|---|
| — | Recents | ☐ |
| — | Shared | ☐ |
| Favourites | Applications | ☑ |
| Favourites | Desktop | ☐ |
| Favourites | Documents | ☑ |
| Favourites | Downloads | ☑ |
| Favourites | Movies | ☐ |
| Favourites | Music | ☐ |
| Favourites | Pictures | ☐ |
| Locations | iCloud Drive | ☐ |
| Locations | Cloud Storage | ☐ |
| Locations | Home folder | ☑ |
| Locations | This Mac (your Mac's name) | ☐ |
| Locations | Hard disks | ☐ |
| Locations | External disks | ☐ |
| Locations | CDs, DVDs and iOS Devices | ☐ |
| Locations | AirDrop | ☐ |
| Locations | Bonjour computers | ☐ |
| Locations | Connected servers | ☐ |
| Locations | Bin | ☐ |
| Tags | Recent Tags | ☑ |

Then drag `~/Pictures/Screenshots` and `~/Developer` (both made by the first apply) from a Finder window into Favourites, and order them: Applications, Documents, Downloads, Screenshots, Developer.

## 2. Downloads folder view

Saved in the folder's own hidden `.DS_Store` file, not in Finder's preferences.

1. Open **Downloads** in Finder and press **⌘J** (View Options).
2. Set **Group By** to **None** and **Sort By** to **Date Added**.
3. Close the window. **Don't click "Use as Defaults"**: it would apply to every folder.

## 3. Home folder view

Also saved in the folder's own `.DS_Store` file.

1. Open your **home folder** in Finder and press **⌘J**.
2. Set:
   - **Group By:** None
   - **Sort By:** Name
   - **Icon size:** small
   - **Text size:** 13
   - **Show Columns:** Date Modified, Size, Kind (everything else unticked)
   - **Use relative dates:** ☑
   - **Show icon preview:** ☑
3. Close the window. **Don't click "Use as Defaults".**

"Calculate all sizes" and showing the Library folder are set by the apply.

## 4. Permission prompt

The first apply asks whether your terminal can control **System Events**. Click **Allow** so dark mode applies straight away; if you deny it, dark mode still applies at your next login. To change the answer later: **System Settings → Privacy & Security → Automation**.

## 5. Finish

Log out and back in, so the keyboard, trackpad and window settings take effect.

## After a major macOS update

- If `~/Library` is hidden again, run `chflags nohidden ~/Library`.
- Check that the sidebar and the folder views above haven't been reset.
