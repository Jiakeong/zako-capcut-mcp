<img src="icon.png" width="140" alt="Zako — a fish holding scissors">

# Zako CapCut MCP

Let Claude build and edit **CapCut** desktop projects on Windows for you. Claude
writes CapCut's own project files, and can open, play and look at the result in
the CapCut window. You cut first, then hand over the rest. You review and export.

> **Free for personal use only.** Not for commercial use, and the source code is
> not shared. See [LICENCE](LICENSE.txt).

> **This is a fresh release (0.18.3) and a full re-test is still running.** Please
> back up anything important and review what Zako does before you rely on it.

> **Mac is not tested yet.** The parts that build and change CapCut's project files
> are written for the Mac too, but no one has run them on a real Mac, so treat the
> Mac build as experimental. The on-screen parts — looking, clicking, the glass
> panel, the floating button and voice — are **Windows-only**; on a Mac they say so
> and the file editing still works.

## What you need
- Windows 10 or 11 (the Mac build is experimental and untested — see the note above)
- CapCut 10.0.0 or newer (desktop). On a version Zako has not met, it checks once with
  a small test project of its own before it writes.
- [Node.js](https://nodejs.org) 20 or newer
- FFmpeg (`ffprobe` on your PATH)

## Install
**Claude Desktop (easiest)**
1. [Download zako-capcut.mcpb](https://github.com/Jiakeong/zako-capcut-mcp/raw/main/zako-capcut.mcpb) and open it.
2. Press Install, then restart Claude.
3. Zako asks on your screen before it opens or clicks in CapCut, and before it uses the microphone.
   If you do not want to be asked, tick the boxes in the extension's settings. All are off at first.

**Claude Code and other apps**
1. [Download the ZIP](https://github.com/Jiakeong/zako-capcut-mcp/archive/refs/heads/main.zip)
   and unzip it. Rename the `zako-capcut-mcp-main` folder inside to `zako-capcut-mcp`
   and move it somewhere you keep, for example `C:\Tools\zako-capcut-mcp`.
2. Add this to the `.mcp.json` in the folder you open in Claude, with your own path:
   ```json
   {
     "mcpServers": {
       "zako-capcut": {
         "command": "node",
         "args": ["C:/Tools/zako-capcut-mcp/server/zako-capcut-mcp.mjs"]
       }
     }
   }
   ```
3. Start a new Claude session in that folder and approve the server when asked.

**Codex**
1. Download and unzip as above.
2. Add this to `~/.codex/config.toml`, with your own path:
   ```toml
   [mcp_servers.zako-capcut]
   command = "node"
   args = ["C:/Tools/zako-capcut-mcp/server/zako-capcut-mcp.mjs"]
   ```
3. Start Codex. All of Zako's tools work from Codex as well. The on-screen asks
   (opening, clicking, the microphone) still appear on your own screen.

## Use
1. Close CapCut.
2. Ask Claude, for example: *"Make a 9:16 CapCut project called Farm Teaser with
   these three clips, this music at 20%, and captions from this SRT."*
3. Claude can open the project, play it and look at it, also while CapCut is
   minimised. You review and export.

**You cut first, then Zako takes over.** Edit in CapCut by hand as you always do,
then ask Claude for the rest. CapCut closes and opens again with the changes in
about 40 seconds, so name several wishes at once. A project you made yourself
stays as it is: Zako works in a copy.

**Go through the video together.** Say *"Let's go through the video"*. A drop of
clear glass pops out under your camera:
1. Play and scroll in CapCut yourself. Stop where something should change and press **Mark**.
2. Draw a box around it and type what you want. Do this as often as you like.
3. Press **Done looking**. Zako shows your list once more to confirm, then you press
   **Send** and Claude makes all the changes by itself.

**The floating Zako button.** Tick *Show the floating Zako button* in the
extension's settings, or ask Claude to show it. Then you need not open Claude at all:
- **One press** opens or closes the Zako panel. **Hold** it for the quick choices —
  mark a place, type, or talk (when voice is on). **Drag** to move it anywhere.
- **Right-click** for the menu: the settings (English or Chinese), **Stop**, or put
  the button away. No press ever stops the work or loses a note — Stop is in the menu.
- What you ask is answered at once in a small bubble, also when something is missing.
- It needs [Claude Code](https://claude.com/claude-code) on this computer, signed
  in once. What you ask for counts towards your own Claude plan.

## Voice (optional, off at first)
Turn it on in Zako's panel (right-click the button, **Settings**, or ask Claude to
open Zako's settings) or in the extension's settings in Claude. Only then is a small
speech model downloaded, once. It follows Chinese and English mixed in
one sentence. Needs [Python](https://www.python.org/downloads/) 3.10 or newer.

Then you can say what should change instead of typing it. Speech becomes text on your
computer and no sound is kept. The words go to the AI app you use, like words you type.
The microphone is open only while the glass drop says so, and the **X** closes it.

## Safety
- Only changes projects it created; everything else is read-only. `copy_project`
  makes a copy that can be edited.
- Will not write while CapCut is open, or on an untested CapCut version.
- Backs up a project's files before each change.
- Asks you on screen before it opens, closes or clicks in CapCut, or listens.
- Refuses clicks near export, share, delete, buy and account buttons.
- Goes online only to download the speech model, once, after you turn voice on. Has no export, delete, publish or account tools.
- To look like glass, the drop copies the piece of screen behind it while it
  shows. This is not saved or sent. The drop does not appear in screenshots or recordings.

## Settings (optional, under `"env"` in `.mcp.json`)
- `"CAPCUT_ALLOW_CLICK"`, `"CAPCUT_ALLOW_OPEN"`, `"CAPCUT_ALLOW_VOICE"`: set to
  `"true"` to stop the question before clicking, opening and closing, or listening.
- `"CAPCUT_VOICE": "true"` turns voice on.
- `"CAPCUT_BUTTON": "true"` shows the floating button from the start.
- `"CAPCUT_GLOW": "off"` turns off the coloured edge and pointer.

## Known limits
- **Don't type while Zako is opening or reopening CapCut.** When Zako reopens a
  project, CapCut can jump to the front and take the keyboard for a few seconds, so
  keys you are typing may reach CapCut instead — and in CapCut a stray key can act
  as a shortcut, even open a different project. While Zako is reopening CapCut, stop
  typing for a moment, and check the right project is open before you let it carry
  on. A later version will hand the keyboard back to you and refuse to touch a
  project whose name does not match.
- **Adding from CapCut's own library:** on CapCut 10.1 and newer, Zako cannot drop
  a library item onto the timeline — CapCut takes that drag only from the real
  mouse. Zako finds the item, checks its licence and asks **you** to drag it in. It
  does not add library material by itself.
- **Long titles on a curve:** some templates bend the title along a curve. CapCut
  keeps curved words on one line, so a long replacement runs off the picture. When
  that would happen Zako stops and asks you to shorten it, rather than writing text
  that overflows.
- **Another Windows desktop:** working while CapCut sits on a different virtual
  desktop is built but **not tested yet**; if it misbehaves, bring CapCut to the
  desktop you are on.
- **Mac:** the Mac build is **experimental and untested** — see the note at the top.

## Notes
- CapCut plays media from its original location, so do not move or rename your
  source files after adding them.
- Transitions, animations, filters and effects are limited to those already used
  in projects on this computer. Some need CapCut Pro to export.
- Opening a project shows CapCut for about 3 seconds, and it takes the keyboard
  during that time.
- Not affiliated with CapCut or ByteDance. CapCut's own terms restrict automated
  scripts; you are responsible for following them.

---
© 2026 Jiakeong. All rights reserved. Personal, non-commercial use only.
