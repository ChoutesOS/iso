# VM test checklist

For the test of a finished image in a virtual machine (UEFI with Secure Boot off, 4 CPUs, 8 GB memory, 64 GB disk,
3D acceleration on where the host allows). Each line: what to do, then what should happen. Send a screenshot of
anything that is different; I give it an issue ID, fix it and build the image again.

## Installation (offline)
1. Start from the image with the network cable unplugged. Expected: the live desktop starts; the installer opens.
2. Walk through Welcome, Location, Keyboard, Network. Expected: no warning about being offline; Next works without a connection (VBUG-08).
3. Partitions: erase disk. Expected: the exact disk is named; nothing else is touched.
4. Summary. Expected: one kernel, `linux-choutes`; no download step.
5. Install, restart. Expected: no "press ENTER"; the medium is not needed again; the login screen appears.

## First start and desktop
6. Log in. Expected: first start asks purpose, accent colour, picture and clock.
7. Right-click the panel and the start button (VBUG-10). Expected: only ChoutesOS entries; no "Configure" or "Show Alternatives".
8. Open the start menu and the menu of apps (B26, B48). Expected: ChoutesOS icons on rounded tiles; no generic KDE tools such as the avahi browsers.
9. Open Files from the taskbar (B05). Expected: Files opens.

## Settings (current app and the Rust preview `choutesos-settings-next`)
10. Settings home (VBUG-09). Expected: one search only.
11. In the Rust Settings, use "Find a setting", then change: Wi-Fi, volume, display scale, power profile, theme Night/Day, accent colour, font size, icon theme, pointer size, keyboard layout, mouse speed, natural scrolling, Do Not Disturb, night light, screen lock timeout, virtual desktops, Alt+Tab style. Expected: each change applies at once and stays after logging out and in.
12. Accounts: add a person, change their password, remove them (type the login name). Expected: works; the home folder of the removed person stays.
13. Recovery: make a restore point, list it, delete it. Expected: works.
14. Cleaner: clean now. Expected: package cache and old logs get smaller.
15. Privacy: turn the firewall on and off. Expected: the state follows.
16. Secure Boot page. Expected: status shown; preparing and signing work when Secure Boot is set up later.

## Apps
17. Software (`choutesos-software-next`): search "vlc", install, open, remove; Library; Updates. Expected: all work; ChoutesOS packages cannot be removed (VBUG-07: clean names).
18. Files (`choutesos-files-next`): copy, move, rename, new folder, remove a file. Expected: removed files go to the Trash; nothing is overwritten.
19. Driver Manager (`choutesos-drivers-next`): with an NVIDIA card passed through, or on real hardware. Expected: 620 open for GTX 16/RTX offline; 580 for GTX 750 to GTX 10 from the internet; Nouveau for older cards.
20. Task Manager (`choutesos-tasks-next`): end a task. Expected: asks "Sure?", then ends it.
21. Windows apps: open the page with the internet on. Expected: offers to install Wine; then a Windows installer runs and its program appears in the menu.
22. Android apps: set up, start, install an APK. Expected: works on a GPU that is not NVIDIA only.
23. Reset System: open it only to see the confirmation steps; do not confirm unless the VM can be thrown away.

## Experimental Rust session ("ChoutesOS (Rust, experimental)" on the login screen)
24. Log in to it. Expected: the bar with launcher, Search pill, dock, tray and clock (VBUG-04).
25. Launcher (VBUG-05, VBUG-06): groups, round avatar, typing filters the apps; on a narrow window an icon sidebar.
26. Quick Settings (VBUG-01): Wi-Fi, Bluetooth, volume, brightness, Night light, Do Not Disturb. Networks (VBUG-02): connect with a password. Disks (VBUG-03): a USB drive shows; mount, open, eject.
27. Notifications: `notify-send test`. Expected: pop-up top right that expires.
28. Super+L, then unlock with the right password; wait 5 minutes idle. Expected: unlock works; the screen locks itself.
29. Super+1..4 and Super+Shift+1..4. Expected: desks switch; windows move.
30. Power menu: Log out. Expected: back to the login screen; Plasma still works as the default session.
