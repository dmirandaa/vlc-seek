# VLC Quick Seek Extension

A VLC extension that adds a floating dialog with **Forward** and **Backward** seek buttons. The seek amount is fully configurable — just type the number of seconds in the input field.

## Installation

1. Copy `vlc-seek.lua` to your VLC **extensions** folder:

   | OS      | Path |
   |---------|------|
   | Windows | `%APPDATA%\vlc\lua\extensions\` |
   | macOS   | `~/Library/Application Support/org.videolan.vlc/lua/extensions/` |
   | Linux   | `~/.local/share/vlc/lua/extensions/` |

   Create the `extensions` folder if it does not exist.

2. Restart VLC.

3. Open the extension via **View → Quick Seek**.

## Usage

| Control | Description |
|---------|-------------|
| **Seek by** input | Type any positive number of seconds |
| **« Backward** button | Seeks backward by the configured amount |
| **Forward »** button | Seeks forward by the configured amount |

The status line below the buttons shows the direction and resulting playback position after each seek.

## Notes

- The extension dialog stays open so you can click repeatedly to step through the media.
- If no media is playing the buttons show a status message instead of seeking.
- VLC does not provide a way for extensions to add native toolbar buttons; the floating dialog is the standard approach for VLC Lua extensions.

## License

This project is licensed under the GNU General Public License v3.0. See [LICENSE](LICENSE) for the full text.
