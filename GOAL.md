# Goal: Navigation fix + visual overhaul for Fuerza de Ventas

## Location
`D:\DAM\app_banco_los_andes\app_fuerza_ventas_los_andes`

## Status
**DONE** ✅ — All tasks completed.

## Completed
1. **Drawer navigation fix**: `app_drawer.dart:231` — `pushReplacement` → `push`. Every drawer‑accessed screen now has a visible back arrow (via `GradientAppBar` automatic leading) and a working drawer for further navigation.
2. **Placeholder `/ficha` route**: Added `GradientAppBar` + icon + "Selecciona un cliente..." text + "Ir a cartera" button in `router.dart`.
3. **AppDrawer visual polish**: Initials avatar (e.g. "JV") instead of generic logo; rounded active‑state item containers with tint.
4. **EmptyState widget**: Replaced raw `Center(child: Text(...))` with reusable `EmptyState` in `historial_screen`, `borradores_screen`, `campanas_screen`, `alertas_screen`.
5. **Cleanup**: Removed unused `logo_los_andes.dart` import from `app_drawer.dart`; removed unused `empty_state.dart` import from `router.dart`.

## Verification
- `flutter analyze`: **0 errors, 0 warnings** (36 info‑level pre‑existing items only)
- `flutter build apk --debug`: **Build succeeded** ✅
