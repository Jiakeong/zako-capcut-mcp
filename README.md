<img src="icon.png" width="140" alt="Zako — a fish holding scissors">

# Zako CapCut MCP

Let Claude build and edit **CapCut** desktop projects on Windows for you. Claude
writes CapCut's own project files, and can open, play and look at the result in
the CapCut window. You review and export.

> **Free for personal use only.** Not for commercial use, and the source code is
> not shared. See [LICENCE](LICENSE.txt).

## What you need
- Windows 10 or 11
- CapCut 10.0.0 (desktop)
- [Node.js](https://nodejs.org) 20 or newer
- FFmpeg (`ffprobe` on your PATH)

## Install (Claude Code / Claude Desktop)
1. [Download the ZIP](https://github.com/Jiakeong/zako-capcut-mcp/archive/refs/heads/main.zip)
   and unzip it. Rename the `zako-capcut-mcp-main` folder inside to `zako-capcut-mcp`
   and move it somewhere you keep, for example `C:\Tools\zako-capcut-mcp`.
2. Add this to your `.mcp.json` (Claude Code: in the folder you open in Claude;
   Claude Desktop: your MCP config), with the path to where you unzipped it:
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

## Use
1. Close CapCut.
2. Ask Claude, for example: *"Make a 9:16 CapCut project called Farm Teaser with
   these three clips, this music at 20%, and captions from this SRT."*
3. Claude can open the project, play it and look at it. You review and export.
   Close CapCut before asking for more changes.

## Safety
- Only changes projects it created; everything else is read-only.
- Will not write while CapCut is open, or on an untested CapCut version.
- Backs up a project's files before each change.
- Asks you on screen before it opens, closes or clicks in CapCut.
- Refuses clicks near export, share, delete, buy and account buttons.
- Makes no network calls and has no export, delete, publish or account tools.

## Settings (optional, under `"env"` in `.mcp.json`)
- `"CAPCUT_GLOW": "off"` — turn off the coloured edge and pointer.
- `"CAPCUT_ASK": "off"` — stop the on-screen questions (Claude can then open,
  close and click in CapCut without asking).

## Notes
- CapCut plays media from its original location, so do not move or rename your
  source files after adding them.
- Transitions, animations, filters and effects are limited to those already used
  in projects on this computer. Some need CapCut Pro to export.
- Not affiliated with CapCut or ByteDance. CapCut's own terms restrict automated
  scripts; you are responsible for following them.

---
© 2026 Lau Zhia Keong. All rights reserved. Personal, non-commercial use only.
