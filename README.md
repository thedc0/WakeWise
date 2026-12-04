# WakeWise: A Proof-of-Wake Alarm System

A Bash shell-based alarm application where each alarm runs as a separate background process, communicates with the main process using signals (`SIGUSR1`), and stops ringing only after solving an addition challenge.

## Purpose & OS Concepts
- **Background Processes:** Each scheduled alarm and the continuous alarm sound run as background processes (`&`), tracked via PIDs (`$$`, `$!`).
- **IPC via Signals:** When the target time matches (`HH:MM`), the background alarm process sends `SIGUSR1` to the main process (`kill -USR1 "$MAIN_PID"`), handled via `trap ring_alarm USR1`.
- **Signal Handling (`SIGINT`):** `Ctrl+C` is ignored while the alarm is ringing (`trap '' INT`) and restored (`trap - INT`) once the math problem is solved.
- **Process Management:** Active or ringing background processes are terminated cleanly on cancel or exit.

## Environment & Cross-Platform Sound Support
- **Supported Environments:** Works on **Windows (Git Bash)**, **Linux**, and **macOS** terminals.
- **Sound Playback (`play_sound`):** Automatically detects the system environment:
  1. Uses `powershell.exe` console beep on Windows Git Bash.
  2. Uses `paplay` alarm sound on Linux systems (if available).
  3. Falls back to terminal bell (`\a`) and visual alert (`*** BEEP BEEP ***`) on other environments.

## How to Run
Run from the project directory using:

```bash
bash wakewise.sh
