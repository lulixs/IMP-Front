# IMP-Front

The tablet app for IMP (Inventory Management Platform), built with Flutter. It talks to the backend in [IMP-Back](https://github.com/lulixs/IMP-Back).

**Status:** first-time setup, sign-in, and the dashboard are built. The app picks its first screen from the saved tokens (`lib/startup.dart`): first-time setup or tablet setup on a new tablet (it asks the server which), employee sign-in with only a device token, and the dashboard as the saved employee with both. Every sign-in screen goes through the server and shows its error sentence in a red box: first-time setup (on the confirmation screen), tablet setup, signing a tablet back in, and employee sign-in, which lists the store's active employees and checks the PIN. The dashboard loads real data from `GET /api/dashboard`, so the backend and its database must be running (see IMP-Back's README). It loads again when the employee comes back to it from another screen, and on pull to refresh, keeping the current numbers on screen while it waits. Every sidebar page, the Boxes list (which the Search button opens), and Alerts load again on pull to refresh too, through the shared `PullToRefresh` in `lib/widgets/pull_to_refresh.dart`, which also works with a mouse drag in Chrome. While the pull's spinner shows, the page's thin loading bar stays hidden, so only one shows. On the Boxes list it also loads the category and building filters again, and keeps the search and filters. The Master pages (Accounts, Devices, Deleted Items, the Audit Log, and Store Settings) can only be pulled in Master mode. On Store Settings, a pull with unsaved changes keeps them and says to save first. The Box page (`lib/screens/boxes/box_page.dart`) has its popups for re-racking, the storage timer, deleting, and leaving with unsaved changes. `openBox(context, id)` in `lib/screens/boxes/open_box.dart` is the one way to open a box: it loads the box and the category and building lists with a loading wheel, and opens the Box page connected to the server (`box_screen.dart`), where Save changes sends `PUT /api/boxes/{id}` with the `lastUpdatedAt` it loaded (a 409 shows the server's sentence and reloads the box, a 404 goes back) and Delete box sends `DELETE`. A deleted box doesn't open the page. The Box page header shows the box's QR code, and Print label on the Box page and Save and print label on New Box open the print dialog with a one-page label (`lib/labels/box_label.dart`): a QR code holding `IMP-<box number>`, with the box number in large text, padded to four digits like `#0012` (no category). Until the store names its printer, labels go through Android's print dialog, which works with most printers and can save a PDF named `IMP-<box number>.pdf`. The bottom bar's Scan button opens the QR scanner (`lib/screens/scanner/scanner_page.dart`), which reads `IMP-6789` labels with the camera and opens the box, or shows "No box matches this code" or that the box was deleted, and when. It reads only a code inside the crosshair, which turns the theme's bright color as soon as it reads a box label, and only once the code has stayed there for 1.5 seconds (`ScannerPage.holdTime`), with a bar filling meanwhile, so a label beside the wanted one isn't opened by mistake. The emulator and Chrome have no label to scan, so try the scanner on the tablet with the labels in `test_labels/`. `-t lib/dev_box_page.dart` still opens the Box page with sample data and no server. The sidebar shows the signed-in employee, with a Master tag that turns Master mode on after a popup and a Master sign-in (unlocking the Master-only items, which open the same popup while locked and then open their page once Master mode is on) or off after just the popup, both through the server, and a Switch user button that signs out on the server and returns to the PIN screen. In Master mode, the sidebar's Buildings item opens Buildings (`lib/screens/buildings/buildings_screen.dart`, wireframes 11a to 11c): the buildings with their box counts, + to add one (`POST /api/buildings`), and Remove, which asks first for an empty building and shows the boxes in the way when the server refuses (`DELETE /api/buildings/{id}`). The boxes-in-the-way list and popup are shared in `lib/widgets/boxes_in_the_way.dart` for the category delete. With Master mode off, the page shows the list and Remove without +, and Remove asks to turn Master mode on first (`askToTurnOnMasterMode`), then carries on. The sidebar's Categories item opens the Categories page (`lib/screens/categories/categories_screen.dart`, wireframes 08a to 08c) for every employee: each category with its emoji and active box count, + to add one and Edit to change its name and emoji (`POST /api/categories` and `PUT /api/categories/{id}`), both in a popup with a short emoji picker that stays open with the server's sentence when a name is taken. Delete works like Remove on Buildings: with Master mode off it shows a lock and asks to turn Master mode on first. It reloads the list, asks first for a category no box uses, and sends `DELETE /api/categories/{id}`. For a category boxes still use, the server refuses and the Cannot delete category popup lists the boxes in the way. On New Box, Create Category at the top of the category dropdown opens the same add popup, and the new category is chosen in the dropdown and added to the Boxes list's filter. In Master mode, the sidebar's Accounts item opens Accounts (`lib/screens/accounts/accounts_screen.dart`, wireframes 10a and 10b): every employee, each row with Edit and Deactivate side by side on the same line as the name, activated or not, with their last sign-in on its own line (`GET /api/employees`), + to add one with a name and a PIN typed twice (`POST /api/employees`), Edit to change the name or PIN, where blank PIN boxes keep the current PIN (`PUT /api/employees/{id}`), and Deactivate or Reactivate, which ask "Are you sure you want to deactivate NAME?" with No and Yes first (`POST /api/employees/{id}/deactivate` and `/reactivate`). The employee signed in on the tablet can't deactivate their own account, so that button is grayed out. With Master mode off, the page shows only a message. Tapping the name card (its link reads Preferences) opens Preferences (`lib/screens/settings/preferences_page.dart`): every employee picks their own theme (Rift, the default, Nord, or Core) and whether box numbers show as `#1` or `#0001`, saved on the server so they follow the employee to any tablet. In Master mode, the sidebar's Store Settings item, under Audit Log, opens Store Settings (`lib/screens/settings/store_settings_page.dart`): the alert threshold, idle sign-out, session length, tablet sign-in, and the default tablet theme, saved together with Save settings. With Master mode off, the page shows only a note. `askToTurnOnMasterMode` in `app_shell.dart` is the one way to turn Master mode on, used by the Master tag and every locked sidebar item. Idle sign-out (`lib/idle_sign_out.dart`) signs the employee out on the server and opens the PIN screen when the tablet goes untouched for the store's idle sign-out time (`idleTimeoutMinutes` from `GET /api/settings`, loaded at every sign-in, 5 minutes if it can't be loaded). Every touch, scroll, or key press starts the time over. A tablet's timers stop while its screen is off, so the app also checks when it comes back. In Master mode, the sidebar's Deleted Items item opens Deleted Items (`lib/screens/deleted_items/deleted_items_screen.dart`, wireframe 13a): each soft-deleted box, most recently deleted first, with where it was and who deleted it, and Restore (`POST /api/deleted-boxes/{id}/restore`), which puts the box back and loads the list again. With Master mode off, the page shows only a note. Delete permanently isn't built yet. In Master mode, the sidebar's Devices item opens Devices (`lib/screens/devices/devices_screen.dart`, wireframe 12): every tablet that has been set up, sorted by name, from `GET /api/devices`, each card with the tablet name on the left, then Master on (in the sidebar's Master on colors) or Master off and, on the one showing the page, "This device" (in the theme's tag color, plum in Rift), and on the right who is signed in (or "No one signed in") with its last activity under it. The two sides have fixed shares of the card, so a long tablet or employee name wraps onto more lines and the card grows downward instead of pushing the other side. The page is view only. Removing a tablet isn't built (Spring 2027). With Master mode off, the page shows only a note. In Master mode, the sidebar's Audit Log item opens the Audit Log (`lib/screens/audit_log/audit_log_screen.dart`, wireframe 14): every change, newest first, in a table with the time, employee, whether Master mode was on, tablet, action, and target, from `GET /api/audit-log`. The next 50 entries load as the list is scrolled near its end, and a failed page shows the server's sentence with Try again. With Master mode off, the page shows only a note. Search, filters, and tapping an entry to see what changed aren't built yet. The bottom bar's Alerts button opens the Alerts page (`lib/screens/alerts/alerts_screen.dart`, wireframe 09): every box stored too long, oldest first, from `GET /api/alerts`, each opening its Box page with `openBox`. Its badge counts those boxes, and is refreshed when the dashboard (from its categories' stored-too-long counts) or the Alerts page loads, and when the Store Settings page saves a new alert threshold. `ApiClient` can send GET, POST, PUT, and DELETE, shows the server's error sentence, and sends a saved sign-in token (kept in `TokenStore` with `flutter_secure_storage`). On the four sign-in error codes it clears the right tokens and the app opens employee sign-in, signing back in, or tablet setup. `AuthApi` has every call in IMP-Back's auth.md, and saves the tokens and employee it gets back. Apart from sign-in, Master mode, boxes, buildings, categories, employee accounts, deleted items, and settings, nothing is saved to the backend yet. The app runs in Chrome and on the team's Android emulator, with the server address chosen by a flag when it starts (see Android emulator). Each of the three themes is built from five colors, darkest to lightest, plus white (Core `#1E2030 #463A6E #8358BC #C8B6E0 #F4F0F9`, Nord `#2E3440 #434C5E #5E81AC #88C0D0 #ECEFF4`, Rift `#171732 #441D43 #AE3753 #E5AD82 #F7E4D6`), with lighter and darker steps of those five for lines and quiet text, and red only for Delete. Each has a dark sidebar (the darkest color) and a light page (the lightest). Their colors are set in `lib/theme.dart`, and all three use the Inter font. The dark and darker versions aren't built yet. The Rift logo at the top of the sidebar is drawn from the black and white template `R_logo.svg` in the team's logo folder, with its five layers (the outline, three portal bands, and the core, which is the portal's center and the R) filled with the theme's five colors as the app runs (`lib/widgets/rift_logo.dart`). While no employee is signed in (the start page, tablet setup, signing a tablet back in, and the PIN screen), the app uses the dark version of the store's default tablet theme from the store settings (`AppTheme.dark`, Rift's being `AppPalette.signedOut`), whatever the last employee chose. First-time setup is always dark Rift, since the store doesn't exist yet. A new tablet hears the default tablet theme from `GET /api/setup/status`, and a set-up tablet at every sign-in, keeping the last one in `TokenStore` so it starts in it. Those screens show the Rift logo with its name (RIFT over the portal, from `TEXT_logo.svg`), large on the setup steps. The Master sign-in that turns Master mode on is dark the same way, in the signed-in employee's own theme (`AppTheme.dark`, with Rift's being the signed-out look), and the app goes back to their theme when it closes. First-time setup is titled Set up RIFT, with the steps Master, Device, Employee, and Confirm. A signed-in employee whose preferences can't load gets a new employee's defaults (Rift). The sidebar, bottom bar, dashboard, and Box page use the style page's sizes (a 198 wide sidebar, 44 tall sidebar items, 48 tall fields, 91 tall bottom bars), and the bottom bar is split into three equal buttons. Pressing a bottom bar button darkens it from the center out, and pressing a sidebar item fills it with the selected item's color the same way, before its page opens (`lib/widgets/press_fill.dart`). Pages switch with a hard cut, with no slide or fade (`_NoTransition` in `lib/theme.dart`). The QR code on the Box page stays black on white in every theme so it scans like the printed label. The Boxes list shows each box's fullness as a round pill (Empty, Half, or Full) in the dashboard's colors for that fullness, every pill as wide as "Empty". Box locations read like `Processing Center · G-2`, on the Boxes list and Deleted Items. A box stored too long shows its days stored in a pill in the alert colors, in the Boxes list and on the Alerts page, which share the same row (`BoxRow` in `lib/screens/boxes/boxes_page.dart`). A new theme shows at once, with no fade.

## Setup (once per computer)

1. Install Flutter (stable channel). Check it with `flutter doctor`.
2. Clone the repo and fetch the packages:
   ```
   git clone git@github.com:lulixs/IMP-Front.git
   cd IMP-Front
   flutter pub get
   ```

## Running the app

```
flutter run -d chrome                              # normal start, on the screen the saved tokens pick
flutter run -d chrome -t lib/dev_dashboard.dart    # opens the dashboard once you have signed in on this browser
flutter run -d chrome -t lib/dev_login.dart        # skips setup and opens the Master sign-in (signing a tablet back in)
```

`lib/dev_dashboard.dart` and `lib/dev_login.dart` are for debugging only. Release builds always start from `lib/main.dart`, which picks the first screen from the saved tokens.

While the app is running, press `r` to reload your changes, `R` to restart, and `q` to quit.

## Android emulator

The team tests on a tablet-sized emulator called `IMP_Tablet` (D-161). A virtual device can't be copied between computers, so everyone makes their own with the steps below.

### Making the emulator (once per computer)

1. Make sure Android Studio and the Android SDK are installed and `flutter doctor` shows no Android problems. In Android Studio, open the SDK Manager, go to SDK Tools, and check "Android SDK Command-line Tools (latest)". Then put the tools on your PATH (see the notes for your system below) and check with `avdmanager list avd`.
2. Download the system image:
   ```
   sdkmanager "system-images;android-37.0;google_apis_playstore;x86_64"
   ```
3. Create the device:
   ```
   avdmanager create avd -n IMP_Tablet -d medium_tablet -k "system-images;android-37.0;google_apis_playstore;x86_64"
   ```
4. Open `IMP_Tablet.avd/config.ini` in your `.android/avd` folder and set these lines (they already exist, only the values change):
   ```
   hw.lcd.width=1600
   hw.lcd.height=2560
   hw.lcd.density=320
   hw.keyboard=yes
   hw.gpu.enabled=yes
   ```
   If the emulator feels slow, also set `hw.ramSize=4096`.

**Linux:** the SDK is usually at `~/Android/Sdk`. Add these to `~/.bashrc`:
```
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_USER_HOME="$HOME/.android"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$PATH"
```
`ANDROID_USER_HOME` matters when `XDG_CONFIG_HOME` is set (some desktops set it). Without it, `avdmanager` looks for devices in `~/.config/.android` while the emulator uses `~/.android`, and each can't see the other's devices.

**Windows:** the SDK is usually at `%LOCALAPPDATA%\Android\Sdk`, and the devices are in `%USERPROFILE%\.android\avd`. Add `cmdline-tools\latest\bin`, `emulator`, and `platform-tools` from the SDK folder to your Path. The tools are `avdmanager.bat` and `sdkmanager.bat`, but `avdmanager` and `sdkmanager` work too. The emulator needs a hypervisor: turn on "Windows Hypervisor Platform" in "Turn Windows features on or off", then restart.

**Mac with Apple silicon (M1 and later):** use `arm64-v8a` instead of `x86_64` in steps 2 and 3. The SDK is usually at `~/Library/Android/sdk`, and the devices are in `~/.android/avd`.

### Running everything (every time)

You need two terminals. The commands assume IMP-Back and IMP-Front are cloned into the same folder. On Windows or Mac, open Docker Desktop first.

**Terminal 1, the database and the API** (from the IMP-Back folder):
```
cd db
docker compose up -d
docker compose ps                  # wait until imp-mysql shows (healthy)
cd ..
dotnet run --project Imp.Api       # wait for: Now listening on: http://localhost:5000
```
Check it in a browser on your computer: http://localhost:5000/api/health/database should show `{"database":"ok"}`. Leave this terminal running.

**Terminal 2, the emulator and the app** (from the IMP-Front folder):
```
flutter emulators --launch IMP_Tablet      # wait for the tablet's home screen
adb devices                                # should show: emulator-5554   device
flutter pub get                            # only needed after pulling changes
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:5000
```
To land on the dashboard once you have signed in on the emulator, add `-t lib/dev_dashboard.dart`. To open the Box page with sample data, add `-t lib/dev_box_page.dart` instead (it doesn't need the backend). Inside the emulator, `localhost` means the emulator itself, and `10.0.2.2` means your computer. The server address is always chosen with this flag (D-158). Never edit it in `lib/config.dart`. Without the flag the app uses `http://localhost:5000`, which works in Chrome, and on a USB phone after `adb reverse` (below).

**When you're done:** press `q` in terminal 2, `Ctrl+C` in terminal 1, and close the emulator window. To stop the database too, run `docker compose stop` in IMP-Back's `db` folder (your data is kept).

The first Android build takes several minutes. Check the emulator's name with `adb devices` if it isn't `emulator-5554`.

If the dashboard can't connect, check that the API is running and that the flag is in the command. If the emulator freezes or acts strangely, start it with `emulator -avd IMP_Tablet -no-snapshot-load` for a clean boot, or add `-wipe-data` to reset it.

To test on a real Android phone plugged in by USB, run `adb reverse tcp:5000 tcp:5000` once the phone shows in `adb devices`, then run the app without the flag. The phone's `localhost:5000` then leads to your computer.

## Checks

Run both before committing:

```
flutter analyze    # should say: No issues found!
flutter test       # should say: All tests passed!
```

## Project layout

```
lib/
├── main.dart              starts the app on the screen startup.dart picks, and opens each sign-in screen
├── dev_dashboard.dart     the normal start-up, for dashboard work: opens the dashboard when signed in (debugging only)
├── dev_login.dart         starts the app on sign-in (debugging only)
├── dev_box_page.dart      starts the app on the Box page with sample data (debugging only)
├── theme.dart             the three themes' colors (Rift, Nord, Core) and logo colors, AppColors, text field style, selected option style, and the no-animation page change
├── appearance.dart        the signed-in employee's theme and box number style, and boxNumber()
├── idle_sign_out.dart     the idle timer that signs the employee out after the store's idle sign-out time
├── validators.dart        form checks shared by more than one screen, like the email check
├── session.dart           who is signed in and whether Master mode is on
├── startup.dart           picks the first screen from the saved tokens, and opens screens from outside a widget
├── api/                   ApiClient, ApiException, TokenStore, AuthApi (the sign-in calls), SettingsApi, and ApiScope (the shared ApiClient)
├── config.dart            the backend's address and request timeout
├── models/                data classes for API responses, with fromJson
├── screens/
│   ├── setup/             first-time setup: Master account, tablet name, first employee, confirmation
│   ├── login/             sign-in: the Master sign-in screen (tablet setup, signing back in, Master mode) and employee sign-in
│   ├── dashboard/         dashboard page and category cards
│   ├── accounts/          Accounts, its Add and Edit employee popup, the add and edit calls (employee_actions.dart), and its server connection (accounts_screen.dart)
│   ├── audit_log/         the Audit Log table (audit_log_list.dart) and its server connection, which loads it in pages (audit_log_screen.dart)
│   ├── boxes/             openBox, the Box page and its popups, its server connection (box_screen.dart), and sample data
│   ├── buildings/         Buildings, its Add building popup, and its server connection (buildings_screen.dart)
│   ├── categories/        the Categories page, its add and edit popup, the emoji picker, the add and edit calls shared with New Box (category_actions.dart), and its server connection (categories_screen.dart)
│   ├── deleted_items/     Deleted Items: the soft-deleted boxes with Restore, and its server connection (deleted_items_screen.dart)
│   ├── devices/           Devices: every tablet that has been set up, view only, and its server connection (devices_screen.dart)
│   ├── scanner/           the QR scanner
│   ├── settings/          Preferences (opened from the name card), Store Settings (a Master page), and the pieces they share
│   └── alerts/            the Alerts page, opened from the bottom bar
├── labels/                the box label PDF and printing it (box_label.dart)
└── widgets/
    ├── app_shell.dart     sidebar and bottom bar around the main pages
    ├── boxes_in_the_way.dart  the boxes that block a building or category delete, and their popup
    ├── box_helpers.dart   the shelf letter typing rules, the MM/DD/YY date format, and the 2:44 PM time format
    ├── press_fill.dart    the press animation for the bottom bar buttons and sidebar items
    ├── pull_to_refresh.dart  pull down to load a page again, shared by the dashboard, every sidebar page, and Alerts
    ├── rift_logo.dart     the Rift logo, drawn from the black and white template in the theme's colors
    └── common.dart        small pieces shared by every screen
assets/
├── fonts/                 Inter (400, 500, 600, and 700) and its license, OFL.txt
└── images/logo_nord.png   the old pre-colored logo, no longer used (rift_logo.dart draws the logo now)
test/                      tests for the screens, widgets, and models
prototype/                 the old click-through app, kept as a guide for style and layout
test_labels/               printed test labels (IMP-1, IMP-19, and one that isn't a box label) for trying the scanner
```

## Claude prompt logs

Every prompt sent to Claude Code in this repo is saved word for word, with a timestamp, in `claude_logs/`, with a folder for each person (named from your git `user.name`) and one markdown file per session, named by date and session. A hook does the logging: `.claude/settings.json` runs `.claude/hooks/log_prompt.py` each time a prompt is sent, so it needs Python 3 (`python3` or `python` on your PATH). Commit the log files along with your other changes. Nobody edits or deletes them, Claude included, and Claude doesn't read them for context.

## API contracts

The shape of each API response is defined in the backend repo under `docs/api/`, for example `docs/api/dashboard.md`. If a shape needs to change, change that file first, then the code on both sides.
