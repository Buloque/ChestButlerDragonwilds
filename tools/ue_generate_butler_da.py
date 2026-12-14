import os
import unreal

at = unreal.AssetToolsHelpers.get_asset_tools()
eal = unreal.EditorAssetLibrary

DT_STABILITY_PKG = "/Game/Gameplay/BaseBuilding_New"
DT_STABILITY_NAME = "DT_StabilityProfile"
DT_XP_PKG = "/Game/Gameplay/Progress/XPEventTables"
DT_XP_NAME = "DT_XPEvents_Building"

BP_PKG = "/Game/Gameplay/BaseBuilding/Actors/Props"
BP_NAME = "BP_BaseBuilding_Chest_Small"
BP_CLASS_PATH = BP_PKG + "/" + BP_NAME + "." + BP_NAME + "_C"

ICON_PNG = r"d:\Projeto_mods\Dragon Wilds mods\Chest Butler\tools\T_Icon_ChestButler.png"
ICON_PKG = "/Game/ChestButler"
ICON_NAME = "T_Icon_ChestButler"

DA_PKG = "/Game/Gameplay/BaseBuilding_New/BuildingPieces/ChestButler"
DA_NAME = "DA_ChestButler"


def log(msg):
    unreal.log_warning("[RSDW] " + str(msg))


def ensure_stub_bp():
    full = BP_PKG + "/" + BP_NAME
    if eal.does_asset_exist(full):
        return eal.load_asset(full)
    factory = unreal.BlueprintFactory()
    factory.set_editor_property("parent_class", unreal.BaseBuildingActor)
    bp = at.create_asset(BP_NAME, BP_PKG, unreal.Blueprint, factory)
    eal.save_loaded_asset(bp)
    log("created stub BP: " + full)
    return bp


def ensure_datatable_stub(pkg, name):
    full = pkg + "/" + name
    if eal.does_asset_exist(full):
        return eal.load_asset(full)
    factory = unreal.DataTableFactory()
    factory.set_editor_property("struct", unreal.StabilityProfile.static_struct())
    dt = at.create_asset(name, pkg, unreal.DataTable, factory)
    eal.save_loaded_asset(dt)
    log("created stub DT: " + full)
    return dt


def import_icon():
    full = ICON_PKG + "/" + ICON_NAME
    imp = unreal.AssetImportTask()
    imp.filename = ICON_PNG
    imp.destination_path = ICON_PKG
    imp.destination_name = ICON_NAME
    imp.automated = True
    imp.replace_existing = True
    imp.save = True
    at.import_asset_tasks([imp])
    return eal.load_asset(full)


def main():
    bp = ensure_stub_bp()
    dt_stab = ensure_datatable_stub(DT_STABILITY_PKG, DT_STABILITY_NAME)
    dt_xp = ensure_datatable_stub(DT_XP_PKG, DT_XP_NAME)
    tex = import_icon()

    da_full = DA_PKG + "/" + DA_NAME
    if eal.does_asset_exist(da_full):
        eal.delete_asset(da_full)

    factory = unreal.DataAssetFactory()
    factory.set_editor_property("data_asset_class", unreal.BuildingPieceData)
    da = at.create_asset(DA_NAME, DA_PKG, unreal.BuildingPieceData, factory)

    da.set_editor_property("display_name", "Baú Mordomo")
    da.set_editor_property("description", "Centraliza e organiza automaticamente os itens nos baús próximos.")
    da.set_editor_property("persistence_id", "ChestButler_AshChest_v1")
    if tex is not None:
        da.set_editor_property("display_icon", tex)

    tag = unreal.RSDWEditorTools.rsdw_make_tag(unreal.Name("BaseBuilding.PieceType.Base"))
    da.set_editor_property("piece_tag", tag)

    h_stab = unreal.DataTableRowHandle()
    h_stab.set_editor_property("data_table", dt_stab)
    h_stab.set_editor_property("row_name", "Tier1_Base")
    da.set_editor_property("building_stability_profile_row_handle", h_stab)

    h_xp = unreal.DataTableRowHandle()
    h_xp.set_editor_property("data_table", dt_xp)
    h_xp.set_editor_property("row_name", "Build_Wall_Tier1")
    da.set_editor_property("build_xp_event", h_xp)

    try:
        ref = unreal.SystemLibrary.conv_soft_class_path_to_soft_class_ref(unreal.SoftClassPath(BP_CLASS_PATH))
        da.set_editor_property("buildable_actor", ref)
    except Exception:
        da.set_editor_property("buildable_actor", bp.generated_class())

    da.set_editor_property("requirements", [])
    try:
        da.set_editor_property("b_ignore_automatic_unlocks", True)
    except Exception:
        pass
    assert eal.save_loaded_asset(da), "Failed to save DA_ChestButler"
    log("generated " + da_full)
    print("RSDW_TASK_OK")


if __name__ == "__main__":
    main()
