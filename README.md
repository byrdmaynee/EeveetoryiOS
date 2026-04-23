# Eeveetory iOS — Native SwiftUI Xcode Project

A complete native iOS port of the Eeveetory Pokémon card cataloging app, using the same HostGator backend at `https://byrdmayne.com/api`.

## How to Open

1. Open **Xcode** (15+ recommended)
2. File → Open → navigate to this folder
3. Select **`EeveetoryiOS.xcodeproj`** and open it
4. Select your Development Team in **Signing & Capabilities**
5. Pick a simulator or your iPhone as the target
6. ▶ Run

> No external dependencies — this project uses only Apple frameworks (AVFoundation, Vision, SwiftUI) and the same PHP/MySQL HostGator backend.

## Architecture

| Layer | Swift equivalent |
|---|---|
| `services/auth.ts` | `Services/AuthService.swift` (Keychain) |
| `services/backup.ts` | `Services/BackupService.swift` (same JSON-lines `.pvb` format) |
| `services/pokeTCG.ts` | `Services/PokeTCGService.swift` |
| `services/messages.ts` | `Services/MessagesService.swift` |
| `services/catalog.ts` | `Services/CatalogService.swift` |
| `store/collection.ts` | `Persistence/CollectionStore.swift` (UserDefaults) |
| `store/auth.ts` | `ViewModels/AppState.swift` |

## Features Ported

- ✅ Splash / login / register with forgot password
- ✅ ML Kit OCR → **Apple Vision framework** (same name-extraction logic)
- ✅ PokéTCG API card search with debounce + pagination
- ✅ Add card form (Raw/Graded, conditions, graders, cost, notes)
- ✅ Collection tab — 2-column grid, search, filter by type, sort
- ✅ Collection stats bar (unique, total, value, spent)
- ✅ Card detail view with edit + delete
- ✅ Messages inbox with 30-second polling (matches HostGator constraint)
- ✅ Message threads with card attachments
- ✅ New message composer with user search
- ✅ User/Trainer search + public catalog view
- ✅ Settings: backup push/pull, account settings
- ✅ Account settings: change password, catalog visibility, delete account
- ✅ Server backup sync on login + collection tab focus
- ✅ Same compact JSON-lines backup format as React Native app

## Same Backend

- DB: `byrdmayne_eeveetory` on HostGator
- Bundle ID: `com.byrdmayne.eeveetory`
- API base: `https://byrdmayne.com/api`

## Difference from React Native version

The only meaningful difference is OCR: **Apple Vision** replaces ML Kit. The name-extraction strategy is identical — pick the bounding box with the largest height (= biggest font = card name).
