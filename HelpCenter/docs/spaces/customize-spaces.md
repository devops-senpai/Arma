---
title: Customize and arrange Spaces
description: Design a Space's look with templates, colors and a crest, customize its folders, add and arrange Spaces, and choose cleanup settings.
slug: /customize-spaces
keywords: [Crest Studio, Space Forge, theme, templates, gradient, crest, emoji, monogram, More Customization, folders, cleanup, reorder, Space manager, Appearance, add Space, rename Space]
---

import HelpVideo from '@site/src/components/HelpVideo';

# Customize and arrange Spaces

<HelpVideo id="vOuuZrlx-Zo" title="Walkthrough: Customize and arrange Spaces" />

Each Space has a page of its own settings. On Mac, open the Space manager with **Settings → Spaces**, the **Show Spaces** button at the foot of the sidebar, or **Option-Command-S**, then click the gear on the Space's card to open its page beside it. You can also right-click an empty part of the sidebar and choose **Edit Space…**. On iPhone and iPad, open **Settings → Spaces** and choose the Space. A strong visual identity makes a profile boundary obvious before you type a password or open a work account.

## Design the Space's look

Choose **Appearance** on the Space's page; on iPhone and iPad, open the Space's **Appearance**. The Space's icon sits at the top, on its own sidebar background, with **Shuffle** and **Undo** beside it: Shuffle suggests a new crest and colors, and Undo steps back through your changes.

- **Templates** set the icon and colors together. Choose one under **Simple** or **Heraldic** to start from.
- **Colors**: **Background** paints the sidebar behind your tabs, and **Accent** paints selected tabs, pins, the address field and the Space picker. **Pattern** joins them while the sidebar shows a pattern. Click or tap a color to change it: pick one on the wheel or the spectrum, or type a hex code. Choose **Add Color** for a gradient of up to three colors and turn the dial to set its direction. Background also has **Texture**. **Presets** below the colors are ready-made pairs.
- **Icon**: choose **Crest**, **Symbol** or **Emoji**. Crest offers the templates' crests in the Space's colors, Symbol searches the SF Symbols catalog, and Emoji takes any emoji.

The look appears in the Space picker and across the window on Mac, iPad, and iPhone. **Reset Appearance** and **Artwork Credits** are in the **…** menu on the Space's page on Mac.

### More Customization

Choose **More Customization** at the end of the Appearance page for the rest. Choose **Appearance** at the top to go back.

- **Sidebar**: a pattern for the sidebar's background, such as Solid, Split, Bands, Diagonal or Stripes, then **Intensity**, **Readability fade**, **Folder colors**, **Texture** and **Text**, which chooses Automatic, Light, Dark or System text for the sidebar.
- **Crest**, while the icon is a crest: work through **Shape**, **Field**, **Band**, **Emblem**, **Border** and **Finish**; each step shows your crest with each choice applied. **Emblem** chooses its **Source**: Heraldry, SF Symbol, Emoji, Monogram or None. The crest's own colors sit beside it: Field, Second field, Band, Emblem, Border and Edge. A color for a part the crest doesn't draw is dimmed; click it to open the step that adds that part. When the crest has colors of its own, **Use Space Colors** gives it the Space's colors again.

On iPhone, More Customization lists the crest's steps, each showing what it has chosen; tap one to open it.

## Customize folders

**Folder colors** in More Customization sets how strongly the Space's folders show their colors. Individual folder menus let you set colors, search the full SF Symbols catalog, or choose emoji. You can show a custom icon on its own instead of the animated folder artwork. In **Settings → Appearance**, enable **Tint Folder Title** to use semibold titles in the folder’s color, adjusted for stronger contrast against light or dark sidebars.

## Share a theme

On Mac, use the export and import buttons under the theme list in **Settings → Themes** to save a theme as a file or add one someone shared. The `arma` tool inside Arma does the same from the terminal while Arma is open. It needs only Arma running; agents can stay off.

```sh
A=/Applications/Arma.app/Contents/Helpers/arma
$A theme list                                   # * marks the shown Space's theme
$A theme show Dusk > ~/Desktop/dusk.json        # a theme as a file
$A theme import ~/Desktop/dusk.json             # save a file as a theme
$A theme edit Dusk --folder-color "#7a8bb0" --palette-dark "#101218" --palette-dark-opacity 0.7
$A theme edit --space Work --dark --background "#101218,#3a2f5b"   # the theme Work uses, dark look
$A theme use Dusk --space Work
$A crest set --space Work --shape banner --emblem crane --field-color "#1d2a44" --emblem-color "#f4f1ea"
$A crest show --space Work                      # its parts, colors, and every name each part takes
```

`arma theme` makes, edits, resets and picks themes; `arma crest` shapes a Space's own crest or icon, whose colors no theme changes. To change one Space's look, edit the theme it uses with `arma theme edit --space <name>`, or give it another with `arma theme use`.

A theme file is JSON holding a Space's look by the names Arma gives its parts, and a theme can name only the parts it changes:

```json
{
  "version": 2,
  "name": "Dusk",
  "colors": ["#1b1f2a", "#3a2f5b"], "themeMode": "gradient", "gradientAngle": 135, "bannerStrength": 0.8,
  "symbolColor": "#ffd166", "folderColorIntensity": 0.3,
  "dress": {
    "text": { "color": "#e6e9ef" },
    "folders": { "color": "#7a8bb0", "backColor": "#5c6b8a", "outlineColor": "default" },
    "commandPalette": { "light": { "tint": "#ffffff", "opacity": 0.5 }, "dark": { "tint": "#101218", "opacity": 0.7, "textColor": "#cdd6f4" } }
  }
}
```

Colors are `#RRGGBB` or `#RRGGBBAA`; the word `default` lets a chosen color go. A `"dark"` object with the same members gives the Space its look for dark windows, `"darkLook": false` keeps that look in the file turned off, and `arma theme edit --dark --from-file` applies a second theme file as that look. Theme files from earlier versions still open. Run `arma theme help` and `arma crest help` to see every option.

## Customize the browser around your Spaces

Open **Settings → Appearance** for device-wide appearance: borderless pages, tab shape and scale, address-field colors, and a default page zoom from **50% to 300%**. Selected tabs, pins, and the address field follow the current Space’s color; turn off **Follow Space accent** to pick a custom color instead. Presets and a live preview help you find a starting point; each changed setting has its own reset.

On Mac, where the sidebar and the address bar stand, how pinned tabs fill their rows, and the window's spacing and corners are part of its layout. See [Customize the window's layout](../customize-layout/).

Choose an app icon palette in Appearance too. These controls change the browser on this device; a Space’s identity belongs to that Space and stays on its own Appearance page.

## Add and arrange Spaces

On Mac, the Space manager lays every Space out as a card across the window. Open it from **Settings → Spaces**, the **Show Spaces** button at the foot of the sidebar, the **Spaces** tile in the Library, or **Option-Command-S**, and choose **Done** to close it.

- **New Space** in the manager's bar adds a Space and opens its page beside its card, with the name ready to type. You can also right-click an empty part of the sidebar and choose **New Space…**.
- Drag a card by the grabber at its foot to put your Spaces in a new order. A group's Sub-Spaces move with their primary.
- Each card's gear opens the Space's page, and its trash deletes the Space once you confirm. Crest needs at least one Space.
- Control-click the foot of a card, or open the **…** menu on the Space's page, to **Rename** the Space, **Edit Crest…**, **Move Up** or **Move Down**, **Lock Space**, or delete it. Choose **New Sub-Space** from the same menu for a Space that shares this one's sign-ins; see [Sub-Spaces](./sub-spaces.md).
- Drag tabs, pinned tabs and folders onto any Space's card to move them there, as you would in the sidebar.

On iPhone and iPad, open **Settings → Spaces**. **+** adds a Space, and **Move Up** and **Move Down** change the chosen Space's place; touch and hold a Space for the same choices and the Sub-Space and delete actions. On iPad with the sidebar docked, these controls sit along the top of the page.

Position matters for **Control-1** through **Control-9**, so put frequently used Spaces first. A group's Sub-Spaces stay together after their primary, and moving the primary moves the whole group.

## Automatic cleanup

Each Space can archive unpinned current tabs after **12 hours, 24 hours, 7 days, or 30 days**, or keep them until you close them. On Mac, set this with **Archive current tabs** on the Browsing tab of the Space's page, and choose **Archive Now** to run it right away. Cleanup moves tabs into the recoverable Archive; it does not silently erase them.

Pinned sites, saved tabs, folders, and tabs marked **Keep Loaded** have different roles from ordinary current tabs. Use a saved tab for something you intend to revisit, and Keep Loaded only when the live in-page state matters.
