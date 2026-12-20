# iPhone Home Screen field guide

Two small tools for a Mac owner working with a computer-use agent. Start with the checklist. The optional Swift helper drives a visible Apple Configurator window. Neither tool reads your device inventory or installs a layout.

**Record your widgets before applying anything.** On the phone used for this project, Apply removed the Reminders widgets. Photograph each page, open folders, and record widget sizes, stacks and selected lists. Keep this material private. A screenshot is a reference for manual repair. There is no automatic undo here.

## Try the offline checklist

From the repo root with Python 3.9 or newer, run

```sh
python3 -m unittest -v
mkdir -p private
cp -n example.csv private/plan.csv
python3 checklist.py private/plan.csv > private/review.html && open private/review.html
```

Edit the CSV and rerun the last command. Use one unique app label per row, in desired reading order. Use Loose for standalone icons and a separate page label for the Dock. Distinguish apps with identical display names. Quote commas. The checklist groups by page and folder. It does not validate available space or move icons. Tick items after visual verification. Progress is temporary and may reset on reload if the browser blocks file storage. The HTML embeds the inventory. Keep all real plans, screenshots and generated files outside version control.

## Stage apps on the Mac

Connect by USB, unlock and trust the Mac yourself if prompted. Open [Apple Configurator](https://support.apple.com/guide/apple-configurator-mac/cadbf9c2a0/mac), select just the target phone, then Actions → Modify → Home Screen Layout. Stop if you see an enrollment, prepare, erase or restore flow. You can do the whole layout by hand.

For an agent that needs a more reliable drag, review LayoutDrag.swift and build.sh. Use macOS with Xcode Command Line Tools and an English Configurator UI. Build locally. No prebuilt binary is distributed.

```sh
sh build.sh
tool="$PWD/build/LayoutDrag.app/Contents/MacOS/LayoutDrag"
"$tool" --check-access
"$tool" --geometry
```

The first check may prompt for Accessibility. Only the owner should grant access to a trusted local build or responsible process. This permission is broad. Check both printed values, then repeat the check from the same launcher. If macOS lists the wrong build, verify the path and reauthorize the current build. Revoke access when finished. If the compiler reports an incompatible SDK, compare `xcrun swiftc --version` with `xcrun --show-sdk-path`. Use matching tools or set `SDKROOT` to a compatible installed macOS SDK when invoking the build script.

### Calibrate before each move

1. Close other Configurator windows. Keep the layout sheet visible and unobstructed. Geometry prints a candidate rectangle in screen points, with origin and size. Verify its boundaries against the screen. The helper uses the first sufficiently large Configurator window or the sheet frame. Stop on ambiguity.
2. Crop a fresh screenshot to that exact rectangle. If the crop is P by Q pixels and the rectangle is W by H points, the center at pixel (u,v) becomes (u × W/P, v × H/Q). Measure from the top left. For example, the center of a 2000 by 1200 crop on a 1000 by 600 point window is (500,300). Never reuse these example values.
3. Use this syntax with measured values. Variables below are placeholders.

```sh
"$tool" "$W" "$H" "$sourceX" "$sourceY" "$targetX" "$targetY"
```

Different endpoints drag. Equal endpoints double-click, useful for opening a page preview. The optional command `"$tool" scroll120` posts horizontal scroll near the top of the window. A negative delta reverses it. Check the result before repeating. No command clicks Apply intentionally.

4. Check dimensions and both icon centers again before running. Endpoints must be inside the inset area (10 points horizontally, 60 vertically) and above 78% of window height. If the target is outside, reposition the view manually. The helper checks focus and sheet labels but posts global mouse events. It cannot identify icons, detect every overlay or guarantee a drop. Keep hands off the pointer during a move. Stop on focus loss.
5. Start with a reversible change in the editor. Inspect the source gap, destination, neighboring icons, folder name and inner pages. The word Released only means the pointer was released. If anything shifted unexpectedly, repair it or cancel the staged edit. Reopen the editor to check before continuing.
6. Review the whole layout with the owner, including widget loss risk. Apply only the agreed layout, verify on the device and reopen any ambiguous folders. Avoid repeated Apply cycles once widgets are in place.

## Finish on the phone

Use the phone directly or [iPhone Mirroring](https://support.apple.com/120421) with the phone locked. In Home Screen edit mode, swipe to a blank page, choose Edit → Add Widget → Reminders → List and choose a size. Tap the placed widget in edit mode and set List explicitly. Wait for the heading to load. Adding another widget may push the previous one down. Check all pages after Done.

For Quick Add, make a shortcut with **Ask for Input** (Text) followed by **New Reminder**. Assign the previous action's output to the reminder title. Set the list to **Ask Each Time** and leave **No Alert**. Add the small Shortcuts widget and select Quick Add. Test with a real item the owner wants. Verify the destination in Reminders. See [Apple's runtime variable guide](https://support.apple.com/guide/shortcuts-mac/use-the-ask-each-time-variable-apd8b28e2166/mac).

## Agent handoff

Give the next agent [the runbook](AGENTS.md) and your private plan separately. The public helper is adapted from a single phone project. Recalibrate on every setup. The widget and Shortcuts steps use the UI, with no device-management profile or shortcut import required.
