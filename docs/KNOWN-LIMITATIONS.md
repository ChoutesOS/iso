# Known limitations

- The Rust apps (Settings, Software, Files, Driver Manager, Task Manager, Windows apps, Android apps, Reset) are
  installed next to the current apps as `-next` previews. Their system-changing actions were tested only with unit
  tests and headless captures, not on a real ChoutesOS system.
- Some settings still open the desktop's own settings windows (`kcmshell6`): login screen, user pictures, printers,
  Bluetooth pairing details, file types, shortcuts, accessibility and others without a plain tool or file.
- The Rust session is experimental and not in the image. It uses one GPU; idle auto-lock does not pause for
  fullscreen video; Do Not Disturb also holds back critical notifications; Night light is forgotten at logout.
- The Rust installer is a dry run only. Calamares installs the system.
- Wine is not on the installation medium: Windows apps installs it from the internet when first used.
- Only the NVIDIA 620 open driver (GTX 16 and RTX) is on the medium. GTX 750 to GTX 10 cards get the 580 driver from
  Settings > Drivers after installation, with the internet; until then they use Nouveau.
- System icons (folders, file types, devices) are a recoloured icon set, not original drawings. Window frames are Breeze.
- Haruna is installed natively; applying a usage profile also installs Showtime, so both video players can be present.
- The image size is an estimate (about 2.95–3.1 GB with release compression) until the image is built.
