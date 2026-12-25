# MineSafe

Real-mode 16-bit x86 DOS `.COM` utility built in `emu8086` for underground mine telemetry, hazard classification, and evacuation accounting.

## What It Does

- **Operator Login:** Gates the menu behind PIN `1234` and exits immediately on mismatch.
- **Sensor Updates:** Prompts for methane, oxygen, temperature, and underground crew count (`0-99` per field) before recording a snapshot.
- **Dashboard & History:** Shows current readings, safety status, ventilation state, operation halt status, and up to 8 recent readings stored in a RAM ring buffer.
- **Hazard Detection:** Checks methane, oxygen, and temperature independently, turns ventilation on for any active hazard, and marks operations halted under critical conditions.
- **Evacuation Accounting:** Requires a non-zero crew count, assigns route `A` or `B`, blocks counts above the crew size, and calculates remaining workers plus completion state.

## Thresholds

| Metric | Warning | Critical |
| :--- | :--- | :--- |
| Methane | `>= 2` | `>= 4` |
| Oxygen | `<= 19` | `<= 17` |
| Temperature | `>= 40` | `>= 50` |

- Any warning or critical condition enables ventilation.
- Critical severity marks mining operations as halted.

## Running in emu8086

1. Open `src/minesafe.asm` in `emu8086`.
2. Assemble as a `.COM` program (`org 100h`).
3. Run the emulator and enter PIN `1234`.
4. Use menu options `1` through `5` to capture readings, inspect the dashboard, run hazard checks, log evacuations, or shut down.

## Screenshots

![Login Interface](assets/logininterface.PNG)
![Main Menu](assets/MainMenu.PNG)
![Update Sensor Interface](assets/UpdateSensorInterface.PNG)
![Dashboard Interface](assets/DashboardInterface.PNG)
![Hazard Check](assets/HazardCheck.PNG)
![Evacuation Log Interface](assets/evactionLoginterface.PNG)
![Exit Interface](assets/Exitinterface.PNG)

## Design Notes & Limitations

- **RAM Ring Buffer:** Earlier testing hit `emu8086` (`MyBuild`) `21h/3Dh` open errors when writing `MINEHIST.TXT`, so history was moved to an 8-slot in-memory ring buffer. History resets when the program exits.
- **Input Retry:** Out-of-range values (`> 99`) during sensor entry restart the prompt sequence, discarding earlier fields from that pass.
- **Scope of Logs:** Evacuation counts and routes are tracked for the incident summary and are not appended to the reading history.

## Repository Contents

- `src/minesafe.asm` — 8086 source code.
- `docs/Project Report — MineSafe.docx` — project report covering workflows, trade-offs, and verification.
- `assets/` — `emu8086` screenshots covering login, main menu, sensor updates, dashboard/history, hazards, evacuation, and exit.
```[cite: 2]
