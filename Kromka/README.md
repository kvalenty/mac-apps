# Kromka

Slide two fingers along an edge of the trackpad to change volume, brightness and more. *Kromka* is Russian for "edge". Needs macOS 26 or later.

![Kromka settings: two fingers slide along the right edge of a drawn trackpad while the volume bar follows](../docs/images/kromka.gif)

## Install

```bash
./build.sh install
```

The settings window opens on the first start. Click **Allow**: it opens System Settings → Privacy & Security → Accessibility, where you turn on Kromka. Without it the levels still work, but the page under the pointer scrolls along with the gesture, and tracks and tabs cannot be switched.

The installed copy starts at login. Turn that off in the menu or the settings.

## Use

Put two fingers down at an edge, one of them within the edge zone, and slide along that edge. Once started, the gesture follows your fingers even if they drift inwards; lift them to finish.

| Edge | Default action | Direction |
|---|---|---|
| right | volume | up is louder |
| left | display brightness | up is brighter |
| bottom | keyboard backlight | right is brighter |
| top | previous or next track | right is next, once per gesture |

An action can be assigned to several edges. In the list, a mark such as "left" shows where else it is already used.

Other actions: microphone level, switching tabs (⌃Tab), nothing.

Tracks switch in whichever player played last, like the media keys on the keyboard. After a switch in Spotify at the top or bottom edge, the overlay shows the title and artist of the new track for about two seconds. Other players and the browser show only "Next track" or "Previous track". "Previous" in the middle of a song usually restarts it; the overlay then shows the title of that song.

While everything is paused, a track gesture does nothing. Kromka knows this from Spotify's last message and from macOS, which tells which apps output sound. An app can keep its output open for a while after a pause, a browser for about 10 seconds; until it closes, a gesture still sends the key and can start paused media.

⌃⌥⌘K pauses and resumes all gestures.

## Settings

Open them from the menu bar icon, or by opening the app again. Click an edge on the picture to see its gesture and choose its action. Put two fingers on the trackpad and the picture shows them live, so you can practise.

| Setting | Meaning |
|---|---|
| Reverse direction | reverses the direction for this edge |
| Edge zone width | how close to the edge a finger must land, 5–20 mm |
| Speed | at ×1.0 the whole range takes 80 mm |
| Show level on screen | shows the level on a glass overlay at the matching side of the screen |
| Trackpad feedback | a light tap every 5 % |

## What it ignores

Scrolling away from the edges, swipes from an edge inwards, pinches, three or more fingers, palms, and touches right after typing.

## Limits

- Finger positions, display brightness and keyboard backlight have no public API. Kromka uses Apple's private MultitouchSupport, DisplayServices and CoreBrightness frameworks, so a macOS update can break it, and it cannot be on the App Store. Tested on macOS 26.
- Brightness applies to the built-in display.
- Some outputs, such as HDMI, have no adjustable volume.
- Automatic brightness may change a level again later.

## Privacy

No network code. Finger positions are used in memory and never stored. With the Accessibility permission Kromka blocks trackpad scrolling during a gesture and sends the track and tab keys, nothing else.

Spotify tells every app on the Mac what it plays. Kromka keeps the title and artist of the current song in memory while Spotify plays and erases them when it pauses, stops or quits; the overlay keeps its copy until it hides. They are shown only after your track gesture and never stored or logged.

At a track gesture Kromka asks macOS which apps output sound. It does not listen to the sound and does not keep the list.

## Problems

| Problem | Solution |
|---|---|
| The page scrolls during a gesture | Turn Kromka off and on in Accessibility; it notices within 10 seconds |
| Gestures start by accident | Make the edge zone narrower |
| Gestures do not start | Make the zone wider and check in the settings where your fingers land |
| Two-finger swipe from the right edge for Notification Center | Still works, because it goes inwards |

## Uninstall

Turn off start at login, quit, then delete `/Applications/Kromka.app`.
