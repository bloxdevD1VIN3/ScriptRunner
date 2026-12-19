# Universal Script & Command Terminal

![Universal Script & Command Terminal Preview](screenshot.png)

An open-source, lightweight Windows GUI terminal built in pure PowerShell and Windows Forms (`System.Windows.Forms`). Available as a **direct `.exe` file with zero setup required** or as a transparent `.ps1` script—run PowerShell and Command Prompt blocks interactively, execute multiple script formats without popup windows, and save reusable commands as persistent JSON shortcuts with built-in Administrator privileges.

Fork it, modify the UI, add new script handlers, or submit a Pull Request!

## Features

- **Direct `.exe` Without Setup:** Download and double-click the standalone `.exe`—no installers, dependencies, or configuration needed.
- **Interactive `PS>` and `CMD>` Terminal:** Type commands directly into the dark-mode console window. Press `Enter` to execute or `Shift + Enter` for multi-line script blocks.
- **Zero Popup Windows:** Executes CMD, batch, and external scripts silently and routes standard output and errors directly into the built-in console.
- **Multi-Format Script Launcher:** Browse and run `.ps1`, `.bat`, `.cmd`, `.vbs`, `.reg`, and `.py` files from one interface.
- **Persistent Shortcut System:** Save any single-line command, multi-line script block, or file path to a portable `shortcuts.json` file stored right next to the app.
- **Built-In Admin Elevation:** Automatically launches with Administrator privileges so system tweaks, DNS flushes, and Registry imports work immediately.

## Built-In Terminal Commands

| Command | Action |
| :--- | :--- |
| `cmd` | Switches the active prompt to Command Prompt (`CMD> `) |
| `powershell` / `pwsh` | Switches the active prompt to PowerShell (`PS> `) |
| `cls` / `clear` | Clears the terminal output screen |
| `Enter` | Executes the current command or block |
| `Shift + Enter` | Inserts a new line for multi-line commands |

## Getting Started

### Option 1: Direct `.exe` File (Zero Setup)
1. Download the latest `.exe` from the **Releases** page.
2. Place it in its own folder (e.g., `C:\Tools\ScriptRunner\`) so `shortcuts.json` stays organized alongside it.
3. Double-click the `.exe` and approve the Windows UAC prompt.

### Option 2: PowerShell Script (`.ps1`)
1. Clone or download this repository.
2. Right-click `ScriptRunner.ps1` and select **Run with PowerShell** (it automatically requests Administrator rights and hides the background console).

## Compiling from Source

To build your own `.exe` after modifying the code using [`ps2exe`](https://github.com/MScholtes/PS2EXE):

```powershell
Install-Module -Name ps2exe -Scope CurrentUser -Force
Invoke-ps2exe -inputFile "ScriptRunner-EXE-Source.ps1" -outputFile "ScriptRunner.exe" -requireAdmin
```

> **Note:** Leave `-noConsole` **unchecked/omitted** when compiling `ScriptRunner-EXE-Source.ps1`. The script hides its own console handle via Win32 `ShowWindow` on startup, which prevents child `cmd.exe` processes from spawning separate visible windows.

## Contributing

Contributions, forks, and feature ideas are welcome! Whether you want to add new file extensions, command history (`Up`/`Down` arrows), custom themes, or drag-and-drop support:

1. Fork the repository.
2. Create a new branch (`git checkout -b feature/your-feature`).
3. Commit your changes (`git commit -m "Add your feature"`).
4. Push to your branch (`git push origin feature/your-feature`).
5. Open a **Pull Request**.

## License

This project is licensed under the **MIT License**—see the [LICENSE](LICENSE) file for details. Anyone is free to use, modify, fork, and distribute it.
