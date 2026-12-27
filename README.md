# 🎮 Arcade Gamelist Convertor by Zulali

Convert arcade DAT, JSON, and CSV game lists into clean XML files
from one folder in a single run.

---

## 📋 Overview

Arcade Gamelist Convertor turns arcade ROM and game metadata lists
from DAT, JSON, and CSV files into structured XML gamelists. It
runs a single launcher over three PowerShell modules so you can
generate XML files ready for Playnite's MAME Utility addon (and
other frontends) to rename imported ROM entries cleanly without
touching the actual ROM zip files.

---

## ✨ Features

- **⚡ Batch Processing:** Processes DAT, JSON, and CSV source files
  from the script folder in one run.
- **🧩 Modular Backend:** Uses separate `DAT2XML.ps1`, `JSON2XML.ps1`, and
  `CSV2XML.ps1` PowerShell scripts for each input format.
- **🎮 Playnite Ready:** Outputs XML lists (such as converting `mame.csv`
  from Tiny Best Set: GO! to XML) for the MAME Utility addon in
  Playnite to rename imported arcade entries automatically.
- **📊 Clear Progress Lines:** Displays live status for each format
  (DAT, JSON, CSV) and prints a final summary.
- **✅ Exit Status Reporting:** Reports `Conversion completed successfully.` or `Conversion completed with errors.` when done.

---

## ⚙️ How It Works

1. **📂 Folder Check:** `Convertor.cmd` scans the script folder for DAT,
   JSON, and CSV input files alongside the PowerShell modules.
2. **🔍 DAT Conversion:** Calls `DAT2XML.ps1` and prints `Processing DAT files... Please wait.` while building XML output.
3. **🔍 JSON Conversion:** Calls `JSON2XML.ps1` and prints `Processing JSON files... Please wait.` while building XML output.
4. **🔍 CSV Conversion:** Calls `CSV2XML.ps1` and prints `Processing CSV files... Please wait.` while building XML output.
5. **✅ Final Status:** Prints `Conversion finished.` followed by
   `Conversion completed successfully.` or `Conversion completed with errors.`

---

## 📦 Contents

- 📄 `Convertor.cmd` (console launcher and status handler)
- 📄 `DAT2XML.ps1` (DAT to XML conversion script)
- 📄 `JSON2XML.ps1` (JSON to XML conversion script)
- 📄 `CSV2XML.ps1` (CSV to XML conversion script)
- 📄 `LICENSE.txt` (separate MIT license file)
- 📄 `Readme.txt` (this documentation file)
- 📂 `Samples` (separate folder of sample gamelist inputs):
  - `ClrMamePro.dat` (minimal ClrMamePro DAT test template with 3
    sample entries; format used across MAME and FinalBurn Neo
    sets to track ROM names and CRC hashes)
  - `LogiqxXMLDAT.dat` (minimal Logiqx XML DAT test template with 3
    sample entries; schema widely used by ROM managers and curated
    sets such as Tiny Best Set: GO!)
  - `mame.csv` (CSV game list of 39,495 titles from Tiny Best Set:
    GO!; can be converted to XML for renaming ROM entries using
    Playnite's MAME Utility addon)
  - `mame-index.json` (structured JSON game index of 43,050 titles
    cached by Playnite's MAME DAT Metadata addon)

---

## ▶️ Usage

1. 📂 Keep `Convertor.cmd`, `DAT2XML.ps1`, `JSON2XML.ps1`, and
   `CSV2XML.ps1` together in the same folder.
2. 📥 Place your DAT, JSON, or CSV source files into that folder
   (or copy the four test files from `Samples` to try a run).
3. ▶️ Double-click `Convertor.cmd` to start converting.
4. ✅ Wait for `Conversion completed successfully.` before closing
   the window.
5. 🎮 **Optional (Playnite):** Point the MAME Utility addon settings
   to the generated XML file (for example from `mame.csv`), then
   rename your imported arcade entries from `Extensions > MAME Utility`.
6. 🧹 **Cleanup:** Delete any generated XML files or source copies you
   no longer need.

---

## 💻 Requirements

- 🪟 Windows 10 or Windows 11
- 💻 Windows PowerShell (built into Windows)
- 📄 Valid DAT, JSON, or CSV input files

---

## 📌 Notes

- ⚠️ Keep all three `.ps1` backend scripts next to `Convertor.cmd` so
  each conversion stage can run.
- 💡 Source DAT, JSON, and CSV files stay intact after XML output
  is written, and Playnite's MAME Utility addon only renames
  library entries without altering your original ROM zip files.
- 💡 Curated handheld packs like Tiny Best Set: GO! supply CSV and
  XML gamelists (such as `miyoogamelist.xml`) so real arcade titles
  appear instead of raw ROM zip names.
- 📜 License terms are kept separately in `LICENSE.txt`.

---

## 🛠️ Troubleshooting

- **🔧 Module not found:** Confirm `DAT2XML.ps1`, `JSON2XML.ps1`, and
  `CSV2XML.ps1` are in the same folder as `Convertor.cmd`.
- **🔧 `Conversion completed with errors.`:** Check that your input DAT,
  JSON, or CSV files are valid UTF-8 text and not open in another
  program.
- **🔧 PowerShell execution blocked:** Run `Convertor.cmd` directly so
  it invokes PowerShell with its built-in bypass parameters.

---

## ⚠️ Disclaimer

All materials provided here are offered **"as is"**, without warranty of any kind, express or implied, under the terms of the included MIT License.

- **Use at Your Own Risk:** Using or applying any of these materials may alter files, settings, or behavior. Always back up your important data and review documentation before use.
- **Limitation of Liability:** The author (Zulali) shall not be held liable for any data loss, damages, disruptions, or unintended consequences resulting from the use, misuse, or inability to use these materials.
- **No Affiliation:** All projects provided here are independent creations and are not affiliated with, endorsed by, or sponsored by any third parties.
- **Trademarks & Third-Party Components:** All product names, logos, and brands are property of their respective owners. Any bundled or referenced third-party components remain subject to their own respective licenses. Users are solely responsible for complying with all applicable third-party terms.

---

## 🏷️ About

```text
===================================================================
                   _____ _____ __    _____ __    __
                  |__   |  |  |  |  |  _  |  |  |  |
                  |   __|  |  |  |__|     |  |__|  |
                  |_____|_____|_____|__|__|_____|__|

PROJECT: Arcade Gamelist Convertor
VERSION: v0.79 by Zulali 12/12/2026
===================================================================
```

### 📝 Changelog

- v0.79 (12/12/2026): Initial baseline release.

---

## 🖥️ Screenshots

![](./Arcade%20Gamelist%20Convertor%20v0.79%20%5BConvertor%5D.png)

> **1. Convertor — Start Prompt (`Convertor.cmd`):** Scans the script folder, lists all detected `DAT`, `JSON`, and `CSV` input files with the total file count, and prompts `Do you want to start conversion? (Y/N):`.

<br>

![](./Arcade%20Gamelist%20Convertor%20v0.79%20%5BConvertor%5D%20Success.png)

> **2. Convertor — Completed (`Convertor.cmd`):** Displays each generated `.xml` file with converted title counts, prints the overall conversion summary, and confirms `Conversion completed successfully.`
