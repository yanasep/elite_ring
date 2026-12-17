# Elite Ring

Elite Ring is a desktop launcher that shows a radial action ring and
focuses or starts applications.

Currently, only Windows is supported. A Mac version is planned for a future update.

<img width="481" height="454" alt="capture_ring" src="https://github.com/user-attachments/assets/9c403424-b3e1-483e-8d89-df4fbe6279e1" />
<img width="960" height="540" alt="selector" src="https://github.com/user-attachments/assets/366c85cd-bbc4-45a0-9800-3130d2f65573" />

## Editing actions

Right-click the Elite Ring tray icon, choose **設定**, then open **アクション**.

1. Choose **通常** for the default ring or select Alt, Ctrl, Shift, or Win.
2. Click **アクションを追加** to add a slot. To edit a slot, click its icon
   in the preview or its row in the list.
3. Choose an executable with the folder button or enter a launch target.
   To only switch to an existing window, choose **自動**, leave **起動先**
   blank, and enter an executable name or window class. Choose a preset
   icon or browse for an image.
4. Click **追加** or **完了**. Drag the handles or use the arrows to order
   actions clockwise from the top. Use **右クリック** to configure a shared
   secondary command.
5. Click **保存** or press Ctrl+S to apply everything together. **キャンセル**
   discards unsaved changes. The preview never executes a command.

Adding an action to an unconfigured modifier creates a separate layer.
Choose **通常に戻す** to remove that layer and use the default ring again.
An explicitly empty layer shows no actions. On an empty ring with both
cursor thresholds at their default of 10, adding the first action proposes
an outer radius of 180. Adjust it in **リング** before saving if needed.

## Configuration File

Elite Ring loads its settings from:

```text
%USERPROFILE%\Documents\elite_ring\config.json
```

Saving from the settings window creates the file if needed. After editing it
manually, close the settings window and choose **Refresh** in the tray menu.
In JSON strings, escape Windows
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
            "run_target_type": "exe",
            "run_target": "{browserExe}"
          }
        },
        {
          "icon": "59600",
          "label": "Explorer",
          "command": {
            "type": "app",
            "exe": "explorer.exe",
            "run_target_type": "command",
            "run_target": "explorer"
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
            "run_target_type": "exe",
            "run_target": "C:\\Users\\you\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe"
          }
        }
      ]
    }
  ],
  "secondaryButtonCommand": {
    "type": "app",
    "exe": "WindowsTerminal.exe",
    "run_target_type": "command",
    "run_target": "wt"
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
    "run_target_type": "exe",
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
  "run_target_type": "exe",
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
| `run_target_type` | string | `null` | How to start `run_target`: `exe`, `command`, or `appId`. Values are case-insensitive. When omitted, Elite Ring uses direct process execution. |
| `run_target` | string | `null` | Target to start when no matching window is found. |

When exactly one matching window is found and `forceShowSelector` is `false`,
Elite Ring focuses that window. When multiple matching windows are found, it
shows the selector. When no matching window is found, it starts `run_target`
using `run_target_type`. If the type is omitted, Elite Ring falls back to the
previous direct `Process.start` behavior.

The launch target types are:

| Value | `run_target` value | Behavior |
| --- | --- | --- |
| omitted | Executable path or command | Starts the target directly using the previous behavior. |
| `exe` | Absolute path to an executable | Starts the executable directly. |
| `command` | Executable command or Windows app execution alias | Resolves and starts the command directly. Arguments are not supported. |
| `appId` | Windows Application User Model ID | Activates the packaged Windows application. |

For example, a packaged application without an execution alias can use an
application ID:

```json
{
  "type": "app",
  "exe": "ChatGPT.exe",
  "run_target_type": "appId",
  "run_target": "OpenAI.Codex_2p2nqsd0c76g0!App"
}
```

`exe` and `class` are still used to find existing windows. `run_target_type`
and `run_target` only control how the application is started when no matching
window exists. Omit `run_target` for an action that should only focus an
existing window. When `run_target_type` is specified, `run_target` is required.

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
