# Elite Ring

Elite Ring is a desktop launcher that shows a radial action ring and
focuses or starts applications.

Currently, only Windows is supported. A Mac version is planned for a future update.

<img width="481" height="454" alt="capture_ring" src="https://github.com/user-attachments/assets/9c403424-b3e1-483e-8d89-df4fbe6279e1" />
<img width="960" height="540" alt="selector" src="https://github.com/user-attachments/assets/366c85cd-bbc4-45a0-9800-3130d2f65573" />

## Configuration File

Elite Ring loads its settings from:

```text
%USERPROFILE%\Documents\elite_ring\config.json
```

Create this file if it does not exist. In JSON strings, escape Windows
backslashes (`C:\\Path\\App.exe`) or use forward slashes.

The current configuration format uses top-level `layers`. Older top-level
`actions` settings are not supported.

## Example

```json
{
  "radius": 100,
  "innerRadius": 24,
  "outerRadius": 180,
  "iconSize": 56,
  "layers": [
    {
      "actions": [
        {
          "icon": "59530",
          "label": "Browser",
          "command": {
            "type": "app",
            "exe": "{browserExe}",
            "run_target": "{browserExe}"
          }
        },
        {
          "icon": "59600",
          "label": "Explorer",
          "command": {
            "type": "app",
            "exe": "explorer.exe",
            "run_target": "explorer.exe"
          }
        }
      ]
    },
    {
      "modifierKey": "alt",
      "actions": [
        {
          "icon": "path/to/icon.png",
          "label": "VS Code",
          "command": {
            "type": "app",
            "exe": "Code.exe",
            "run_target": "C:\\Users\\you\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe"
          }
        }
      ]
    }
  ],
  "secondaryButtonCommand": {
    "type": "app",
    "exe": "WindowsTerminal.exe",
    "run_target": "wt.exe"
  }
}
```

## Top-Level Fields

| Field | Type | Default | Description |
| --- | --- | --- | --- |
| `layers` | array | `[]` | Action groups shown by the ring. |
| `secondaryButtonCommand` | object | `null` | Command executed by the secondary action button. |
| `radius` | number | `100` | Distance from the center to each action icon. |
| `innerRadius` | number | `10` | Cursor dead zone around the center. |
| `outerRadius` | number | `10` | Cursor distance at which the ring closes. |
| `iconSize` | number | `56` | Base size of each action icon. |

## Layers

Each layer contains an `actions` array and may contain a `modifierKey`.

```json
{
  "modifierKey": "alt",
  "actions": []
}
```

A layer without `modifierKey` is the default layer. It is shown when the
activation hotkey is pressed by itself. If a modifier-specific layer is not
found, Elite Ring falls back to the default layer.

Accepted `modifierKey` values are:

| Meaning | Accepted values |
| --- | --- |
| Default layer | omitted, `null`, `""`, `"default"`, `"none"` |
| Alt / Option | `"alt"`, `"option"` |
| Control | `"ctrl"`, `"control"` |
| Shift | `"shift"` |
| Meta | `"cmd"`, `"command"`, `"meta"`, `"win"`, `"windows"` |

## Actions

Each action describes one icon in the ring.

```json
{
  "icon": "59530",
  "label": "Browser",
  "isColorIcon": false,
  "command": {
    "type": "app",
    "exe": "{browserExe}",
    "run_target": "{browserExe}"
  }
}
```

| Field | Type | Default | Description |
| --- | --- | --- | --- |
| `icon` | string | `""` | Material Icons code point as a decimal string, or a file path to an image. |
| `label` | string | `""` | Human-readable action name. |
| `isColorIcon` | boolean | `false` | When `icon` is an image path, preserve image colors instead of tinting it white. |
| `command` | object | `{}` | Command to run when the action is selected. |

## App Commands

The supported command type is `app`.

```json
{
  "type": "app",
  "class": "Chrome_WidgetWin_1",
  "exe": "chrome.exe",
  "excludeClasses": ["Shell_TrayWnd"],
  "excludeExes": ["Code.exe"],
  "forceShowSelector": false,
  "run_target": "C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe"
}
```

| Field | Type | Default | Description |
| --- | --- | --- | --- |
| `type` | string | required | Use `"app"` for application commands. |
| `class` | string | `null` | Optional window class to match. |
| `exe` | string | `null` | Optional executable name or path to match. Only the file name is compared. |
| `excludeClasses` | array | `[]` | Window classes to exclude from matches. |
| `excludeExes` | array | `[]` | Executable names or paths to exclude from matches. |
| `forceShowSelector` | boolean | `false` | Show the window selector even when matching windows exist. |
| `run_target` | string | `null` | Program to start when no matching window is found. |

When exactly one matching window is found and `forceShowSelector` is `false`,
Elite Ring focuses that window. When multiple matching windows are found, it
shows the selector. When no matching window is found, it starts `run_target` if
one is configured.

The following placeholders are supported in app command strings:

| Placeholder | Value |
| --- | --- |
| `{browserExe}` | The current default browser executable path. |
| `{homeDir}` | The current Windows user profile directory. |

## Deployment

### Build the Installer

On Windows, run the installer build script from the project folder:

```powershell
.\build_installer.ps1
```

The generated installer files are written to:

```text
release/installer
```
