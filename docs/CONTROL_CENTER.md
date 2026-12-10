# Lancelloth — Obsidian Control Center

## Concept and scope
The approved concept board is the visual reference: graphite/navy surfaces, violet navigation, semantic green/amber/red and a dense native desktop layout. This increment implements a native OTUI workspace with seven sections: overview, Combo, Healing, CaveBot, TargetBot, NDBO and settings. It is not a pixel-perfect copy of the generated board and does not include the illustrated banner, a Figma file, or external fonts.

## Use
After updating/reloading, Main > Lancelloth | Central. Open the window on demand; "Interface original" or Escape closes it. Small viewports keep the old interface. All original panels and shortcuts remain accessible. No global styles or saved configuration schema are replaced.

## Actual integration
- Existing Combo and UP macros expose status and a UI toggle, with current profile and area thresholds; a read-only technique table shows manually registered cooldown and resource values, unknown values as ?. No new spell executor.
- Recovery/Cave/Target controls invoke the existing APIs, while Buff status reads its existing macro. Original editors remain authoritative.
- NDBO provides read-only runtime configuration snapshot, per-section panel navigation and the existing actions. No duplicated macro or config store.
- The control center does not claim server cooldown acknowledgement, storage safety, connection status, or enabled state without a source. UI status refreshes only while visible.
- Cave/Target route, loot and priority editing still occurs in the native panels. Recovery, Combo and NDBO editing still opens their existing windows. The design board's full inline editing and art are not implemented in this increment. Combo now also offers an explicit eight-step temporal preview using observed players/monsters and percentage chakra; it is an estimate and never dispatches spells.

## Validation
Added isolated status semantics test. Native APIs checked against OTCv8's UI/tab implementation and current Lancelloth. No OTClient runtime/visual regression executed here. Test at supported viewport sizes, with Main/Cave/Target/Tools/HP tabs, joined Target, combo profile changes, disabled/online states, NDBO dirty forms, repeated reload, and Escape/legacy fallback. Verify all preexisting hotkeys, macros and saved profiles remain unchanged.

The NDBO runtime snapshot is fetched once per status refresh, and enabled-but-not-ready or faulted modules are marked unavailable. The planner supports the same optional player-area gate as the live Combo UP. Existing callers without the new fields preserve their behavior.

## Hotfix — crash while opening the central window
The OTUI had two sibling anchor cycles (heading/state and rows/scroll). OTCv8's native UIAnchorLayout resolves sibling anchor dependencies recursively; a fork may fail in native code, which Lua pcall cannot intercept. Both cycles were removed, as was dynamic card anchoring. The window is populated before being shown. A static dependency check of the control-center OTUI detected the two cycles before and none after the patch. This is a concrete defect correction, not a confirmed diagnosis of the user's native crash without the client log or crash dump. Client validation remains required.
