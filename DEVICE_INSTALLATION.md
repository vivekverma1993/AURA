# Installing Aura on your iPhone
1. **Open** `Aura.xcodeproj` (run `xcodegen generate` first if missing).
2. **Free Apple account:** Xcode › Settings › Accounts › + › Apple ID.
3. **Signing:** create `Config/Signing.local.xcconfig` (git-ignored):
   ```
   AURA_BUNDLE_PREFIX = com.yourname
   DEVELOPMENT_TEAM = YOURTEAMID
   ```
   - `AURA_BUNDLE_PREFIX` must be globally unique and must **not** already end in `.aura` — the project appends `.aura` / `.aura.widgets` for you (e.g. `com.yourname` → `com.yourname.aura`).
   - Team ID: Accounts › your team, or Signing & Capabilities.
   - For targets **Aura** and **AuraWidgets** confirm *Automatically manage signing* shows no errors.
4. **Developer Mode:** iPhone › Settings › Privacy & Security › Developer Mode › On, restart.
5. Connect the iPhone, choose it as destination, scheme **Aura**, press Run.
6. **Trust:** Settings › General › VPN & Device Management › your Apple ID › Trust.
7. **Renew:** free profiles expire after 7 days — connect and press Run again (data is kept if you don't delete the app).
8. *(Optional)* Scheme **Aura-AppGroup** enables shared storage between the app and widgets. **Do not use this on a free Personal Team** — App Groups usually require a paid Apple Developer Program membership. Stay on scheme **Aura** until App Group registration succeeds in Xcode.

## Using it
- **Home widgets:** touch & hold home screen › + › Aura. Long-press a widget › Edit Widget to restyle.
- **Lock widgets:** touch & hold lock screen › Customize › add under the clock.
- **Wallpapers:** save to Photos from Aura, then Settings › Wallpaper › Add New Wallpaper › Photos.
- **Icons:** export from an icon pack, then follow the in-app Shortcuts guide.
- **Import/export themes:** My Studio › Import theme, or Theme › Export theme file (`.auratheme`; AirDrop/Files; opening one in Files offers Aura).
