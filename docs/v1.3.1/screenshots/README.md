# Tawalla v1.3.1 screenshots

* `device-api34/` — Android 14 emulator (x86_64, 320×640, 160 dpi), v1.3.1 release APK, CI run 47692873145 (head 9480ecc):
  splash (01, 02), the 7 introduction pages in English (03, 04-2 … 04-7), Home after "Get Started" (05).
* `device-api35/` — Android 15 emulator, same APK code, CI run 47681144732 (head 42e757d, app code identical apart from the
  committed text corrections): splash, introduction, Home.
* `v131-renders/` — renders of the new v1.3.1 screens from the widget tests (`test/v131_test.dart`, CI run 47692873145):
  splash, 7 introduction pages and Home in English light, English dark and Urdu (RTL) light, 360×800 and 411×891.
* `key-screens/` — the existing screens rendered with the v1.3.1 code (`test/v130_screens_test.dart`, same run):
  Home, Qur'an surah list and reader, duas home and reader, a'mal, by-Masoom, prayer times and settings, alarms, settings —
  English light, English dark, Urdu light.

Device screenshots after Home (dark mode, Settings, upgrade) do not exist: the CI emulator exited as Home appeared (see `test-results.md`).
Widget-test renders use the test font set and a fixed clock, so they can differ in small details from a phone.
