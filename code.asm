// user/apps/code/code.asm — Standalone Native Hydro Code.app Executable (EXE1, Dual-Arch, 100% PIC, Strict W^X)
// Handles (Spec 14 §5):
//   Slot 0..2: Self Proc / VmSpace / Job
//   Slot 3:    HANDLE_WINDOW (ChannelEnd to porygon.exe)
//   Slot 4:    HANDLE_FONTS  (RO VmObj of fonts.glyf — supports raw or 8-byte length prefix)
//   Slot 5:    HANDLE_ICONS  (RO VmObj of icons.vpk / core_icons.vpk — supports raw or 8-byte length prefix)
//   Slot 8:    HANDLE_STORAGE_DIR (optional Storage Protocol v1 ChannelEnd to storage.exe)

import "l0/types.asm" as typ
import "l0/mm_types.asm" as mm
import "l0/ipc_types.asm" as ipc
import "l0/sys_types.asm" as st
import "l0/trap_types.asm" as tt
import "l0/syscalls.asm" as sc
import "l0/errors.asm" as err
import "std/mem.asm" as mem
import "std/unicode.asm" as unicode
import "std/toml.asm" as toml
import "std/parse.asm" as parse
import "std/json.asm" as json
import "std/gfx/blit.asm" as blit
import "std/compress/deflate.asm" as deflate
import "std/enc/codec.asm" as codec
import "std/gfx/png.asm" as png
import "user/lib/system_calls.asm" as usys
import "user/lib/storage.asm" as storage
import "user/gfs/protocol/storage_protocol.asm" as sproto
import "user/lib/gfx/math.asm" as math
import "user/lib/gfx/color.asm" as color
import "user/lib/gfx/motion.asm" as motion
import "user/lib/gfx/surface.asm" as surface
import "user/lib/gfx/blur_shadow.asm" as effects
import "user/lib/gfx/font.asm" as font
import "user/vex/vector.asm" as vector
import "user/emerald/common/panel_ui.asm" as ui
import "user/lib/emerald/protocol.asm" as proto
import "user/lib/emerald/client.asm" as window
import "user/lib/emerald/menu.asm" as gmenu
import "user/lib/emerald/runtime.asm" as rt
import "user/lib/emerald/file_picker.asm" as fpick
import "kahlua/lib.asm" as klua
import "user/lib/milotic/types.asm" as mtypes
import "user/lib/milotic/render_sink.asm" as msink
import "user/lib/milotic/uiml.asm" as muiml
import "user/lib/milotic/css.asm" as mcss
import "user/lib/milotic/layout.asm" as mlay
import "user/lib/milotic/desktop_preview.asm" as mprev
import "user/lib/milotic/render.asm" as mren
import "user/lib/milotic/milotic.asm" as milotic
import "user/apps/code/themes.asm" as themes
import "user/apps/code/grammar.asm" as grammar
import "user/apps/code/intel.asm" as intel
import "user/apps/code/plugins.asm" as plugins
import "user/apps/code/code_core.asm" as core
import "user/apps/code/code_chrome.asm" as cchrome

export _start

// ============================================================================
// Machine-Checked Dual-Arch Contracts (`sysv_x64` + `aapcs64`)
// ============================================================================

contract init_assets
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 1024
    stack_net 0
end

contract init_storage
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 2048
    stack_net 0
end

contract scan_dir_children
    inputs    abi.arg0, abi.arg1, abi.arg2, abi.arg3, abi.arg4
    outputs   abi.ret0
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 6144
    stack_net 0
end

contract refresh_active_project_tree
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 11264
    stack_net 0
end

contract gfs_toggle_tree_dir
    inputs    abi.arg0
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 8192
    stack_net 0
end

contract open_folder_bar
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 11264
    stack_net 0
end

contract init_shell_ctl
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 512
    stack_net 0
end

contract init_bundle
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 1024
    stack_net 0
end

contract load_gfs_subdir_assets
    inputs    abi.arg0, abi.arg1, abi.arg2, abi.arg3
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 8192
    stack_net 0
end

contract load_user_settings
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 7168
    stack_net 0
end

contract save_user_settings
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 8192
    stack_net 0
end

contract plugin_dispatch_trampoline
    inputs    abi.arg0, abi.arg1, abi.arg2
    outputs   abi.ret0
    clobbers  abi.volatile_gp, flags
    stack_max 4096
    stack_net 0
end

contract init_themes_grammars_plugins
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 10240
    stack_net 0
end

contract reload_plugins
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 9216
    stack_net 0
end

contract run_plugin_command
    inputs    abi.arg0
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 9216
    stack_net 0
end

contract emit_plugin_event
    inputs    abi.arg0
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 9216
    stack_net 0
end

contract spawn_new_window
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 1024
    stack_net 0
end

contract init_intel
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 2048
    stack_net 0
end

contract intel_refresh_active
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 9216
    stack_net 0
end

contract intel_index_gfs_dir
    inputs    abi.arg0, abi.arg1, abi.arg2
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 8192
    stack_net 0
end

contract intel_do_complete
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 9216
    stack_net 0
end

contract intel_do_format
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 9216
    stack_net 0
end

contract intel_do_rename
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 10240
    stack_net 0
end

contract open_intel_loc
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 8192
    stack_net 0
end

contract gfs_open_folder
    inputs    abi.arg0, abi.arg1, abi.arg2, abi.arg3
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 9728
    stack_net 0
end

contract gfs_open_dropped_path
    inputs    abi.arg0, abi.arg1
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 11264
    stack_net 0
end

contract gfs_handle_launch_arg
    inputs    none
    outputs   abi.ret0
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 11264
    stack_net 0
end

contract gfs_load_path
    inputs    abi.arg0, abi.arg1, abi.arg2
    outputs   abi.ret0
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 7168
    stack_net 0
end

contract gfs_load_active
    inputs    none
    outputs   abi.ret0
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 7680
    stack_net 0
end

contract gfs_save_file
    inputs    none
    outputs   abi.ret0
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 11776
    stack_net 0
end

contract auto_save_dirty_tabs
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 11776
    stack_net 0
end

contract flush_frame
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 6144
    stack_net 0
end

contract do_reload
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 11776
    stack_net 0
end

contract sync_cursor
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 512
    stack_net 0
end

contract ensure_anim_timer
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 256
    stack_net 0
end

contract open_tree_file
    inputs    abi.arg0
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 9728
    stack_net 0
end

contract open_path_file
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 11776
    stack_net 0
end

contract close_handle_if_valid
    inputs    abi.arg0
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 128
    stack_net 0
end

contract load_sealed_exe_from_gfs
    inputs    abi.arg0, abi.arg1, abi.arg2
    outputs   abi.ret0
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 6656
    stack_net 0
end

contract build_args_vmo
    inputs    abi.arg0, abi.arg1, abi.arg2, abi.arg3
    outputs   abi.ret0
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 512
    stack_net 0
end

contract build_cleanup_handles
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 256
    stack_net 0
end

contract stop_build
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 512
    stack_net 0
end

contract drain_build_stream
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 512
    stack_net 0
end

contract on_build_proc_terminated
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 11776
    stack_net 0
end

contract start_build
    inputs    abi.arg0
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 12800
    stack_net 0
end

contract open_diag_file
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 8192
    stack_net 0
end

contract dispatch_outcome
    inputs    abi.arg0, abi.arg1, abi.arg2
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 13312
    stack_net 0
end

contract handle_window_event
    inputs    abi.arg0, abi.arg1, abi.arg2
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 14848
    stack_net 0
end

contract publish_global_menu
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 4608
    stack_net 0
end

contract open_prefs_window
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 4608
    stack_net 0
end

contract close_prefs_window
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 512
    stack_net 0
end

contract flush_prefs_frame
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 4096
    stack_net 0
end

contract dispatch_menu_action
    inputs    abi.arg0, abi.arg1
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 14336
    stack_net 0
end

contract handle_prefs_event
    inputs    abi.arg0, abi.arg1, abi.arg2
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 14848
    stack_net 0
end

contract sync_picker_palette
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 512
    stack_net 0
end

contract open_picker_window
    inputs    abi.arg0
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 6144
    stack_net 0
end

contract close_picker_window
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 512
    stack_net 0
end

contract flush_picker_frame
    inputs    none
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 4096
    stack_net 0
end

contract handle_picker_event
    inputs    abi.arg0, abi.arg1, abi.arg2
    outputs   none
    clobbers  abi.volatile_gp, abi.syscall_clobbers, flags
    stack_max 14848
    stack_net 0
end

// ============================================================================
// Constants & Runtime State Layout
// ============================================================================

HANDLE_SHELL_CTL    = (1 << 16) | 7
HANDLE_STORAGE_DIR  = (1 << 16) | 8
KEY_WINDOW          = 1
KEY_ANIM_TIMER      = 2
KEY_BUILD_STREAM    = 3
KEY_BUILD_PROC      = 4
KEY_PREFS_WIN       = 5
KEY_PICKER_WIN      = 6
PICKER_ENTRIES_VMO_BYTES = 65536            // Transient 64 KiB RW VMO for PickerEntry[512] (zero persistent BSS bloat)
ANIM_FRAME_NS       = 16000000
FONT_CACHE_BYTES    = 262144                // >= font.MIN_CACHE_BYTES (192,512 B)
VEC_SCRATCH_BYTES   = 2097152               // 2 MiB VEX v1 Retina live preview & icon rasterizer scratch
PLUGIN_HEAP_BYTES   = 524288                // 512 KiB dedicated Kahlua Lua 5.5 plugin heap
INTEL_ARENA_BYTES   = 2097152               // 2 MiB dedicated WorkspaceIndex arena (scales to full codebase)
INTEL_EDITS_CAP     = 512
INTEL_DIR_Q_CAP     = 64                    // Iterative BFS queue for project folder indexing (depth <= 6)
JSON_TOK_CAP        = 2048                  // TextMate .tmLanguage.json flat DOM token cap

struct IntelDirItem, layout=c
    dir_id:   u64                           // +0x00
    depth:    u32                           // +0x08
    path_len: u32                           // +0x0C
    path:     u8[256]                       // +0x10
end
assert IntelDirItem.SIZE == 272
ASSET_MAX_BYTES     = 262144                // 256 KiB cap per theme/grammar/plugin file
BUILD_MEM_LIMIT     = 67108864              // 64 MiB isolated compiler child Job quota
BUILD_MAX_HANDLES   = 32
BUILD_STACK_BYTES   = 262144                // 256 KiB stack for sapphire.exe / hydro.exe
BUILD_STREAM_CAP    = 16384                 // 16 KiB stdout/stderr ByteStream
BUILD_MAX_IMG_BYTES = 16777216              // 16 MiB hard cap per EXE1 compiler image
GFS_RIGHTS_RO       = typ.RIGHT_READ | typ.RIGHT_MAP | typ.RIGHT_INSPECT | typ.RIGHT_ENUMERATE
GFS_RIGHTS_RW       = GFS_RIGHTS_RO | typ.RIGHT_WRITE | typ.RIGHT_FLUSH
CHAN_IPC_RIGHTS     = typ.RIGHT_READ | typ.RIGHT_WRITE | typ.RIGHT_WAIT | typ.RIGHT_INSPECT | typ.RIGHT_TRANSFER
STREAM_WR_RIGHTS    = typ.RIGHT_WRITE | typ.RIGHT_WAIT | typ.RIGHT_INSPECT
VMO_RO_RIGHTS       = typ.RIGHT_READ | typ.RIGHT_MAP | typ.RIGHT_INSPECT

struct RuntimeState, layout=c
    pool:             rt.SurfacePool        // +0x000 (376 B)
    port_h:           u64                   // +0x170  main window event Port
    fs_port_h:        u64                   // +0x178  optional Port slot passed to storage.*
    fonts_va:         u64                   // +0x180
    fonts_map_len:    u64                   // +0x188
    icons_va:         u64                   // +0x190
    icons_map_len:    u64                   // +0x198
    config_serial:    u32                   // +0x1A0
    has_fonts:        u32                   // +0x1A4
    has_storage:      u32                   // +0x1A8
    should_exit:      u32                   // +0x1AC
    custom_font_vmo:  u64                   // +0x1B0
    custom_font_va:   u64                   // +0x1B8
    custom_font_mlen: u64                   // +0x1C0
    anim_timer:       rt.AnimTimer          // +0x1C8 (24 B)
    build_job_h:      u64                   // +0x1E0
    build_proc_h:     u64                   // +0x1E8
    build_stream_rx:  u64                   // +0x1F0
    build_active:     u32                   // +0x1F8
    has_shell_ctl:    u32                   // +0x1FC
    bundle_kind:      u32                   // +0x200  0=none, 1=GFS dir ChannelEnd, 2=GRD1 VmObj
    bundle_pad:       u32                   // +0x204
    bundle_va:        u64                   // +0x208  GRD1 mapped data_ptr (if bundle_kind==2)
    bundle_len:       u64                   // +0x210  GRD1 data_len
    plug_heap_vmo:    u64                   // +0x220
    plug_heap_va:     u64                   // +0x228
    intel_arena_vmo:  u64                   // +0x230  2 MiB RW VmObj for WorkspaceIndex
    intel_arena_va:   u64                   // +0x238
    prefs_pool:         rt.SurfacePool      // +0x240 (376 B) dedicated Preferences window SurfacePool
    prefs_win_ch:       u64                 // +0x3B8  singleton Preferences window ChannelEnd (0 = closed)
    prefs_cfg_ser:      u32                 // +0x3C0  last configure serial of Preferences window
    gm_len:             u32                 // +0x3C4  serialized "GMNU" v1 byte length in gm_out
    picker_pool:        rt.SurfacePool      // +0x3C8 (376 B) dedicated File Picker dialog SurfacePool
    picker_win_ch:      u64                 // +0x540  singleton File Picker ChannelEnd (0 = closed)
    picker_entries_vmo: u64                 // +0x548  transient 64 KiB RW VMO for PickerEntry[512]
    picker_entries_va:  u64                 // +0x550  mapped VA of transient PickerEntry VMO
    picker_cfg_ser:     u32                 // +0x558  last configure serial of File Picker dialog
    main_surface_id:    u32                 // +0x55C  surface_id of main Code window (parent_id for ROLE_DIALOG)
end
assert RuntimeState.SIZE == 0x560
assert RuntimeState.ALIGN == 8

// ============================================================================
// Read-Only Data & BSS
// ============================================================================

STR_LOADED_LEN     = 11
STR_NEW_LEN        = 24
STR_NO_GFS_LEN     = 19
STR_SAVE_ERR_LEN   = 11
STR_OPEN_ERR_LEN   = 19
STR_RO_FILE_LEN    = 23
STR_RO_DIR_LEN     = 16
STR_CUT_LIM_LEN    = 40
STR_COPY_LIM_LEN   = 36
STR_OPENED_DIR_LEN  = 13
STR_BLD_UNSUP_LEN   = 36
STR_BLD_NOSAVE_LEN  = 25
STR_BLD_ERR_LEN     = 21
STR_BLD_NOTOOL_LEN  = 18
STR_NOT_DIR_LEN     = 21
STR_PLUG_OK_LEN     = 20
STR_PLUG_ERR_LEN    = 19
STR_PATH_TOO_LONG_LEN = 25

region rodata, alloc, align=8
    str_init_title:   byte "Code", 0
    str_app_id:       byte "ruby.code", 0
    str_code_app:     byte "/Applications/Code.app", 0
    str_new_win_arg:  byte "--new-window", 0
    str_empty_arg:    byte "--empty", 0
    str_themes_dir:   byte "themes", 0
    str_grammars_dir: byte "grammars", 0
    str_plugins_dir:  byte "plugins", 0
    str_cfg_themes:   byte "Settings/Code/themes", 0
    str_cfg_grammars: byte "Settings/Code/grammars", 0
    str_cfg_plugins:  byte "Settings/Code/plugins", 0
    str_cfg_code:     byte "Settings/Code", 0
    str_cfg_settings: byte "Settings/Code/settings.toml", 0
    str_code_sub:     byte "Code", 0
    str_home_dir:     byte "Home", 0
    str_temp_dir:     byte "Temp", 0
    str_std_dir:      byte "System/Toolchain/std", 0
    str_sapphire_exe: byte "System/Toolchain/sapphire.exe", 0
    str_hydro_exe:    byte "System/Toolchain/hydro.exe", 0
    str_tc_sapphire:  byte "sapphire", 0
    str_tc_hydro:     byte "hydro", 0
    str_tc_build:     byte "build", 0
    str_tc_check:     byte "check", 0
    str_tc_compile:   byte "compile", 0
    str_tc_emit:      byte "--emit", 0
    str_tc_exe:       byte "exe", 0
    str_tc_contracts: byte "--contracts", 0
    str_tc_target:    byte "--target", 0
    str_tc_both_tgt:  byte "sysv_x64,aapcs64", 0
if_arch x86
    str_tc_host_tgt:  byte "sysv_x64", 0
    TC_HOST_TGT_LEN   = 9
elseif_arch aarch64
    str_tc_host_tgt:  byte "aapcs64", 0
    TC_HOST_TGT_LEN   = 8
end
    str_tc_tflag:     byte "-t", 0
    str_tc_portable:  byte "portable", 0
    str_tc_oflag:     byte "-o", 0
    str_ext_exe:      byte ".exe", 0
    str_ext_asm:      byte ".asm", 0
    str_bld_proc_nm:  byte "code-build", 0
    str_home_lbl:     byte "/Home", 0
    str_settings_dir: byte "Settings", 0
    str_settings_lbl: byte "/Settings", 0
    str_apps_dir:     byte "Applications", 0
    str_apps_lbl:     byte "/Applications", 0
    str_loaded:       byte "Loaded file"
    assert $ - str_loaded == STR_LOADED_LEN
    byte 0
    str_new_file:     byte "New file (not saved yet)"
    assert $ - str_new_file == STR_NEW_LEN
    byte 0
    str_no_gfs:       byte "Storage unavailable"
    assert $ - str_no_gfs == STR_NO_GFS_LEN
    byte 0
    str_save_err:     byte "Save failed"
    assert $ - str_save_err == STR_SAVE_ERR_LEN
    byte 0
    str_open_err:     byte "Could not open file"
    assert $ - str_open_err == STR_OPEN_ERR_LEN
    byte 0
    str_ro_file:      byte "Read-only (over 32 KiB)"
    assert $ - str_ro_file == STR_RO_FILE_LEN
    byte 0
    str_ro_dir:       byte "Read-only folder"
    assert $ - str_ro_dir == STR_RO_DIR_LEN
    byte 0
    str_cut_limit:    byte "Selection too large to cut (1 KiB limit)"
    assert $ - str_cut_limit == STR_CUT_LIM_LEN
    byte 0
    str_copy_limit:   byte "Copied first 1 KiB (clipboard limit)"
    assert $ - str_copy_limit == STR_COPY_LIM_LEN
    byte 0
    str_opened_dir:   byte "Opened folder"
    assert $ - str_opened_dir == STR_OPENED_DIR_LEN
    byte 0
    str_bld_unsup:    byte "Build supports .asm and .hydro files"
    assert $ - str_bld_unsup == STR_BLD_UNSUP_LEN
    byte 0
    str_bld_nosave:   byte "Save file before building"
    assert $ - str_bld_nosave == STR_BLD_NOSAVE_LEN
    byte 0
    str_bld_err:      byte "Could not start build"
    assert $ - str_bld_err == STR_BLD_ERR_LEN
    byte 0
    str_bld_notool:   byte "Compiler not found"
    assert $ - str_bld_notool == STR_BLD_NOTOOL_LEN
    byte 0
    str_not_dir:      byte "Could not open folder"
    assert $ - str_not_dir == STR_NOT_DIR_LEN
    byte 0
    str_plug_ok:      byte "Reloaded Lua plugins"
    assert $ - str_plug_ok == STR_PLUG_OK_LEN
    byte 0
    str_plug_err:     byte "Plugin error / fuel"
    assert $ - str_plug_err == STR_PLUG_ERR_LEN
    byte 0
    str_path_too_long: byte "Path too long (max 255 B)"
    assert $ - str_path_too_long == STR_PATH_TOO_LONG_LEN
    byte 0
    str_prefs_title:  byte "Code Preferences", 0

    // Native "GMNU" v1 Global Menu strings (Code / File / Edit / View / Build / Window / Help)
    sm_code:      byte "Code"
    sm_about:     byte "About Code"
    sm_prefs:     byte "Preferences..."
    sm_sc_prefs:  byte "Ctrl+,"
    sm_quit:      byte "Quit Code"
    sm_sc_quit:   byte "Ctrl+Q"
    sm_file:      byte "File"
    sm_new:       byte "New File"
    sm_sc_new:    byte "Ctrl+N"
    sm_open:      byte "Open File..."
    sm_sc_open:   byte "Ctrl+O"
    sm_openf:     byte "Open Folder..."
    sm_sc_openf:  byte "Ctrl+Shift+O"
    sm_save:      byte "Save"
    sm_sc_save:   byte "Ctrl+S"
    sm_saveas:    byte "Save As..."
    sm_sc_saveas: byte "Ctrl+Shift+S"
    sm_reload:    byte "Reload File"
    sm_sc_reload: byte "Ctrl+R"
    sm_clstab:    byte "Close Tab"
    sm_sc_clstab: byte "Ctrl+W"
    sm_clswin:    byte "Close Window"
    sm_edit:      byte "Edit"
    sm_undo:      byte "Undo"
    sm_sc_undo:   byte "Ctrl+Z"
    sm_redo:      byte "Redo"
    sm_sc_redo:   byte "Ctrl+Shift+Z"
    sm_cut:       byte "Cut"
    sm_sc_cut:    byte "Ctrl+X"
    sm_copy:      byte "Copy"
    sm_sc_copy:   byte "Ctrl+C"
    sm_paste:     byte "Paste"
    sm_sc_paste:  byte "Ctrl+V"
    sm_selall:    byte "Select All"
    sm_sc_selall: byte "Ctrl+A"
    sm_dup:       byte "Duplicate Line"
    sm_sc_dup:    byte "Ctrl+D"
    sm_cmt:       byte "Toggle Comment"
    sm_sc_cmt:    byte "Ctrl+/"
    sm_find:      byte "Find..."
    sm_sc_find:   byte "Ctrl+F"
    sm_repl:      byte "Find & Replace..."
    sm_sc_repl:   byte "Ctrl+H"
    sm_goto:      byte "Go to Line..."
    sm_sc_goto:   byte "Ctrl+I"
    sm_view:      byte "View"
    sm_side:      byte "Toggle Sidebar"
    sm_sc_side:   byte "F9"
    sm_bldo:      byte "Toggle Build Output"
    sm_sc_bldo:   byte "Ctrl+Shift+B"
    sm_vexp:      byte "Toggle VEX Preview"
    sm_sc_vexp:   byte "Ctrl+P"
    sm_zin:       byte "Zoom In"
    sm_sc_zin:    byte "Ctrl++"
    sm_zout:      byte "Zoom Out"
    sm_sc_zout:   byte "Ctrl+-"
    sm_zrst:      byte "Actual Size"
    sm_sc_zrst:   byte "Ctrl+0"
    sm_full:      byte "Toggle Maximize"
    sm_sc_full:   byte "F11"
    sm_build:     byte "Build"
    sm_bldrun:    byte "Build / Stop"
    sm_sc_bldrun: byte "Ctrl+B"
    sm_diag:      byte "Next Diagnostic"
    sm_sc_diag:   byte "F8"
    sm_gdef:      byte "Go to Definition"
    sm_sc_gdef:   byte "F12"
    sm_fref:      byte "Find References"
    sm_sc_fref:   byte "Shift+F12"
    sm_ren:       byte "Rename Symbol"
    sm_sc_ren:    byte "F2"
    sm_win:       byte "Window"
    sm_min:       byte "Minimize"
    sm_sc_min:    byte "Ctrl+M"
    sm_max:       byte "Maximize / Restore"
    sm_help:      byte "Help"
    sm_codehelp:  byte "Code Help"
    sm_sc_help:   byte "F1"

    str_pick_open_file: byte "Open File", 0
    str_pick_open_dir:  byte "Open Folder", 0
    str_pick_save_as:   byte "Save As", 0
    str_home_projects:  byte "/Home/Projects", 0
    str_home_root:      byte "/Home", 0
    str_untitled_name:  byte "untitled.txt", 0

    sys_css_start:
        incbin "user/lib/milotic/styles/system.css"
    sys_css_end:
    code_uiml_start:
        incbin "user/apps/code/view.uiml"
    code_uiml_end:
    code_prefs_uiml_start:
        incbin "user/apps/code/prefs.uiml"
    code_prefs_uiml_end:
    code_css_start:
        incbin "user/apps/code/style.css"
    code_css_end:

    emit unicode.rodata
    emit deflate.rodata
    emit codec.rodata
    emit png.rodata
    emit math.rodata
    emit color.rodata
    emit vector.rodata
    emit ui.rodata
    emit fpick.rodata
    emit klua.rodata
    emit mtypes.rodata
    emit msink.rodata
    emit muiml.rodata
    emit mcss.rodata
    emit mlay.rodata
    emit mprev.rodata
    emit mren.rodata
    emit milotic.rodata
    emit themes.rodata
    emit grammar.rodata
    emit intel.rodata
    emit plugins.rodata
    emit core.rodata
    emit cchrome.rodata
end

region bss, write, nobits, align=16
    rstate:          reserve u8[RuntimeState.SIZE]
    render_res:      reserve u8[core.RenderResources.SIZE]
    code_state:      reserve u8[core.State.SIZE]
    code_chrome:     reserve u8[cchrome.CodeChrome.SIZE]
    code_ui_tree:    reserve u8[mtypes.Tree.SIZE]
    code_ui_sheet:   reserve u8[mtypes.Stylesheet.SIZE]
    code_ui_nodes:   reserve u8[mtypes.Node.SIZE * cchrome.CODE_UI_NODES]
    code_ui_strings: reserve u8[cchrome.CODE_UI_STRINGS]
    code_ui_rules:   reserve u8[mtypes.CssRule.SIZE * cchrome.CODE_UI_RULES]
    code_ui_decls:   reserve u8[mtypes.StyleDecl.SIZE * cchrome.CODE_UI_DECLS]
    code_ui_tracks:  reserve u8[mtypes.GridTrack.SIZE * cchrome.CODE_UI_TRACKS]
    code_prefs:         reserve u8[cchrome.CodePrefs.SIZE]
    code_prefs_tree:    reserve u8[mtypes.Tree.SIZE]
    code_prefs_nodes:   reserve u8[mtypes.Node.SIZE * cchrome.CODE_PREFS_NODES]
    code_prefs_strings: reserve u8[cchrome.CODE_PREFS_STRINGS]
    all_texts:       reserve u8[core.MAX_TABS * core.TEXT_CAP]
    all_lines:       reserve u32[core.MAX_TABS * core.MAX_LINES]
    all_line_states: reserve u8[core.MAX_TABS * core.MAX_LINES]
    all_undos:       reserve u8[core.MAX_TABS * core.UNDO_CAP * core.UndoEntry.SIZE]
    theme_reg:       reserve u8[themes.ThemeRegistry.SIZE]
    gram_reg:        reserve u8[grammar.GrammarRegistry.SIZE]
    intel_idx:       reserve u8[intel.WorkspaceIndex.SIZE]
    intel_diags:     reserve u8[core.INTEL_DIAG_CAP * intel.Diagnostic.SIZE]
    intel_comps:     reserve u8[core.INTEL_COMP_CAP * intel.CompletionItem.SIZE]
    intel_locs:      reserve u8[core.INTEL_LOC_CAP * intel.LocationResult.SIZE]
    intel_edits:     reserve u8[INTEL_EDITS_CAP * intel.TextEdit.SIZE]
    intel_fmt_buf:   reserve u8[core.TEXT_CAP]
    intel_dir_q:     reserve u8[INTEL_DIR_Q_CAP * IntelDirItem.SIZE]
    plug_host:       reserve u8[plugins.PluginHost.SIZE]
    plug_ctx:        reserve u8[plugins.PluginContext.SIZE]
    json_toks:       reserve u8[JSON_TOK_CAP * json.JsonToken.SIZE]
    prefs_buf:       reserve u8[2048]
    font_svc:        reserve u8[font.Service.SIZE]
    font_cache:      reserve u8[FONT_CACHE_BYTES]
    vec_scratch:     reserve u8[VEC_SCRATCH_BYTES]
    open_req:        reserve u8[proto.OpenRequest.SIZE]
    ev_rx_buf:       reserve u8[ipc.CHAN_MAX_MSG_BYTES]
    rx_handle:       reserve u64[1]
    port_evs:        reserve u8[16 * ipc.PortEvent.SIZE]
    damage_rects:    reserve u8[proto.MAX_DAMAGE_RECTS * proto.DamageRect.SIZE]
    clip_buf:        reserve u8[1024]
    dir_list_buf:    reserve u8[3840]
    path_scratch:    reserve u8[256]
    build_ring_buf:  reserve u8[core.BUILD_RING_CAP]
    build_rx_buf:    reserve u8[2048]
    prefs_state:     reserve u8[core.PrefsState.SIZE]
    picker_state:    reserve u8[fpick.FilePickerState.SIZE]
    picker_path_buf: reserve u8[384]
    gm_builder:      reserve u8[gmenu.MenuBuilder.SIZE]
    gm_secs:         reserve u8[8 * proto.GlobalMenuSection.SIZE]
    gm_items:        reserve u8[64 * proto.GlobalMenuItem.SIZE]
    gm_strs:         reserve u8[2048]
    gm_out:          reserve u8[4096]
end

// ============================================================================
// Executable Code
// ============================================================================

region text, exec, align=16

    // init_assets() — maps optional Slot 4 (fonts.glyf) and Slot 5 (icons.vpk) via rt.map_ro_asset_vmo
    align 4
    init_assets:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, align 16
                addr @t0, render_res
                t1 = 0
                mem64[t0 + core.RenderResources.fonts] = t1
                mem64[t0 + core.RenderResources.icons_pack] = t1
                mem64[t0 + core.RenderResources.icons_len] = t1
                addr @t1, vec_scratch
                mem64[t0 + core.RenderResources.scratch] = t1
                movi @t1, VEC_SCRATCH_BYTES
                mem64[t0 + core.RenderResources.scratch_len] = t1

                movi @a0, proto.HANDLE_FONTS
                movi @a1, rt.MAGIC_GLYF
                a2 = 32
                a3 = 1
                invoke rt.map_ro_asset_vmo
                if r0 ~= 0 then
                    addr @t0, rstate
                    mem64[t0 + RuntimeState.fonts_va] = r0
                    mem64[t0 + RuntimeState.fonts_map_len] = r1
                    a2 := r1
                    a1 := r0
                    addr @a0, font_svc
                    addr @a3, font_cache
                    movi @a4, FONT_CACHE_BYTES
                    invoke font.init_trusted
                    if r0 == font.OK then
                        addr @t0, rstate
                        t1 = 1
                        mem32[t0 + RuntimeState.has_fonts] = t1:32
                        addr @t0, render_res
                        addr @t1, font_svc
                        mem64[t0 + core.RenderResources.fonts] = t1
                    end
                end

                movi @a0, proto.HANDLE_ICONS
                movi @a1, rt.MAGIC_VPK2
                a2 = 32
                a3 = 1
                invoke rt.map_ro_asset_vmo
                if r0 ~= 0 then
                    addr @t0, rstate
                    mem64[t0 + RuntimeState.icons_va] = r0
                    mem64[t0 + RuntimeState.icons_map_len] = r1
                    addr @t0, render_res
                    mem64[t0 + core.RenderResources.icons_pack] = r0
                    mem64[t0 + core.RenderResources.icons_len] = r1
                end
            end
            ret
        end

    // init_storage() — probes canonical Slot 8 (HANDLE_STORAGE_DIR ChannelEnd) and verifies with storage.get_volume_info
    align 4
    init_storage:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, locals(vol_info: u8[sproto.VolumeInfo.SIZE]), align 16
                a0 = sc.SYS_HANDLE_INSPECT
                movi @a1, HANDLE_STORAGE_DIR
                a2 = 0
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    goto .done
                end
                r0 &= 0xFFFF
                if r0 ~= typ.OBJ_CHANNEL_END then
                    goto .done
                end

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                addr_stack @a2, frame.vol_info
                invoke storage.get_volume_info
                if r0 ~= err.OK then
                    goto .done
                end

                addr @t0, rstate
                t1 = 1
                mem32[t0 + RuntimeState.has_storage] = t1:32
            .done:
            end
            ret
        end

    // init_shell_ctl() — probes Slot 7 (HANDLE_SHELL_CTL) for New Window spawning
    align 4
    init_shell_ctl:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1
            frame save abi.lr, align 16
                a0 = sc.SYS_HANDLE_INSPECT
                movi @a1, HANDLE_SHELL_CTL
                a2 = 0
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 == err.OK then
                    r0 &= 0xFFFF
                    if r0 == typ.OBJ_CHANNEL_END then
                        addr @t0, rstate
                        t1 = 1
                        mem32[t0 + RuntimeState.has_shell_ctl] = t1:32
                    end
                end
            end
            ret
        end

    // init_bundle() — probes Slot 6 (HANDLE_BUNDLE: GFS dir ChannelEnd OR initrd GRD1 VmObj)
    align 4
    init_bundle:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1
            frame save abi.lr, align 16
                a0 = sc.SYS_HANDLE_INSPECT
                movi @a1, proto.HANDLE_BUNDLE
                a2 = 0
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    goto .done
                end
                r0 &= 0xFFFF
                if r0 == typ.OBJ_CHANNEL_END then
                    addr @t0, rstate
                    t1 = 1
                    mem32[t0 + RuntimeState.bundle_kind] = t1:32
                elseif r0 == typ.OBJ_VMOBJ then
                    movi @a0, proto.HANDLE_BUNDLE
                    movi @a1, st.GRD1_MAGIC
                    a2 = 32
                    a3 = 1
                    invoke rt.map_ro_asset_vmo
                    if r0 ~= 0 then
                        addr @t0, rstate
                        t1 = 2
                        mem32[t0 + RuntimeState.bundle_kind] = t1:32
                        mem64[t0 + RuntimeState.bundle_va] = r0
                        mem64[t0 + RuntimeState.bundle_len] = r1
                    end
                end
            .done:
            end
            ret
        end

    // plugin_dispatch_trampoline(vm_ptr, nat_id, nargs) -> nret
    align 4
    plugin_dispatch_trampoline:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3
            a3 := a2
            a2 := a1
            a1 := a0
            addr @a0, plug_host
            tail_invoke plugins.handle_native
        end

    // load_gfs_subdir_assets(arg0=chan_h, arg1=subdir_ptr, arg2=subdir_len, arg3=kind)
    // Opens `subdir` inside GFS ChannelEnd `chan_h`, maps every regular file (<= 256 KiB), and dispatches to core.dispatch_asset_blob.
    align 4
    load_gfs_subdir_assets:
        do
            let ch_h @ abi.s0, kind @ abi.s1, dir_id @ abi.s2, page_len @ abi.s3, off @ abi.s4, rec_sz @ abi.s5
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, abi.s5, locals(sub_p: u64, sub_l: u64, vmo_h: u64, map_va: u64, map_len: u64, fsize: u64, info: u8[sproto.ObjectInfo.SIZE], cursor: u8[sproto.DirectoryCursor.SIZE], blob: u8[core.AssetBlob.SIZE]), align 16
                ch_h := a0
                mem64[stack + frame.sub_p] = a1
                mem64[stack + frame.sub_l] = a2
                kind := a3

                a0 := ch_h
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                a3 = mem64[stack + frame.sub_p]
                a4 = mem64[stack + frame.sub_l]
                addr_stack @a5, frame.info
                invoke storage.open_path
                if r0 ~= err.OK then
                    goto .done
                end
                addr_stack @t0, frame.info
                t1 = mem16[t0 + sproto.ObjectInfo.kind]
                if t1 ~= sproto.OBJECT_KIND_DIRECTORY then
                    goto .done
                end
                dir_id = mem64[t0 + sproto.ObjectInfo.object_id]

                addr_stack @t0, frame.cursor
                t1 = 0
                mem64[t0 + sproto.DirectoryCursor.primary] = t1
                mem64[t0 + sproto.DirectoryCursor.secondary] = t1

            .page_loop:
                a0 := ch_h
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 := dir_id
                addr_stack @a3, frame.cursor
                addr @a4, dir_list_buf
                movi @a5, 3824
                invoke storage.list_directory
                if r1 ~= err.OK then
                    goto .done
                end
                page_len := r0
                if page_len == 0 then
                    goto .done
                end

                off = 0
            .entry_loop:
                t0 := off
                t0 += sproto.DirectoryListEntry.SIZE
                if t0 >u page_len then
                    goto .next_page
                end
                addr @t0, dir_list_buf
                t0 += off
                a3:32 = mem32[t0 + sproto.DirectoryListEntry.inline_name_bytes]
                rec_sz := a3
                rec_sz += 7
                movi @t1, ~7
                rec_sz &= t1
                rec_sz += sproto.DirectoryListEntry.SIZE
                t1 := off
                t1 += rec_sz
                if t1 >u page_len then
                    goto .next_page
                end

                t1 = mem16[t0 + sproto.DirectoryListEntry.kind]
                if t1 == sproto.OBJECT_KIND_FILE then
                    if a3 ~= 0 then
                        a2 = mem64[t0 + sproto.DirectoryListEntry.object_id]
                        a0 := ch_h
                        addr @a1, rstate
                        a1 += RuntimeState.fs_port_h
                        addr_stack @a3, frame.info
                        invoke storage.get_object_info
                        if r0 == err.OK then
                            addr_stack @t0, frame.info
                            t1 = mem64[t0 + sproto.ObjectInfo.size_bytes]
                            if t1 ~= 0 then
                                movi @a4, ASSET_MAX_BYTES
                                if t1 <=u a4 then
                                    mem64[stack + frame.fsize] = t1
                                    t1 = 0
                                    mem64[stack + frame.vmo_h] = t1
                                    mem64[stack + frame.map_va] = t1
                                    mem64[stack + frame.map_len] = t1

                                    a2 = mem64[t0 + sproto.ObjectInfo.object_id]
                                    a0 := ch_h
                                    addr @a1, rstate
                                    a1 += RuntimeState.fs_port_h
                                    addr_stack @a3, frame.vmo_h
                                    invoke storage.map_file_as_memory
                                    if r0 == err.OK then
                                        t1 = mem64[stack + frame.fsize]
                                        t1 += 4095
                                        movi @t0, typ.PAGE_MASK
                                        t1 &= t0
                                        mem64[stack + frame.map_len] = t1

                                        movi @a0, proto.HANDLE_SELF_SPACE
                                        a1 = 0
                                        a2 = mem64[stack + frame.vmo_h]
                                        a3 = 0
                                        a4 := t1
                                        a5 = mm.VM_PROT_READ
                                        invoke usys.u_sys_vm_map
                                        if r1 == err.OK then
                                            mem64[stack + frame.map_va] = r0
                                            // Build AssetBlob pointing into dir_list_buf inline name + mapped VMO
                                            addr @t0, dir_list_buf
                                            t0 += off
                                            t1:32 = mem32[t0 + sproto.DirectoryListEntry.inline_name_bytes]
                                            t0 += sproto.DirectoryListEntry.SIZE

                                            addr_stack @a1, frame.blob
                                            mem32[a1 + core.AssetBlob.kind] = kind:32
                                            mem32[a1 + core.AssetBlob.name_len] = t1:32
                                            mem64[a1 + core.AssetBlob.name_ptr] = t0
                                            mem64[a1 + core.AssetBlob.data_ptr] = r0
                                            t1 = mem64[stack + frame.fsize]
                                            mem64[a1 + core.AssetBlob.data_len] = t1

                                            addr @a0, code_state
                                            addr @a2, plug_ctx
                                            invoke core.dispatch_asset_blob
                                        end
                                    end

                                    a0 = mem64[stack + frame.vmo_h]
                                    a1 = mem64[stack + frame.map_va]
                                    a2 = mem64[stack + frame.map_len]
                                    invoke rt.free_vmo
                                end
                            end
                        end
                    end
                end

                off += rec_sz
                goto .entry_loop

            .next_page:
                addr_stack @t0, frame.cursor
                t1 = mem64[t0 + sproto.DirectoryCursor.primary]
                a0 = mem64[t0 + sproto.DirectoryCursor.secondary]
                t1 |= a0
                if t1 ~= 0 then
                    goto .page_loop
                end
            .done:
            end
            ret
        end

    // load_user_settings() — loads /Settings/Code/settings.toml if present
    align 4
    load_user_settings:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, locals(vmo_h: u64, map_va: u64, map_len: u64, fsize: u64, info: u8[sproto.ObjectInfo.SIZE]), align 16
                t0 = 0
                mem64[stack + frame.vmo_h] = t0
                mem64[stack + frame.map_va] = t0
                mem64[stack + frame.map_len] = t0

                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    goto .done
                end

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                addr @a3, str_cfg_settings
                a4 = 27
                addr_stack @a5, frame.info
                invoke storage.open_path
                if r0 ~= err.OK then
                    goto .done
                end

                addr_stack @t0, frame.info
                t1 = mem16[t0 + sproto.ObjectInfo.kind]
                if t1 ~= sproto.OBJECT_KIND_FILE then
                    goto .done
                end
                t1 = mem64[t0 + sproto.ObjectInfo.size_bytes]
                if t1 == 0 then
                    goto .done
                end
                movi @a4, 16384
                if t1 >u a4 then
                    goto .done
                end
                mem64[stack + frame.fsize] = t1

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = mem64[t0 + sproto.ObjectInfo.object_id]
                addr_stack @a3, frame.vmo_h
                invoke storage.map_file_as_memory
                if r0 ~= err.OK then
                    goto .done
                end

                t1 = mem64[stack + frame.fsize]
                t1 += 4095
                movi @t0, typ.PAGE_MASK
                t1 &= t0
                mem64[stack + frame.map_len] = t1

                movi @a0, proto.HANDLE_SELF_SPACE
                a1 = 0
                a2 = mem64[stack + frame.vmo_h]
                a3 = 0
                a4 := t1
                a5 = mm.VM_PROT_READ
                invoke usys.u_sys_vm_map
                if r1 == err.OK then
                    mem64[stack + frame.map_va] = r0
                    a1 := r0
                    addr @a0, code_state
                    a2 = mem64[stack + frame.fsize]
                    invoke core.parse_settings_toml
                end
            .done:
                a0 = mem64[stack + frame.vmo_h]
                a1 = mem64[stack + frame.map_va]
                a2 = mem64[stack + frame.map_len]
                invoke rt.free_vmo
            end
            ret
        end

    // save_user_settings() — ensures /Settings/Code exists and atomically writes /Settings/Code/settings.toml
    align 4
    save_user_settings:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, locals(info: u8[sproto.ObjectInfo.SIZE], new_id: u64), align 16
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    goto .done
                end

                // Ensure /Settings/Code directory exists
                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                addr @a3, str_cfg_code
                a4 = 13
                addr_stack @a5, frame.info
                invoke storage.open_path
                if r0 ~= err.OK then
                    movi @a0, HANDLE_STORAGE_DIR
                    addr @a1, rstate
                    a1 += RuntimeState.fs_port_h
                    a2 = 0
                    addr @a3, str_settings_dir
                    a4 = 8
                    addr_stack @a5, frame.info
                    invoke storage.open_path
                    if r0 == err.OK then
                        addr_stack @t0, frame.info
                        a2 = mem64[t0 + sproto.ObjectInfo.object_id]
                        movi @a0, HANDLE_STORAGE_DIR
                        addr @a1, rstate
                        a1 += RuntimeState.fs_port_h
                        a3 = sproto.OBJECT_KIND_DIRECTORY
                        addr @a4, str_code_sub
                        a5 = 4
                        invoke storage.create_object
                    end
                end

                addr @a0, code_state
                addr @a1, prefs_buf
                a2 = 2047
                invoke core.format_settings_toml
                if r0 ~= 0 then
                    a5 := r0
                    movi @a0, HANDLE_STORAGE_DIR
                    addr @a1, rstate
                    a1 += RuntimeState.fs_port_h
                    addr @a2, str_cfg_settings
                    a3 = 27
                    addr @a4, prefs_buf
                    invoke storage.write_path_atomic
                end
            .done:
            end
            ret
        end

    // init_themes_grammars_plugins() — loads bundled + user TOML themes, Ruby/TextMate grammars & Kahlua Lua plugins
    align 4
    init_themes_grammars_plugins:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, align 16
                // Wire TextMate JSON token scratch into plug_ctx
                addr @t0, plug_ctx
                addr @t1, json_toks
                mem64[t0 + plugins.PluginContext.json_scratch] = t1
                movi @t1, JSON_TOK_CAP
                mem32[t0 + plugins.PluginContext.json_cap] = t1:32

                // 1. Seed compiled-in fallback themes & Plain Text grammar
                addr @a0, theme_reg
                invoke themes.init_registry
                addr @a0, gram_reg
                invoke grammar.init_registry

                // 2. Bind registries to code_state before loading assets
                addr @a0, code_state
                addr @a1, theme_reg
                addr @a2, gram_reg
                addr @a3, plug_host
                addr @a4, all_line_states
                invoke core.bind_registries

                // 3. Load bundled themes & grammars from Slot 6 (GFS dir or GRD1)
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.bundle_kind]
                if t1:32 == 1 then
                    movi @a0, proto.HANDLE_BUNDLE
                    addr @a1, str_themes_dir
                    a2 = 6
                    a3 = 0
                    invoke load_gfs_subdir_assets

                    movi @a0, proto.HANDLE_BUNDLE
                    addr @a1, str_grammars_dir
                    a2 = 8
                    a3 = 1
                    invoke load_gfs_subdir_assets
                elseif t1:32 == 2 then
                    addr @a0, code_state
                    a1 = mem64[t0 + RuntimeState.bundle_va]
                    a2 = mem64[t0 + RuntimeState.bundle_len]
                    a3 = 0
                    addr @a4, plug_ctx
                    invoke core.load_grd1_assets

                    addr @t0, rstate
                    addr @a0, code_state
                    a1 = mem64[t0 + RuntimeState.bundle_va]
                    a2 = mem64[t0 + RuntimeState.bundle_len]
                    a3 = 1
                    addr @a4, plug_ctx
                    invoke core.load_grd1_assets
                end

                // 4. Load user custom themes & grammars from /Settings/Code/{themes,grammars}
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 ~= 0 then
                    movi @a0, HANDLE_STORAGE_DIR
                    addr @a1, str_cfg_themes
                    a2 = 20
                    a3 = 0
                    invoke load_gfs_subdir_assets

                    movi @a0, HANDLE_STORAGE_DIR
                    addr @a1, str_cfg_grammars
                    a2 = 22
                    a3 = 1
                    invoke load_gfs_subdir_assets
                end

                // 5. Restore persisted theme & preferences from /Settings/Code/settings.toml
                invoke load_user_settings

                // 6. Allocate dedicated 512 KiB RW VmObj heap for Kahlua Lua 5.5 plugin VM
                a0 = sc.SYS_VMOBJ_CREATE
                movi @a1, proto.HANDLE_SELF_JOB
                movi @a2, PLUGIN_HEAP_BYTES
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 == err.OK then
                    addr @t0, rstate
                    mem64[t0 + RuntimeState.plug_heap_vmo] = r0

                    a2 := r0
                    movi @a0, proto.HANDLE_SELF_SPACE
                    a1 = 0
                    a3 = 0
                    movi @a4, PLUGIN_HEAP_BYTES
                    a5 = mm.VM_PROT_READ | mm.VM_PROT_WRITE
                    invoke usys.u_sys_vm_map
                    if r1 == err.OK then
                        addr @t0, rstate
                        mem64[t0 + RuntimeState.plug_heap_va] = r0
                        invoke reload_plugins
                    end
                end
            end
            ret
        end

    // reload_plugins() — (re-)initializes Kahlua VM on dedicated heap and loads bundled + /Settings/Code/plugins/*.lua
    align 4
    reload_plugins:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, align 16
                addr @t0, rstate
                a1 = mem64[t0 + RuntimeState.plug_heap_va]
                if a1 == 0 then
                    goto .done
                end

                addr @a0, plug_host
                movi @a2, PLUGIN_HEAP_BYTES
                addr @a3, plugin_dispatch_trampoline
                invoke plugins.init_host
                if r0 == 0 then
                    goto .done
                end

                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.bundle_kind]
                if t1:32 == 1 then
                    movi @a0, proto.HANDLE_BUNDLE
                    addr @a1, str_plugins_dir
                    a2 = 7
                    a3 = 2
                    invoke load_gfs_subdir_assets
                elseif t1:32 == 2 then
                    addr @a0, code_state
                    a1 = mem64[t0 + RuntimeState.bundle_va]
                    a2 = mem64[t0 + RuntimeState.bundle_len]
                    a3 = 2
                    addr @a4, plug_ctx
                    invoke core.load_grd1_assets
                end

                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 ~= 0 then
                    movi @a0, HANDLE_STORAGE_DIR
                    addr @a1, str_cfg_plugins
                    a2 = 21
                    a3 = 2
                    invoke load_gfs_subdir_assets
                end
            .done:
            end
            ret
        end

    // run_plugin_command(cmd_idx)
    align 4
    run_plugin_command:
        do
            let cidx @ abi.s0
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0
            frame save abi.lr, abi.s0, align 16
                cidx:32 := a0:32
                addr @a0, code_state
                addr @a1, plug_ctx
                invoke core.fill_plugin_context

                addr @a0, plug_host
                addr @a1, plug_ctx
                a2:32 := cidx:32
                invoke plugins.run_command
                if r0:32 ~= klua.KAHLUA_ERR_OK then
                    addr @a0, code_state
                    addr @a1, str_plug_err
                    a2 = STR_PLUG_ERR_LEN
                    invoke core.set_status
                end
                addr @a0, code_state
                addr @a1, plug_host
                invoke core.sync_plugin_effects
                if r0 ~= 0 then
                    invoke save_user_settings
                end
            end
            ret
        end

    // emit_plugin_event(ev_kind)
    align 4
    emit_plugin_event:
        do
            let evk @ abi.s0
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0
            frame save abi.lr, abi.s0, align 16
                evk:32 := a0:32
                addr @a0, code_state
                addr @a1, plug_ctx
                invoke core.fill_plugin_context

                addr @a0, plug_host
                addr @a1, plug_ctx
                a2:32 := evk:32
                invoke plugins.emit_event

                addr @a0, code_state
                addr @a1, plug_host
                invoke core.sync_plugin_effects
                if r0 ~= 0 then
                    invoke save_user_settings
                end
            end
            ret
        end

    // spawn_new_window() — launches a fresh isolated Code.app window with --new-window (no project, no file)
    align 4
    spawn_new_window:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4
            let t0 @ abi.t0, t1 @ abi.t1
            frame save abi.lr, align 16
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_shell_ctl]
                if t1:32 ~= 0 then
                    movi @a0, HANDLE_SHELL_CTL
                    addr @a1, str_code_app
                    a2 = 22
                    addr @a3, str_new_win_arg
                    a4 = 12
                    invoke window.send_launch_app_args
                end
            end
            ret
        end

    // init_intel() — allocates 2 MiB RW VmObj for WorkspaceIndex arena and binds to code_state
    align 4
    init_intel:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0
            frame save abi.lr, align 16
                a0 = sc.SYS_VMOBJ_CREATE
                movi @a1, proto.HANDLE_SELF_JOB
                movi @a2, INTEL_ARENA_BYTES
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 == err.OK then
                    addr @t0, rstate
                    mem64[t0 + RuntimeState.intel_arena_vmo] = r0
                    a2 := r0
                    movi @a0, proto.HANDLE_SELF_SPACE
                    a1 = 0
                    a3 = 0
                    movi @a4, INTEL_ARENA_BYTES
                    a5 = mm.VM_PROT_READ | mm.VM_PROT_WRITE
                    invoke usys.u_sys_vm_map
                    if r1 == err.OK then
                        addr @t0, rstate
                        mem64[t0 + RuntimeState.intel_arena_va] = r0
                        a1 := r0
                        addr @a0, intel_idx
                        movi @a2, INTEL_ARENA_BYTES
                        invoke intel.init_index
                    end
                end
                addr @a0, code_state
                addr @a1, intel_idx
                addr @a2, intel_diags
                addr @a3, intel_comps
                addr @a4, intel_locs
                invoke core.bind_intel
            end
            ret
        end

    // intel_refresh_active() — re-indexes active tab + runs built-in & Lua plugin linters
    align 4
    intel_refresh_active:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0
            frame save abi.lr, align 16
                addr @a0, code_state
                addr @a1, json_toks
                movi @a2, JSON_TOK_CAP
                invoke core.intel_reindex_and_lint

                addr @a0, code_state
                addr @a1, plug_ctx
                invoke core.fill_plugin_context

                addr @a0, plug_host
                addr @a1, plug_ctx
                a2 = plugins.PROV_LINTER
                invoke plugins.run_intel_providers
                if r0 ~= 0 then
                    addr @a0, code_state
                    invoke core.intel_recount_diags
                end
            end
            ret
        end

    // intel_index_gfs_dir(arg0=dir_id, arg1=prefix_ptr, arg2=prefix_len) — iterative BFS project indexer (depth <= 6)
    align 4
    intel_index_gfs_dir:
        do
            let dir_id @ abi.s0, pfx_p @ abi.s1, pfx_l @ abi.s2, page_len @ abi.s3, off @ abi.s4, rec_sz @ abi.s5
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, abi.s5, locals(q_head: u64, q_tail: u64, cur_depth: u64, vmo_h: u64, map_va: u64, map_len: u64, fsize: u64, lang_id: u64, plen: u64, info: u8[sproto.ObjectInfo.SIZE], cursor: u8[sproto.DirectoryCursor.SIZE], iin: u8[intel.IndexDocInput.SIZE]), align 16
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    goto .done
                end

                // Seed BFS queue[0] with root (dir_id, depth=0, prefix)
                addr @t0, intel_dir_q
                mem64[t0 + IntelDirItem.dir_id] = a0
                t1 = 0
                mem32[t0 + IntelDirItem.depth] = t1:32
                if a2 >u 255 then
                    a2 = 255
                end
                mem32[t0 + IntelDirItem.path_len] = a2:32
                t0 += IntelDirItem.path
                a3 = 0
                while a3 <u a2 do
                    t1 = mem8[a1 + a3]
                    mem8[t0 + a3] = t1
                    a3 += 1
                end
                t1 = 0
                mem64[stack + frame.q_head] = t1
                t1 = 1
                mem64[stack + frame.q_tail] = t1

            .bfs_loop:
                a0 = mem64[stack + frame.q_head]
                a1 = mem64[stack + frame.q_tail]
                if a0 >=u a1 then
                    goto .done
                end
                t0 := a0
                t0 += 1
                mem64[stack + frame.q_head] = t0

                // Entry ptr = &intel_dir_q[q_head]
                t1 = IntelDirItem.SIZE
                a0 *= t1
                addr @t0, intel_dir_q
                t0 += a0
                dir_id = mem64[t0 + IntelDirItem.dir_id]
                a2:32 = mem32[t0 + IntelDirItem.depth]
                mem64[stack + frame.cur_depth] = a2
                pfx_l:32 = mem32[t0 + IntelDirItem.path_len]
                pfx_p := t0
                pfx_p += IntelDirItem.path

                addr_stack @t0, frame.cursor
                t1 = 0
                mem64[t0 + sproto.DirectoryCursor.primary] = t1
                mem64[t0 + sproto.DirectoryCursor.secondary] = t1

            .page_loop:
                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 := dir_id
                addr_stack @a3, frame.cursor
                addr @a4, dir_list_buf
                movi @a5, 3824
                invoke storage.list_directory
                if r1 ~= err.OK then
                    goto .bfs_loop
                end
                page_len := r0
                if page_len == 0 then
                    goto .bfs_loop
                end

                off = 0
            .entry_loop:
                t0 := off
                t0 += sproto.DirectoryListEntry.SIZE
                if t0 >u page_len then
                    goto .next_page
                end
                addr @t0, dir_list_buf
                t0 += off
                a3:32 = mem32[t0 + sproto.DirectoryListEntry.inline_name_bytes]
                rec_sz := a3
                rec_sz += 7
                movi @t1, ~7
                rec_sz &= t1
                rec_sz += sproto.DirectoryListEntry.SIZE
                t1 := off
                t1 += rec_sz
                if t1 >u page_len then
                    goto .next_page
                end

                t1 = mem16[t0 + sproto.DirectoryListEntry.kind]
                if t1 == sproto.OBJECT_KIND_DIRECTORY then
                    if a3 ~= 0 then
                        // Enqueue non-hidden subdirectories up to depth 5
                        a2 = mem8[t0 + sproto.DirectoryListEntry.SIZE]
                        if a2 ~= '.' then
                            a1 = mem64[stack + frame.cur_depth]
                            if a1 <u 5 then
                                a2 = mem64[stack + frame.q_tail]
                                if a2 <u INTEL_DIR_Q_CAP then
                                    a4 := a2
                                    a4 += 1
                                    mem64[stack + frame.q_tail] = a4

                                    t1 = IntelDirItem.SIZE
                                    a2 *= t1
                                    addr @a4, intel_dir_q
                                    a4 += a2
                                    t1 = mem64[t0 + sproto.DirectoryListEntry.object_id]
                                    mem64[a4 + IntelDirItem.dir_id] = t1
                                    a1 += 1
                                    mem32[a4 + IntelDirItem.depth] = a1:32

                                    a4 += IntelDirItem.path
                                    a5 = 0
                                    if pfx_l ~= 0 then
                                        a1 = 0
                                        while a1 <u pfx_l do
                                            if a5 >=u 254 then
                                                break
                                            end
                                            t1 = mem8[pfx_p + a1]
                                            mem8[a4 + a5] = t1
                                            a1 += 1
                                            a5 += 1
                                        end
                                        if a5 <u 255 then
                                            t1 = '/'
                                            mem8[a4 + a5] = t1
                                            a5 += 1
                                        end
                                    end
                                    a2 := t0
                                    a2 += sproto.DirectoryListEntry.SIZE
                                    a1 = 0
                                    while a1 <u a3 do
                                        if a5 >=u 255 then
                                            break
                                        end
                                        t1 = mem8[a2 + a1]
                                        mem8[a4 + a5] = t1
                                        a1 += 1
                                        a5 += 1
                                    end
                                    a4 -= IntelDirItem.path
                                    mem32[a4 + IntelDirItem.path_len] = a5:32
                                end
                            end
                        end
                    end
                elseif t1 == sproto.OBJECT_KIND_FILE then
                    if a3 ~= 0 then
                        // Only index recognized code/text languages (skips .exe, .png, .glyf, etc.)
                        a1 := t0
                        a1 += sproto.DirectoryListEntry.SIZE
                        a2 := a3
                        addr @a0, gram_reg
                        invoke grammar.detect_for_filename
                        if r0 ~= 0 then
                            mem64[stack + frame.lang_id] = r0

                            // Build full relative path into path_scratch
                            addr @t0, dir_list_buf
                            t0 += off
                            a3:32 = mem32[t0 + sproto.DirectoryListEntry.inline_name_bytes]
                            addr @a4, path_scratch
                            a5 = 0
                            if pfx_l ~= 0 then
                                a1 = 0
                                while a1 <u pfx_l do
                                    if a5 >=u 254 then
                                        break
                                    end
                                    t1 = mem8[pfx_p + a1]
                                    mem8[a4 + a5] = t1
                                    a1 += 1
                                    a5 += 1
                                end
                                if a5 <u 255 then
                                    t1 = '/'
                                    mem8[a4 + a5] = t1
                                    a5 += 1
                                end
                            end
                            a2 := t0
                            a2 += sproto.DirectoryListEntry.SIZE
                            a1 = 0
                            while a1 <u a3 do
                                if a5 >=u 255 then
                                    break
                                end
                                t1 = mem8[a2 + a1]
                                mem8[a4 + a5] = t1
                                a1 += 1
                                a5 += 1
                            end
                            mem64[stack + frame.plen] = a5

                            a2 = mem64[t0 + sproto.DirectoryListEntry.object_id]
                            movi @a0, HANDLE_STORAGE_DIR
                            addr @a1, rstate
                            a1 += RuntimeState.fs_port_h
                            addr_stack @a3, frame.info
                            invoke storage.get_object_info
                            if r0 == err.OK then
                                addr_stack @t0, frame.info
                                t1 = mem64[t0 + sproto.ObjectInfo.size_bytes]
                                if t1 ~= 0 then
                                    movi @a4, 131072
                                    if t1 <=u a4 then
                                        mem64[stack + frame.fsize] = t1
                                        t1 = 0
                                        mem64[stack + frame.vmo_h] = t1
                                        mem64[stack + frame.map_va] = t1
                                        mem64[stack + frame.map_len] = t1

                                        a2 = mem64[t0 + sproto.ObjectInfo.object_id]
                                        movi @a0, HANDLE_STORAGE_DIR
                                        addr @a1, rstate
                                        a1 += RuntimeState.fs_port_h
                                        addr_stack @a3, frame.vmo_h
                                        invoke storage.map_file_as_memory
                                        if r0 == err.OK then
                                            t1 = mem64[stack + frame.fsize]
                                            t1 += 4095
                                            movi @t0, typ.PAGE_MASK
                                            t1 &= t0
                                            mem64[stack + frame.map_len] = t1

                                            movi @a0, proto.HANDLE_SELF_SPACE
                                            a1 = 0
                                            a2 = mem64[stack + frame.vmo_h]
                                            a3 = 0
                                            a4 := t1
                                            a5 = mm.VM_PROT_READ
                                            invoke usys.u_sys_vm_map
                                            if r1 == err.OK then
                                                mem64[stack + frame.map_va] = r0
                                                addr_stack @a2, frame.iin
                                                addr @t0, path_scratch
                                                mem64[a2 + intel.IndexDocInput.path_ptr] = t0
                                                t1 = mem64[stack + frame.plen]
                                                mem32[a2 + intel.IndexDocInput.path_len] = t1:32
                                                t1 = mem64[stack + frame.lang_id]
                                                mem32[a2 + intel.IndexDocInput.lang_id] = t1:32
                                                mem64[a2 + intel.IndexDocInput.text_ptr] = r0
                                                t1 = mem64[stack + frame.fsize]
                                                mem32[a2 + intel.IndexDocInput.text_len] = t1:32
                                                t1 = 0
                                                mem32[a2 + intel.IndexDocInput._pad] = t1:32

                                                addr @a0, intel_idx
                                                addr @a1, gram_reg
                                                invoke intel.index_document
                                            end
                                        end
                                        a0 = mem64[stack + frame.vmo_h]
                                        a1 = mem64[stack + frame.map_va]
                                        a2 = mem64[stack + frame.map_len]
                                        invoke rt.free_vmo
                                    end
                                end
                            end
                        end
                    end
                end

                off += rec_sz
                goto .entry_loop

            .next_page:
                addr_stack @t0, frame.cursor
                t1 = mem64[t0 + sproto.DirectoryCursor.primary]
                a0 = mem64[t0 + sproto.DirectoryCursor.secondary]
                t1 |= a0
                if t1 ~= 0 then
                    goto .page_loop
                end
                goto .bfs_loop
            .done:
            end
            ret
        end

    // intel_do_complete() — runs native + Lua plugin completers and opens POP_COMPLETE
    align 4
    intel_do_complete:
        do
            let now_ns @ abi.s0
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0
            frame save abi.lr, abi.s0, align 16
                invoke usys.u_clock_monotonic
                now_ns := r0

                addr @a0, code_state
                a1 := now_ns
                invoke core.intel_run_complete

                addr @a0, code_state
                addr @a1, plug_ctx
                invoke core.fill_plugin_context

                addr @a0, plug_host
                addr @a1, plug_ctx
                a2 = plugins.PROV_COMPLETER
                invoke plugins.run_intel_providers

                addr @a0, code_state
                a1 := now_ns
                invoke core.intel_finish_complete
            end
            ret
        end

    // intel_do_format() — tries Lua plugin formatter first, falls back to built-in structural formatter
    align 4
    intel_do_format:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1
            frame save abi.lr, align 16
                addr @a0, code_state
                addr @a1, plug_ctx
                invoke core.fill_plugin_context

                addr @a0, plug_host
                addr @a1, plug_ctx
                a2 = plugins.PROV_FORMATTER
                invoke plugins.run_intel_providers

                addr @t0, plug_host
                t1 = mem8[t0 + plugins.PluginHost.buf_changed]
                if t1 ~= 0 then
                    addr @a0, code_state
                    addr @a1, plug_host
                    invoke core.sync_plugin_effects
                    goto .done
                end

                addr @a0, code_state
                addr @a1, intel_fmt_buf
                movi @a2, core.TEXT_CAP
                addr @a3, json_toks
                movi @a4, JSON_TOK_CAP
                invoke core.intel_format_active
            .done:
            end
            ret
        end

    // intel_do_rename() — token-accurate Rename Symbol across all open tabs + indexed GFS workspace files
    align 4
    intel_do_rename:
        do
            let tot_ed @ abi.s0, tot_fl @ abi.s1, doc_i @ abi.s2, dcnt @ abi.s3, docs_p @ abi.s4, str_p @ abi.s5
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, abi.s5, locals(old_p: u64, old_l: u32, new_l: u32, new_p: u64, d_path_p: u64, d_path_l: u64, d_lang: u64, vmo_h: u64, map_va: u64, map_len: u64, fsize: u64, info: u8[sproto.ObjectInfo.SIZE], rin: u8[intel.RenameInput.SIZE], aspec: u8[intel.ApplyEditsSpec.SIZE], iin: u8[intel.IndexDocInput.SIZE]), align 16
                // 1. Rename across all open tabs atomically
                addr @a0, code_state
                addr @a1, intel_edits
                movi @a2, INTEL_EDITS_CAP
                addr @a3, intel_fmt_buf
                movi @a4, core.TEXT_CAP
                invoke core.intel_rename_open_tabs
                tot_ed := r0
                tot_fl := r1

                // 2. Rename across indexed non-open GFS workspace files
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    goto .report
                end

                addr @a0, code_state
                addr_stack @a1, frame.old_l
                invoke core.intel_get_rename_old
                mem64[stack + frame.old_p] = r0

                addr @a0, code_state
                addr_stack @a1, frame.new_l
                invoke core.get_path_bar
                mem64[stack + frame.new_p] = r0

                addr @t0, intel_idx
                dcnt:32 = mem32[t0 + intel.WorkspaceIndex.doc_count]
                docs_p = mem64[t0 + intel.WorkspaceIndex.docs]
                str_p = mem64[t0 + intel.WorkspaceIndex.doc_pool]
                if docs_p == 0 then
                    goto .report
                end
                if str_p == 0 then
                    goto .report
                end

                doc_i = 0
            .doc_loop:
                if doc_i >=u dcnt then
                    goto .report
                end
                // d = &docs[doc_i] (sizeof(DocEntry) == 20)
                t0 := doc_i
                t1 = 20
                t0 *= t1
                t0 += docs_p
                t1 = mem8[t0 + intel.DocEntry.active]
                if t1 == 0 then
                    goto .next_doc
                end
                a1:32 = mem32[t0 + intel.DocEntry.path_off]
                a1 += str_p
                a2 = mem16[t0 + intel.DocEntry.path_len]
                a3 = mem16[t0 + intel.DocEntry.lang_id]
                if a2 == 0 then
                    goto .next_doc
                end
                mem64[stack + frame.d_path_p] = a1
                mem64[stack + frame.d_path_l] = a2
                mem64[stack + frame.d_lang] = a3

                // Skip files already open in tabs (already refactored atomically above!)
                addr @a0, code_state
                invoke core.intel_is_path_open_in_tab
                if r0 ~= 0 then
                    goto .next_doc
                end

                t0 = 0
                mem64[stack + frame.vmo_h] = t0
                mem64[stack + frame.map_va] = t0
                mem64[stack + frame.map_len] = t0

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                a3 = mem64[stack + frame.d_path_p]
                a4 = mem64[stack + frame.d_path_l]
                addr_stack @a5, frame.info
                invoke storage.open_path
                if r0 ~= err.OK then
                    goto .next_doc
                end
                addr_stack @t0, frame.info
                t1 = mem16[t0 + sproto.ObjectInfo.kind]
                if t1 ~= sproto.OBJECT_KIND_FILE then
                    goto .next_doc
                end
                t1 = mem64[t0 + sproto.ObjectInfo.size_bytes]
                if t1 == 0 then
                    goto .next_doc
                end
                movi @a4, core.TEXT_CAP - 1
                if t1 >u a4 then
                    goto .next_doc
                end
                mem64[stack + frame.fsize] = t1

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = mem64[t0 + sproto.ObjectInfo.object_id]
                addr_stack @a3, frame.vmo_h
                invoke storage.map_file_as_memory
                if r0 ~= err.OK then
                    goto .doc_cleanup
                end

                t1 = mem64[stack + frame.fsize]
                t1 += 4095
                movi @t0, typ.PAGE_MASK
                t1 &= t0
                mem64[stack + frame.map_len] = t1

                movi @a0, proto.HANDLE_SELF_SPACE
                a1 = 0
                a2 = mem64[stack + frame.vmo_h]
                a3 = 0
                a4 := t1
                a5 = mm.VM_PROT_READ
                invoke usys.u_sys_vm_map
                if r1 ~= err.OK then
                    goto .doc_cleanup
                end
                mem64[stack + frame.map_va] = r0

                addr_stack @a1, frame.rin
                t0 = mem64[stack + frame.d_lang]
                mem32[a1 + intel.RenameInput.lang_id] = t0:32
                t0 = mem64[stack + frame.fsize]
                mem32[a1 + intel.RenameInput.text_len] = t0:32
                mem64[a1 + intel.RenameInput.text_ptr] = r0
                t0 = mem64[stack + frame.old_p]
                mem64[a1 + intel.RenameInput.old_ptr] = t0
                t0:32 = mem32[stack + frame.old_l]
                mem32[a1 + intel.RenameInput.old_len] = t0:32
                t0:32 = mem32[stack + frame.new_l]
                mem32[a1 + intel.RenameInput.new_len] = t0:32
                t0 = mem64[stack + frame.new_p]
                mem64[a1 + intel.RenameInput.new_ptr] = t0

                addr @a0, gram_reg
                addr @a2, intel_edits
                movi @a3, INTEL_EDITS_CAP
                invoke intel.compute_rename_edits
                r0 = sext32(r0)
                if r0 >s 0 then
                    // Preserve edit count in t1 BEFORE writing a0 (a0 aliases r0 on aapcs64!)
                    t1 := r0
                    addr_stack @a0, frame.aspec
                    mem32[a0 + intel.ApplyEditsSpec.edit_cnt] = t1:32
                    t0 = mem64[stack + frame.map_va]
                    mem64[a0 + intel.ApplyEditsSpec.src] = t0
                    t0 = mem64[stack + frame.fsize]
                    mem32[a0 + intel.ApplyEditsSpec.slen] = t0:32
                    addr @t0, intel_edits
                    mem64[a0 + intel.ApplyEditsSpec.edits] = t0
                    t0 = mem64[stack + frame.new_p]
                    mem64[a0 + intel.ApplyEditsSpec.rep_ptr] = t0
                    t0:32 = mem32[stack + frame.new_l]
                    mem32[a0 + intel.ApplyEditsSpec.rep_len] = t0:32
                    movi @t0, core.TEXT_CAP
                    mem32[a0 + intel.ApplyEditsSpec.dst_cap] = t0:32
                    addr @t0, intel_fmt_buf
                    mem64[a0 + intel.ApplyEditsSpec.dst] = t0

                    invoke intel.apply_edits
                    r0 = sext32(r0)
                    if r0 >=s 0 then
                        mem64[stack + frame.fsize] = r0
                        a5 := r0
                        movi @a0, HANDLE_STORAGE_DIR
                        addr @a1, rstate
                        a1 += RuntimeState.fs_port_h
                        a2 = mem64[stack + frame.d_path_p]
                        a3 = mem64[stack + frame.d_path_l]
                        addr @a4, intel_fmt_buf
                        invoke storage.write_path_atomic
                        if r0 == err.OK then
                            addr_stack @t0, frame.aspec
                            t1:32 = mem32[t0 + intel.ApplyEditsSpec.edit_cnt]
                            tot_ed += t1
                            tot_fl += 1

                            // Immediately re-index the refactored file so WorkspaceIndex stays live!
                            addr_stack @a2, frame.iin
                            t0 = mem64[stack + frame.d_path_p]
                            mem64[a2 + intel.IndexDocInput.path_ptr] = t0
                            t0 = mem64[stack + frame.d_path_l]
                            mem32[a2 + intel.IndexDocInput.path_len] = t0:32
                            t0 = mem64[stack + frame.d_lang]
                            mem32[a2 + intel.IndexDocInput.lang_id] = t0:32
                            addr @t0, intel_fmt_buf
                            mem64[a2 + intel.IndexDocInput.text_ptr] = t0
                            t0 = mem64[stack + frame.fsize]
                            mem32[a2 + intel.IndexDocInput.text_len] = t0:32
                            t0 = 0
                            mem32[a2 + intel.IndexDocInput._pad] = t0:32
                            addr @a0, intel_idx
                            addr @a1, gram_reg
                            invoke intel.index_document
                        end
                    end
                end

            .doc_cleanup:
                a0 = mem64[stack + frame.vmo_h]
                a1 = mem64[stack + frame.map_va]
                a2 = mem64[stack + frame.map_len]
                invoke rt.free_vmo

            .next_doc:
                doc_i += 1
                goto .doc_loop

            .report:
                addr @a0, code_state
                a1 := tot_ed
                a2 := tot_fl
                invoke core.intel_report_rename_summary
            end
            ret
        end

    // open_intel_loc() — opens Go-to-Definition / References target file from GFS and jumps to (line, col)
    align 4
    open_intel_loc:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0
            frame save abi.lr, locals(plen: u32), align 16
                addr @a0, code_state
                addr_stack @a1, frame.plen
                invoke core.intel_get_jump_target
                a0 := r0
                a1:32 = mem32[stack + frame.plen]
                a2 = 1
                invoke gfs_load_path
                if r0 ~= 0 then
                    addr @a0, code_state
                    invoke core.intel_apply_jump
                else
                    addr @a0, code_state
                    addr @a1, str_open_err
                    a2 = STR_OPEN_ERR_LEN
                    invoke core.set_status
                end
            end
            ret
        end

    // scan_dir_children(dir_id, prefix_ptr, prefix_len, child_indent, insert_pos) -> inserted_count
    // Two-pass directory listing: adds subdirectories FIRST (with dir_id stored), then files!
    // If insert_pos == 0xFFFFFFFF, appends to end of tree; else inserts sequentially starting at insert_pos.
    align 4
    scan_dir_children:
        do
            let dir_id @ abi.s0, pfx_p @ abi.s1, pfx_l @ abi.s2, page_len @ abi.s3, off @ abi.s4, rec_sz @ abi.s5
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, abi.s5, locals(cind: u64, ins_pos: u64, added: u64, pass: u64, child_oid: u64, cursor: u8[sproto.DirectoryCursor.SIZE]), align 16
                dir_id := a0
                pfx_p := a1
                pfx_l := a2
                mem64[stack + frame.cind] = a3
                mem64[stack + frame.ins_pos] = a4
                t0 = 0
                mem64[stack + frame.added] = t0
                mem64[stack + frame.pass] = t0

            .pass_loop:
                addr_stack @t0, frame.cursor
                t1 = 0
                mem64[t0 + sproto.DirectoryCursor.primary] = t1
                mem64[t0 + sproto.DirectoryCursor.secondary] = t1

            .page_loop:
                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 := dir_id
                addr_stack @a3, frame.cursor
                addr @a4, dir_list_buf
                movi @a5, 3824
                invoke storage.list_directory
                if r1 ~= err.OK then
                    goto .next_pass
                end
                page_len := r0
                if page_len == 0 then
                    goto .next_pass
                end

                off = 0
            .entry_loop:
                t0 := off
                t0 += sproto.DirectoryListEntry.SIZE
                if t0 >u page_len then
                    goto .next_page
                end

                addr @t0, dir_list_buf
                t0 += off
                a3:32 = mem32[t0 + sproto.DirectoryListEntry.inline_name_bytes]
                rec_sz := a3
                rec_sz += 7
                movi @t1, ~7
                rec_sz &= t1
                rec_sz += sproto.DirectoryListEntry.SIZE

                t1 := off
                t1 += rec_sz
                if t1 >u page_len then
                    goto .next_page
                end

                t1 = mem16[t0 + sproto.DirectoryListEntry.kind]
                a0 = mem64[stack + frame.pass]
                // pass 0 = directories only; pass 1 = files only
                if a0 == 0 then
                    if t1 ~= sproto.OBJECT_KIND_DIRECTORY then
                        goto .skip_entry
                    end
                else
                    if t1 ~= sproto.OBJECT_KIND_FILE then
                        goto .skip_entry
                    end
                end

                if a3 ~= 0 then
                    a0 = mem64[t0 + sproto.DirectoryListEntry.object_id]
                    mem64[stack + frame.child_oid] = a0

                    // Build full relative path into path_scratch: [prefix/]name + NUL
                    addr @a4, path_scratch
                    a5 = 0
                    if pfx_l ~= 0 then
                        a1 = 0
                        while a1 <u pfx_l do
                            if a5 >=u 254 then
                                break
                            end
                            t1 = mem8[pfx_p + a1]
                            mem8[a4 + a5] = t1
                            a1 += 1
                            a5 += 1
                        end
                        if a5 <u 255 then
                            t1 = '/'
                            mem8[a4 + a5] = t1
                            a5 += 1
                        end
                    end
                    a2 := t0
                    a2 += sproto.DirectoryListEntry.SIZE
                    a1 = 0
                    while a1 <u a3 do
                        if a5 >=u 255 then
                            break
                        end
                        t1 = mem8[a2 + a1]
                        mem8[a4 + a5] = t1
                        a1 += 1
                        a5 += 1
                    end
                    t1 = 0
                    mem8[a4 + a5] = t1

                    // flags_indent = (is_dir << 8) | child_indent
                    t1 = mem64[stack + frame.cind]
                    a0 = mem64[stack + frame.pass]
                    if a0 == 0 then
                        t1 |= (1 << 8)
                    end

                    a0 = mem64[stack + frame.ins_pos]
                    movi @t0, 0xFFFFFFFF
                    if a0 == t0 then
                        // Append mode
                        addr @a0, code_state
                        a1 := t1
                        // a2 = name_ptr, a3 = name_len, a4 = path_scratch, a5 = path_len
                        invoke core.tree_add_item

                        addr @a0, code_state
                        invoke core.tree_count
                        if r0 ~= 0 then
                            r0 -= 1
                            a1 := r0
                            addr @a0, code_state
                            a2 = mem64[stack + frame.child_oid]
                            invoke core.tree_set_item_dir_id
                        end
                        t0 = mem64[stack + frame.added]
                        t0 += 1
                        mem64[stack + frame.added] = t0
                    else
                        // Insert mode at ins_pos + added
                        a1 := a0
                        a0 = mem64[stack + frame.added]
                        a1 += a0
                        // tree_insert_slot(st, pos, flags_indent, name_ptr, name_len, path_cstr)
                        a5 := a4
                        a4 := a3
                        a3 := a2
                        a2 := t1
                        addr @a0, code_state
                        invoke core.tree_insert_slot
                        if r0 ~= 0 then
                            a1 = mem64[stack + frame.ins_pos]
                            a0 = mem64[stack + frame.added]
                            a1 += a0
                            addr @a0, code_state
                            a2 = mem64[stack + frame.child_oid]
                            invoke core.tree_set_item_dir_id

                            t0 = mem64[stack + frame.added]
                            t0 += 1
                            mem64[stack + frame.added] = t0
                        end
                    end
                end

            .skip_entry:
                off += rec_sz
                goto .entry_loop

            .next_page:
                addr_stack @t0, frame.cursor
                t1 = mem64[t0 + sproto.DirectoryCursor.primary]
                a0 = mem64[t0 + sproto.DirectoryCursor.secondary]
                t1 |= a0
                if t1 ~= 0 then
                    goto .page_loop
                end

            .next_pass:
                t0 = mem64[stack + frame.pass]
                t0 += 1
                mem64[stack + frame.pass] = t0
                if t0 <u 2 then
                    goto .pass_loop
                end

                r0 = mem64[stack + frame.added]
            end
            ret
        end

    // gfs_open_folder(arg0=path_ptr, arg1=path_len, arg2=dir_id, arg3=set_status_flag)
    // Sets active project folder, scans its directories + files into sidebar tree, opens sidebar, and fires EV_FOLDER_OPEN.
    align 4
    gfs_open_folder:
        do
            let pp @ abi.s0, pl @ abi.s1, dir_id @ abi.s2, do_st @ abi.s3
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4
            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, align 16
                pp := a0
                pl := a1
                dir_id := a2
                do_st := a3

                addr @a0, code_state
                invoke core.tree_clear

                addr @a0, code_state
                a1 := pp
                a2 := pl
                invoke core.set_project_info

                a0 := dir_id
                a1 := pp
                a2 := pl
                a3 = 0
                movi @a4, 0xFFFFFFFF
                invoke scan_dir_children

                // Index project folder source files into WorkspaceIndex for instant codebase-wide intellisense!
                a0 := dir_id
                a1 := pp
                a2 := pl
                invoke intel_index_gfs_dir

                addr @a0, code_state
                a1 = 1
                invoke core.set_sidebar_open

                if do_st ~= 0 then
                    addr @a0, code_state
                    addr @a1, str_opened_dir
                    a2 = STR_OPENED_DIR_LEN
                    invoke core.set_status
                end

                a0 = plugins.EV_FOLDER_OPEN
                invoke emit_plugin_event
            end
            ret
        end

    // gfs_toggle_tree_dir(arg0=tree_idx) — expands or collapses a directory row in the sidebar tree
    align 4
    gfs_toggle_tree_dir:
        do
            let tidx @ abi.s0, did @ abi.s1, pind @ abi.s2
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, locals(plen: u32, pcopy: u8[256], info: u8[sproto.ObjectInfo.SIZE]), align 16
                tidx:32 := a0:32
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    goto .done
                end

                addr @a0, code_state
                a1 := tidx
                invoke core.tree_item_is_expanded
                if r0 ~= 0 then
                    addr @a0, code_state
                    a1 := tidx
                    invoke core.tree_collapse_dir
                    goto .done
                end

                addr @a0, code_state
                a1 := tidx
                invoke core.tree_item_indent
                pind := r0

                addr @a0, code_state
                a1 := tidx
                addr_stack @a2, frame.plen
                invoke core.get_tree_path
                t1:32 = mem32[stack + frame.plen]
                if t1 >u 255 then
                    t1 = 255
                end
                mem32[stack + frame.plen] = t1:32
                // Copy path onto stack so tree_insert_slot shifting doesn't invalidate pointer!
                a1 := r0
                addr_stack @a0, frame.pcopy
                a2 := t1
                invoke mem.copy

                addr @a0, code_state
                a1 := tidx
                invoke core.tree_item_dir_id
                did := r0
                if did == 0 then
                    movi @a0, HANDLE_STORAGE_DIR
                    addr @a1, rstate
                    a1 += RuntimeState.fs_port_h
                    a2 = 0
                    addr_stack @a3, frame.pcopy
                    a4:32 = mem32[stack + frame.plen]
                    addr_stack @a5, frame.info
                    invoke storage.open_path
                    if r0 ~= err.OK then
                        goto .done
                    end
                    addr_stack @t0, frame.info
                    did = mem64[t0 + sproto.ObjectInfo.object_id]
                end

                a0 := did
                addr_stack @a1, frame.pcopy
                a2:32 = mem32[stack + frame.plen]
                a3 := pind
                a3 += 1
                a4 := tidx
                a4 += 1
                invoke scan_dir_children

                addr @a0, code_state
                a1 := tidx
                invoke core.tree_mark_expanded
            .done:
            end
            ret
        end

    // refresh_active_project_tree() — re-scans active project folder if one is open (never clobbers empty/project state!)
    align 4
    refresh_active_project_tree:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, locals(plen: u32, pcopy: u8[256], info: u8[sproto.ObjectInfo.SIZE]), align 16
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    goto .done
                end

                addr @a0, code_state
                invoke core.has_active_project
                if r0 == 0 then
                    goto .done
                end

                addr @a0, code_state
                addr_stack @a1, frame.plen
                invoke core.get_project_path
                t1:32 = mem32[stack + frame.plen]
                if t1 == 0 then
                    addr_stack @a0, frame.pcopy
                    a1 = 0
                    a2 = 0
                    a3 = 0
                    invoke gfs_open_folder
                    goto .done
                end
                if t1 >u 255 then
                    t1 = 255
                end
                mem32[stack + frame.plen] = t1:32
                a1 := r0
                addr_stack @a0, frame.pcopy
                a2 := t1
                invoke mem.copy

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                addr_stack @a3, frame.pcopy
                a4:32 = mem32[stack + frame.plen]
                addr_stack @a5, frame.info
                invoke storage.open_path
                if r0 == err.OK then
                    addr_stack @t0, frame.info
                    t1 = mem16[t0 + sproto.ObjectInfo.kind]
                    if t1 == sproto.OBJECT_KIND_DIRECTORY then
                        a2 = mem64[t0 + sproto.ObjectInfo.object_id]
                        addr_stack @a0, frame.pcopy
                        a1:32 = mem32[stack + frame.plen]
                        a3 = 0
                        invoke gfs_open_folder
                    end
                end
            .done:
            end
            ret
        end

    // open_folder_bar() — opens folder path typed in Ctrl+Shift+O "Open Folder:" bar
    align 4
    open_folder_bar:
        do
            let pp @ abi.s0, pl @ abi.s1
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, locals(plen: u32, info: u8[sproto.ObjectInfo.SIZE]), align 16
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    addr @a0, code_state
                    addr @a1, str_no_gfs
                    a2 = STR_NO_GFS_LEN
                    invoke core.set_status
                    goto .done
                end
                addr @a0, code_state
                addr_stack @a1, frame.plen
                invoke core.get_path_bar
                a0 := r0
                a1:32 = mem32[stack + frame.plen]
                invoke storage.strip_slashes
                pp := r0
                pl := r1

                if pl == 0 then
                    // Root "/"
                    a0 := pp
                    a1 = 0
                    a2 = 0
                    a3 = 1
                    invoke gfs_open_folder
                    goto .done
                end

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                a3 := pp
                a4 := pl
                addr_stack @a5, frame.info
                invoke storage.open_path
                if r0 ~= err.OK then
                    addr @a0, code_state
                    addr @a1, str_not_dir
                    a2 = STR_NOT_DIR_LEN
                    invoke core.set_status
                    goto .done
                end

                addr_stack @t0, frame.info
                t1 = mem16[t0 + sproto.ObjectInfo.kind]
                if t1 ~= sproto.OBJECT_KIND_DIRECTORY then
                    addr @a0, code_state
                    addr @a1, str_not_dir
                    a2 = STR_NOT_DIR_LEN
                    invoke core.set_status
                    goto .done
                end

                a2 = mem64[t0 + sproto.ObjectInfo.object_id]
                a0 := pp
                a1 := pl
                a3 = 1
                invoke gfs_open_folder
            .done:
            end
            ret
        end

    // gfs_open_dropped_path(arg0=path_ptr, arg1=path_len)
    // Inspects a dropped path via storage.open_path: opens file in a tab or scans directory into sidebar.
    align 4
    gfs_open_dropped_path:
        do
            let pp @ abi.s0, pl @ abi.s1
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, locals(info: u8[sproto.ObjectInfo.SIZE]), align 16
                pp := a0
                pl := a1

                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    addr @a0, code_state
                    addr @a1, str_open_err
                    a2 = STR_OPEN_ERR_LEN
                    invoke core.set_status
                    goto .done
                end

                a0 := pp
                a1 := pl
                invoke storage.strip_slashes
                pp := r0
                pl := r1

                if pl == 0 then
                    // Root directory "/"
                    a0 := pp
                    a1 = 0
                    a2 = 0
                    a3 = 1
                    invoke gfs_open_folder
                    goto .done
                end

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                a3 := pp
                a4 := pl
                addr_stack @a5, frame.info
                invoke storage.open_path
                if r0 ~= err.OK then
                    addr @a0, code_state
                    addr @a1, str_open_err
                    a2 = STR_OPEN_ERR_LEN
                    invoke core.set_status
                    goto .done
                end

                addr_stack @t0, frame.info
                t1 = mem16[t0 + sproto.ObjectInfo.kind]
                if t1 == sproto.OBJECT_KIND_DIRECTORY then
                    a2 = mem64[t0 + sproto.ObjectInfo.object_id]
                    a0 := pp
                    a1 := pl
                    a3 = 1
                    invoke gfs_open_folder
                elseif t1 == sproto.OBJECT_KIND_FILE then
                    a0 := pp
                    a1 := pl
                    a2 = 1
                    invoke gfs_load_path
                    if r0 == 1 then
                        addr @a0, code_state
                        addr @a1, str_loaded
                        a2 = STR_LOADED_LEN
                        invoke core.set_status
                        a0 = plugins.EV_BUFFER_OPEN
                        invoke emit_plugin_event
                    elseif r0 == 0 then
                        addr @a0, code_state
                        addr @a1, str_open_err
                        a2 = STR_OPEN_ERR_LEN
                        invoke core.set_status
                    end
                else
                    addr @a0, code_state
                    addr @a1, str_open_err
                    a2 = STR_OPEN_ERR_LEN
                    invoke core.set_status
                end
            .done:
            end
            ret
        end

    // gfs_handle_launch_arg() -> ret0 = 1 if HANDLE_LAUNCH_ARGS handled startup (empty/folder/file), 0 otherwise
    align 4
    gfs_handle_launch_arg:
        do
            let pp @ abi.s0, pl @ abi.s1, handled @ abi.s2, par_len @ abi.s3
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, locals(arg_buf: u8[256], info: u8[sproto.ObjectInfo.SIZE], pinfo: u8[sproto.ObjectInfo.SIZE]), align 16
                handled = 0

                addr_stack @a0, frame.arg_buf
                a1 = 255
                invoke rt.read_launch_arg
                if r0 == 0 then
                    goto .done
                end
                pl := r0

                // Check "--new-window" (12 B) or "--empty" (7 B) -> clean empty window (0 tabs, no project!)
                if pl == 12 then
                    addr_stack @a0, frame.arg_buf
                    addr @a1, str_new_win_arg
                    a2 = 12
                    invoke mem.cmp
                    if r0 == 0 then
                        handled = 1
                        goto .done
                    end
                elseif pl == 7 then
                    addr_stack @a0, frame.arg_buf
                    addr @a1, str_empty_arg
                    a2 = 7
                    invoke mem.cmp
                    if r0 == 0 then
                        handled = 1
                        goto .done
                    end
                end

                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    goto .done
                end

                addr_stack @a0, frame.arg_buf
                a1 := pl
                invoke storage.strip_slashes
                pp := r0
                pl := r1

                if pl == 0 then
                    // Root "/" passed as launch arg
                    a0 := pp
                    a1 = 0
                    a2 = 0
                    a3 = 1
                    invoke gfs_open_folder
                    handled = 1
                    goto .done
                end

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                a3 := pp
                a4 := pl
                addr_stack @a5, frame.info
                invoke storage.open_path
                if r0 ~= err.OK then
                    goto .done
                end

                addr_stack @t0, frame.info
                t1 = mem16[t0 + sproto.ObjectInfo.kind]
                if t1 == sproto.OBJECT_KIND_DIRECTORY then
                    a2 = mem64[t0 + sproto.ObjectInfo.object_id]
                    a0 := pp
                    a1 := pl
                    a3 = 1
                    invoke gfs_open_folder
                    handled = 1
                elseif t1 == sproto.OBJECT_KIND_FILE then
                    // Open parent folder as project in sidebar if present
                    a0 := pp
                    a1 := pl
                    invoke storage.split_parent_leaf
                    par_len := r0
                    if par_len ~= 0 then
                        movi @a0, HANDLE_STORAGE_DIR
                        addr @a1, rstate
                        a1 += RuntimeState.fs_port_h
                        a2 = 0
                        a3 := pp
                        a4 := par_len
                        addr_stack @a5, frame.pinfo
                        invoke storage.open_path
                        if r0 == err.OK then
                            addr_stack @t0, frame.pinfo
                            t1 = mem16[t0 + sproto.ObjectInfo.kind]
                            if t1 == sproto.OBJECT_KIND_DIRECTORY then
                                a2 = mem64[t0 + sproto.ObjectInfo.object_id]
                                a0 := pp
                                a1 := par_len
                                a3 = 0
                                invoke gfs_open_folder
                            end
                        end
                    end

                    // Open file in a tab (starts from 0 tabs -> creates Tab 0)
                    a0 := pp
                    a1 := pl
                    a2 = 1
                    invoke gfs_load_path
                    if r0 == 1 then
                        addr @a0, code_state
                        addr @a1, str_loaded
                        a2 = STR_LOADED_LEN
                        invoke core.set_status
                        a0 = plugins.EV_BUFFER_OPEN
                        invoke emit_plugin_event
                    end
                    handled = 1
                end
            .done:
                r0 := handled
            end
            ret
        end

    // gfs_load_path(path_ptr, path_len, open_new_tab) -> ret0 = 0 fail, 1 loaded, 2 loaded read-only (>32 KiB)
    align 4
    gfs_load_path:
        do
            let pp @ abi.s0, pl @ abi.s1, new_t @ abi.s2, file_id @ abi.s3, fsize @ abi.s4
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, locals(vmo_h: u64, map_va: u64, map_len: u64, loaded_ok: u64, is_trunc: u64, info: u8[sproto.ObjectInfo.SIZE]), align 16
                pp := a0
                pl := a1
                new_t := a2
                file_id = 0
                fsize = 0
                t0 = 0
                mem64[stack + frame.vmo_h] = t0
                mem64[stack + frame.map_va] = t0
                mem64[stack + frame.map_len] = t0
                mem64[stack + frame.loaded_ok] = t0
                mem64[stack + frame.is_trunc] = t0

                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    goto .cleanup
                end
                if pl == 0 then
                    goto .cleanup
                end

                // Canonicalize leading/trailing '/' so "/Home/foo.lua" and "Home/foo.lua" always match
                a0 := pp
                a1 := pl
                invoke storage.strip_slashes
                pp := r0
                pl := r1
                if pl == 0 then
                    goto .cleanup
                end

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                a3 := pp
                a4 := pl
                addr_stack @a5, frame.info
                invoke storage.open_path
                if r0 ~= err.OK then
                    goto .cleanup
                end

                addr_stack @t0, frame.info
                t1 = mem16[t0 + sproto.ObjectInfo.kind]
                if t1 ~= sproto.OBJECT_KIND_FILE then
                    goto .cleanup
                end
                file_id = mem64[t0 + sproto.ObjectInfo.object_id]
                fsize = mem64[t0 + sproto.ObjectInfo.size_bytes]
                movi @t0, core.TEXT_CAP - 1
                if fsize >u t0 then
                    fsize := t0
                    a0 = 1
                    mem64[stack + frame.is_trunc] = a0
                end

                if fsize == 0 then
                    if new_t ~= 0 then
                        addr @a0, code_state
                        a1 := pp
                        a2 := pl
                        a3 = 0
                        a4 = 0
                        invoke core.open_or_focus_tab
                    else
                        addr @a0, code_state
                        a1 = 0
                        a2 = 0
                        invoke core.load_document
                    end
                    t0 = 1
                    mem64[stack + frame.loaded_ok] = t0
                    goto .cleanup
                end

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 := file_id
                addr_stack @a3, frame.vmo_h
                invoke storage.map_file_as_memory
                if r0 ~= err.OK then
                    goto .cleanup
                end

                t1 := fsize
                t1 += 4095
                movi @t0, typ.PAGE_MASK
                t1 &= t0
                mem64[stack + frame.map_len] = t1

                movi @a0, proto.HANDLE_SELF_SPACE
                a1 = 0
                a2 = mem64[stack + frame.vmo_h]
                a3 = 0
                a4 := t1
                a5 = mm.VM_PROT_READ
                invoke usys.u_sys_vm_map
                if r1 ~= err.OK then
                    goto .cleanup
                end
                mem64[stack + frame.map_va] = r0

                if new_t ~= 0 then
                    a3 := r0
                    addr @a0, code_state
                    a1 := pp
                    a2 := pl
                    a4 := fsize
                    invoke core.open_or_focus_tab
                else
                    a1 := r0
                    addr @a0, code_state
                    a2 := fsize
                    invoke core.load_document
                end

                t0 = mem64[stack + frame.is_trunc]
                if t0 ~= 0 then
                    addr @a0, code_state
                    a1 = 1
                    invoke core.set_active_read_only
                    addr @a0, code_state
                    addr @a1, str_ro_file
                    a2 = STR_RO_FILE_LEN
                    invoke core.set_status
                    t0 = 2
                    mem64[stack + frame.loaded_ok] = t0
                else
                    t0 = 1
                    mem64[stack + frame.loaded_ok] = t0
                end

            .cleanup:
                a0 = mem64[stack + frame.vmo_h]
                a1 = mem64[stack + frame.map_va]
                a2 = mem64[stack + frame.map_len]
                invoke rt.free_vmo
                r0 = mem64[stack + frame.loaded_ok]
            end
            ret
        end

    // gfs_load_active() -> ret0 = 1 if loaded active tab path from storage.exe
    align 4
    gfs_load_active:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0
            frame save abi.lr, locals(plen: u32), align 16
                addr @a0, code_state
                addr_stack @a1, frame.plen
                invoke core.get_active_path
                a0 := r0
                a1:32 = mem32[stack + frame.plen]
                a2 = 0
                invoke gfs_load_path
            end
            ret
        end

    // gfs_save_file() -> ret0 = 1 if window should close after save, 0 otherwise
    // Atomically commits active tab's text_buf via Storage Protocol v1 (storage.write_path_atomic)!
    align 4
    gfs_save_file:
        do
            let pptr @ abi.s0, plen @ abi.s1, tptr @ abi.s2, tlen @ abi.s3, save_err @ abi.s4, close_win @ abi.s5
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, abi.s5, locals(plen32: u32, tlen32: u32), align 16
                save_err = 0
                close_win = 0

                // Guard files > 32 KiB (read-only) against silent truncation-on-save!
                addr @a0, code_state
                invoke core.active_is_read_only
                if r0 ~= 0 then
                    addr @a0, code_state
                    invoke core.clear_close_after_save
                    addr @a0, code_state
                    addr @a1, str_ro_file
                    a2 = STR_RO_FILE_LEN
                    invoke core.set_status
                    goto .done
                end

                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    addr @a0, code_state
                    invoke core.clear_close_after_save
                    addr @a0, code_state
                    addr @a1, str_no_gfs
                    a2 = STR_NO_GFS_LEN
                    invoke core.set_status
                    goto .done
                end

                addr @a0, code_state
                addr_stack @a1, frame.plen32
                invoke core.get_active_path
                pptr := r0
                plen:32 = mem32[stack + frame.plen32]
                if plen == 0 then
                    save_err = err.ERR_INVAL
                    goto .fail
                end

                // Optional Format on Save + undo-safe trim_trailing_ws / insert_final_newline
                addr @t0, code_state
                movi @t1, core.State.format_on_save
                t0 += t1
                t1 = mem8[t0]
                if t1 ~= 0 then
                    invoke intel_do_format
                end
                addr @a0, code_state
                invoke core.prepare_tab_for_save

                addr @a0, code_state
                addr_stack @a1, frame.tlen32
                invoke core.get_active_text
                tptr := r0
                tlen:32 = mem32[stack + frame.tlen32]

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 := pptr
                a3 := plen
                a4 := tptr
                a5 := tlen
                invoke storage.write_path_atomic
                if r0 ~= err.OK then
                    save_err := r0
                    goto .fail
                end

                addr @a0, code_state
                invoke core.mark_saved
                close_win := r0
                invoke refresh_active_project_tree
                a0 = plugins.EV_BUFFER_SAVE
                invoke emit_plugin_event
                goto .done

            .fail:
                addr @a0, code_state
                invoke core.clear_close_after_save
                t1 = err.ERR_ACCESS
                if save_err == t1 then
                    addr @a0, code_state
                    addr @a1, str_ro_dir
                    a2 = STR_RO_DIR_LEN
                    invoke core.set_status
                else
                    addr @a0, code_state
                    addr @a1, str_save_err
                    a2 = STR_SAVE_ERR_LEN
                    invoke core.set_status
                end
            .done:
                r0 := close_win
            end
            ret
        end

    // auto_save_dirty_tabs() — saves all dirty named non-read-only tabs on window blur (0% idle CPU)
    align 4
    auto_save_dirty_tabs:
        do
            let idx @ abi.s0, cnt @ abi.s1, pptr @ abi.s2, plen @ abi.s3, tptr @ abi.s4, tlen @ abi.s5
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, abi.s5, locals(plen32: u32, tlen32: u32), align 16
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    goto .done
                end
                addr @t0, code_state
                cnt:32 = mem32[t0 + core.State.tab_count]
                idx = 0
                while idx <u cnt do
                    addr @a0, code_state
                    a1 := idx
                    invoke core.tab_needs_auto_save
                    if r0 ~= 0 then
                        addr @a0, code_state
                        a1 := idx
                        invoke core.prepare_tab_idx_for_save

                        addr @a0, code_state
                        a1 := idx
                        addr_stack @a2, frame.plen32
                        invoke core.get_tab_path_by_idx
                        pptr := r0
                        plen:32 = mem32[stack + frame.plen32]

                        addr @a0, code_state
                        a1 := idx
                        addr_stack @a2, frame.tlen32
                        invoke core.get_tab_text_by_idx
                        tptr := r0
                        tlen:32 = mem32[stack + frame.tlen32]

                        if plen ~= 0 then
                            movi @a0, HANDLE_STORAGE_DIR
                            addr @a1, rstate
                            a1 += RuntimeState.fs_port_h
                            a2 := pptr
                            a3 := plen
                            a4 := tptr
                            a5 := tlen
                            invoke storage.write_path_atomic
                            if r0 == err.OK then
                                addr @a0, code_state
                                a1 := idx
                                invoke core.mark_tab_saved_by_idx
                            end
                        end
                    end
                    idx += 1
                end
            .done:
            end
            ret
        end

    // flush_frame() — repaints dirty regions into the inactive back slot (zero front-buffer writes)
    // and submits inline DamageRects via window.present_damage under 1-frame-in-flight pacing.
    align 4
    flush_frame:
        do
            let slot_i @ abi.s0, dmg_cnt @ abi.s1, now_ns @ abi.s2
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            addr @t0, rstate
            t1 = mem64[t0 + RuntimeState.pool + rt.SurfacePool.vmo_va]
            if t1 == 0 then
                ret
            end

            frame save abi.lr, abi.s0, abi.s1, abi.s2, locals(surf: u8[blit.BlitSurface.SIZE]), align 16
                addr @t0, code_state
                movi @a1, core.State.title_changed
                t1:32 = mem32[t0 + a1]
                if t1:32 ~= 0 then
                    a0 = 0
                    mem32[t0 + a1] = a0:32
                    movi @a0, proto.HANDLE_WINDOW
                    movi @a1, core.State.title
                    a1 += t0
                    movi @t1, core.State.title_len
                    a2:32 = mem32[t0 + t1]
                    invoke window.set_title
                end

                // Sync Milotic UIML chrome (HeaderBar, .sidebar.glass, StatusBar) & viewport geometry
                addr @a0, code_chrome
                addr @a1, code_state
                addr @t0, render_res
                a2 = mem64[t0 + core.RenderResources.fonts]
                invoke cchrome.sync

                // Check if anything is dirty (or a newly swapped pool requires initial full paint)
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.pool + rt.SurfacePool.fresh_pool]
                if t1:32 ~= 0 then
                    addr @t0, code_state
                    movi @t1, core.State.dirty_full
                    t0 += t1
                    a0 = 1
                    mem32[t0] = a0:32
                else
                    addr @a0, code_chrome
                    invoke cchrome.needs_chrome_repaint
                    if r0 == 0 then
                        addr @a0, code_state
                        invoke core.has_dirty
                        if r0 == 0 then
                            goto .done
                        end
                    end
                end

                // 1-frame-in-flight pacing: defer WITHOUT clearing dirty flags until EVENT_FRAME_SHOWN
                invoke usys.u_clock_monotonic
                now_ns := r0
                addr @a0, rstate
                a1 := now_ns
                invoke rt.pool_can_present
                if r0 == 0 then
                    goto .done
                end

                // Acquire inactive back slot: full repaint skips memcpy; incremental repaint syncs front -> back
                addr @a0, code_chrome
                invoke cchrome.needs_chrome_repaint
                dmg_cnt := r0
                addr @a0, code_state
                invoke core.needs_full_repaint
                dmg_cnt |= r0
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.pool + rt.SurfacePool.fresh_pool]
                dmg_cnt |= t1
                addr @a0, rstate
                if dmg_cnt ~= 0 then
                    invoke rt.pool_acquire_back_slot
                else
                    invoke rt.pool_sync_back_slot
                end
                if r1 == 0 then
                    goto .done
                end
                slot_i := r0

                addr @t0, rstate
                a1 := r1
                a2:32 = mem32[t0 + RuntimeState.pool + rt.SurfacePool.native_w]
                a3:32 = mem32[t0 + RuntimeState.pool + rt.SurfacePool.native_h]
                a4 := a2
                addr_stack @a0, frame.surf
                invoke blit.surface_init

                if dmg_cnt ~= 0 then
                    // Full Milotic chrome (.sidebar.glass, HeaderBar, StatusBar) + native editor viewport + overlays/premul
                    addr @a0, code_chrome
                    addr_stack @a1, frame.surf
                    addr @a2, render_res
                    invoke cchrome.paint_chrome

                    addr @a0, code_state
                    addr_stack @a1, frame.surf
                    addr @a2, render_res
                    invoke core.render_viewport_full

                    addr @a0, code_chrome
                    addr_stack @a1, frame.surf
                    addr @a2, render_res
                    invoke cchrome.paint_overlays_and_premul
                    dmg_cnt = 0
                else
                    // Pure opaque editor body damage fast path (preserves frosted glass sidebar untouched)
                    addr @a0, code_state
                    addr_stack @a1, frame.surf
                    addr @a2, render_res
                    addr @a3, damage_rects
                    invoke core.render_frame
                    r0 = sext32(r0)
                    if r0 <s 0 then
                        goto .done
                    end
                    dmg_cnt := r0
                end

                addr @a0, rstate
                a3:32 = mem32[a0 + RuntimeState.config_serial]
                movi @a1, proto.HANDLE_WINDOW
                a2:32 := slot_i:32
                if dmg_cnt == 0 then
                    a4 = 0
                    a5 = 0
                else
                    addr @a4, damage_rects
                    a5:32 := dmg_cnt:32
                end
                invoke rt.pool_present
                if r0 ~= err.OK then
                    addr @t0, code_state
                    movi @t1, core.State.dirty_full
                    t0 += t1
                    a0 = 1
                    mem32[t0] = a0:32
                end
            .done:
            end
            ret
        end

    // do_reload() — reloads active tab file from GFS & refreshes file tree
    align 4
    do_reload:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, align 16
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    addr @a0, code_state
                    addr @a1, str_no_gfs
                    a2 = STR_NO_GFS_LEN
                    invoke core.set_status
                    goto .done
                end
                invoke refresh_active_project_tree
                invoke gfs_load_active
                if r0 == 1 then
                    addr @a0, code_state
                    addr @a1, str_loaded
                    a2 = STR_LOADED_LEN
                    invoke core.set_status
                elseif r0 == 0 then
                    addr @a0, code_state
                    addr @a1, str_new_file
                    a2 = STR_NEW_LEN
                    invoke core.set_status
                end
            .done:
            end
            ret
        end

    // sync_cursor() — reports cursor shape changes to Porygon via shared rt.sync_cursor
    align 4
    sync_cursor:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0
            frame save abi.lr, align 16
                addr @a0, code_state
                invoke core.desired_cursor
                a2 := r0
                addr @a0, rstate
                movi @a1, proto.HANDLE_WINDOW
                invoke rt.sync_cursor
            end
            ret
        end

    // ensure_anim_timer() — syncs one-shot 16 ms KEY_ANIM_TIMER via rt.AnimTimer (0% idle CPU)
    align 4
    ensure_anim_timer:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4
            let r0 @ abi.ret0, t0 @ abi.t0

            frame save abi.lr, align 16
                addr @a0, code_state
                invoke core.is_animating
                if r0 == 0 then
                    addr @a0, code_chrome
                    addr @a1, code_prefs
                    invoke cchrome.chrome_has_active_anim
                end
                if r0 == 0 then
                    addr @t0, rstate
                    a0 := t0
                    a0 += RuntimeState.anim_timer
                    a1 = mem64[t0 + RuntimeState.port_h]
                    a2 = KEY_ANIM_TIMER
                    a3 = 0
                    a4 = 0
                    invoke rt.anim_timer_sync
                    goto .done
                end

                invoke usys.u_clock_monotonic
                a3 := r0
                addr @t0, rstate
                a0 := t0
                a0 += RuntimeState.anim_timer
                a1 = mem64[t0 + RuntimeState.port_h]
                a2 = KEY_ANIM_TIMER
                movi @a4, ANIM_FRAME_NS
                invoke rt.anim_timer_sync
            .done:
            end
            ret
        end

    // open_tree_file(tree_idx) — opens clicked sidebar file from GFS (or demo sample if diskless)
    align 4
    open_tree_file:
        do
            let tidx @ abi.s0
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1
            frame save abi.lr, abi.s0, locals(plen: u32), align 16
                tidx:32 := a0:32
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    addr @a0, code_state
                    a1 := tidx
                    invoke core.open_demo_file
                    goto .done
                end
                addr @a0, code_state
                a1 := tidx
                addr_stack @a2, frame.plen
                invoke core.get_tree_path
                a0 := r0
                a1:32 = mem32[stack + frame.plen]
                a2 = 1
                invoke gfs_load_path
                if r0 == 1 then
                    addr @a0, code_state
                    addr @a1, str_loaded
                    a2 = STR_LOADED_LEN
                    invoke core.set_status
                    a0 = plugins.EV_BUFFER_OPEN
                    invoke emit_plugin_event
                elseif r0 == 0 then
                    addr @a0, code_state
                    addr @a1, str_open_err
                    a2 = STR_OPEN_ERR_LEN
                    invoke core.set_status
                end
            .done:
            end
            ret
        end

    // open_path_file() — opens typed path from inline Ctrl+O Open bar (supports both files AND folders!)
    align 4
    open_path_file:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1
            let r0 @ abi.ret0
            frame save abi.lr, locals(plen: u32), align 16
                addr @a0, code_state
                addr_stack @a1, frame.plen
                invoke core.get_path_bar
                a0 := r0
                a1:32 = mem32[stack + frame.plen]
                invoke gfs_open_dropped_path
            end
            ret
        end

    // close_handle_if_valid(arg0=handle)
    align 4
    close_handle_if_valid:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            if a0 == 0 then
                ret
            end
            frame save abi.lr, align 16
                a1 := a0
                a0 = sc.SYS_HANDLE_CLOSE
                a2 = 0
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
            end
            ret
        end

    // load_sealed_exe_from_gfs(arg0=path_ptr, arg1=path_len, arg2=out_vmo) -> ret0=err
    // Opens an EXE1 image from GFS, copies to a fresh anonymous VmObj, and seals with VMO_F_SEALED_EXEC.
    align 4
    load_sealed_exe_from_gfs:
        do
            let out_p @ abi.s0, fvmo @ abi.s1, src_va @ abi.s2, exec_vmo @ abi.s3, dst_va @ abi.s4
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1
            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, locals(aln: u64, fsize: u64, vtmp: u64, err_st: i64, oinfo: u8[sproto.ObjectInfo.SIZE]), align 16
                out_p := a2
                fvmo = 0
                src_va = 0
                exec_vmo = 0
                dst_va = 0
                t0 = 0
                mem64[stack + frame.aln] = t0
                mem64[out_p] = t0
                movi @t0, err.ERR_INVAL
                mem64[stack + frame.err_st] = t0

                a3 := a0
                a4 := a1
                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                addr_stack @a5, frame.oinfo
                invoke storage.open_path
                if r0 ~= err.OK then
                    mem64[stack + frame.err_st] = r0
                    goto .fail
                end

                addr_stack @t0, frame.oinfo
                t1 = mem16[t0 + sproto.ObjectInfo.kind]
                if t1 ~= sproto.OBJECT_KIND_FILE then
                    goto .fail
                end
                t1 = mem64[t0 + sproto.ObjectInfo.size_bytes]
                if t1 <u 64 then
                    goto .fail
                end
                movi @a4, BUILD_MAX_IMG_BYTES
                if t1 >u a4 then
                    movi @t0, err.ERR_RANGE
                    mem64[stack + frame.err_st] = t0
                    goto .fail
                end
                mem64[stack + frame.fsize] = t1

                // Align up to 4 KiB page size
                t1 += 4095
                movi @t0, typ.PAGE_MASK
                t1 &= t0
                mem64[stack + frame.aln] = t1

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                addr_stack @t1, frame.oinfo
                a2 = mem64[t1 + sproto.ObjectInfo.object_id]
                addr_stack @a3, frame.vtmp
                invoke storage.map_file_as_memory
                if r0 ~= err.OK then
                    mem64[stack + frame.err_st] = r0
                    goto .fail
                end
                fvmo = mem64[stack + frame.vtmp]

                movi @a0, proto.HANDLE_SELF_SPACE
                a1 = 0
                a2 := fvmo
                a3 = 0
                a4 = mem64[stack + frame.aln]
                a5 = mm.VM_PROT_READ
                invoke usys.u_sys_vm_map
                if r1 ~= err.OK then
                    mem64[stack + frame.err_st] = r1
                    goto .fail
                end
                src_va := r0

                a0 = sc.SYS_VMOBJ_CREATE
                movi @a1, proto.HANDLE_SELF_JOB
                a2 = mem64[stack + frame.aln]
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    mem64[stack + frame.err_st] = r1
                    goto .fail
                end
                exec_vmo := r0

                movi @a0, proto.HANDLE_SELF_SPACE
                a1 = 0
                a2 := exec_vmo
                a3 = 0
                a4 = mem64[stack + frame.aln]
                a5 = mm.VM_PROT_READ | mm.VM_PROT_WRITE
                invoke usys.u_sys_vm_map
                if r1 ~= err.OK then
                    mem64[stack + frame.err_st] = r1
                    goto .fail
                end
                dst_va := r0

                a0 := dst_va
                a1 := src_va
                a2 = mem64[stack + frame.fsize]
                invoke mem.copy

                a0 = sc.SYS_VM_UNMAP
                movi @a1, proto.HANDLE_SELF_SPACE
                a2 := dst_va
                a3 = mem64[stack + frame.aln]
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                dst_va = 0

                a0 := fvmo
                a1 := src_va
                a2 = mem64[stack + frame.aln]
                invoke rt.free_vmo
                fvmo = 0
                src_va = 0

                a0 = sc.SYS_VMOBJ_SEAL_EXEC
                a1 := exec_vmo
                a2 = 0
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    mem64[stack + frame.err_st] = r1
                    goto .fail
                end

                mem64[out_p] = exec_vmo
                r0 = err.OK
                goto .done

            .fail:
                a0 := exec_vmo
                a1 := dst_va
                a2 = mem64[stack + frame.aln]
                invoke rt.free_vmo
                a0 := fvmo
                a1 := src_va
                a2 = mem64[stack + frame.aln]
                invoke rt.free_vmo
                r0 = mem64[stack + frame.err_st]
            .done:
            end
            ret
        end

    // build_args_vmo(arg0=mode(0=sapphire build, 1=sapphire check, 2=hydro compile), arg1=leaf_p, arg2=leaf_n, arg3=out_vmo) -> ret0=err
    // Builds sealed RO 4 KiB H_TC_ARGS_VMO (u64 argc + NUL-packed UTF-8 argv strings).
    align 4
    build_args_vmo:
        do
            let mode @ abi.s0, leaf_p @ abi.s1, leaf_n @ abi.s2, vmo_h @ abi.s3, va @ abi.s4, off @ abi.s5
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1
            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, abi.s5, locals(out_p: u64, stem_n: u64, err_st: i64), align 16
                mode := a0
                leaf_p := a1
                leaf_n := a2
                mem64[stack + frame.out_p] = a3
                vmo_h = 0
                va = 0
                t0 = 0
                mem64[a3] = t0

                if leaf_n == 0 then
                    movi @r0, err.ERR_INVAL
                    goto .done
                end
                if leaf_n >u 240 then
                    movi @r0, err.ERR_RANGE
                    goto .done
                end

                // Compute stem length by stripping last '.' extension
                t0 := leaf_n
                t1 := leaf_n
                while t0 >u 0 do
                    t0 -= 1
                    a0 = mem8[leaf_p + t0]
                    if a0 == '.' then
                        if t0 >u 0 then
                            t1 := t0
                        end
                        break
                    end
                end
                mem64[stack + frame.stem_n] = t1

                a0 = sc.SYS_VMOBJ_CREATE
                movi @a1, proto.HANDLE_SELF_JOB
                movi @a2, typ.PAGE_SIZE
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    r0 := r1
                    goto .done
                end
                vmo_h := r0

                movi @a0, proto.HANDLE_SELF_SPACE
                a1 = 0
                a2 := vmo_h
                a3 = 0
                movi @a4, typ.PAGE_SIZE
                a5 = mm.VM_PROT_READ | mm.VM_PROT_WRITE
                invoke usys.u_sys_vm_map
                if r1 ~= err.OK then
                    mem64[stack + frame.err_st] = r1
                    goto .fail
                end
                va := r0
                off = 8

                if mode == 0 then
                    // ["sapphire", "build", "--emit", "exe", "--target", <host>, "-o", "<stem>.exe", "<leaf>"]
                    t0 = 9
                    mem64[va] = t0

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_sapphire
                    a2 = 9
                    invoke mem.copy
                    off += 9

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_build
                    a2 = 6
                    invoke mem.copy
                    off += 6

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_emit
                    a2 = 7
                    invoke mem.copy
                    off += 7

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_exe
                    a2 = 4
                    invoke mem.copy
                    off += 4

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_target
                    a2 = 9
                    invoke mem.copy
                    off += 9

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_host_tgt
                    movi @a2, TC_HOST_TGT_LEN
                    invoke mem.copy
                    off += TC_HOST_TGT_LEN

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_oflag
                    a2 = 3
                    invoke mem.copy
                    off += 3

                    // "<stem>.exe\0"
                    t1 = mem64[stack + frame.stem_n]
                    a0 := va
                    a0 += off
                    a1 := leaf_p
                    a2 := t1
                    invoke mem.copy
                    t1 = mem64[stack + frame.stem_n]
                    off += t1
                    a0 := va
                    a0 += off
                    addr @a1, str_ext_exe
                    a2 = 5
                    invoke mem.copy
                    off += 5

                    // "<leaf>\0"
                    a0 := va
                    a0 += off
                    a1 := leaf_p
                    a2 := leaf_n
                    invoke mem.copy
                    off += leaf_n
                    t0 = 0
                    mem8[va + off] = t0
                elseif mode == 1 then
                    // ["sapphire", "check", "--contracts", "--target", "sysv_x64,aapcs64", "<leaf>"]
                    t0 = 6
                    mem64[va] = t0

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_sapphire
                    a2 = 9
                    invoke mem.copy
                    off += 9

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_check
                    a2 = 6
                    invoke mem.copy
                    off += 6

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_contracts
                    a2 = 12
                    invoke mem.copy
                    off += 12

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_target
                    a2 = 9
                    invoke mem.copy
                    off += 9

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_both_tgt
                    a2 = 17
                    invoke mem.copy
                    off += 17

                    a0 := va
                    a0 += off
                    a1 := leaf_p
                    a2 := leaf_n
                    invoke mem.copy
                    off += leaf_n
                    t0 = 0
                    mem8[va + off] = t0
                else
                    // ["hydro", "compile", "-t", "portable", "<leaf>", "-o", "<stem>.asm"]
                    t0 = 7
                    mem64[va] = t0

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_hydro
                    a2 = 6
                    invoke mem.copy
                    off += 6

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_compile
                    a2 = 8
                    invoke mem.copy
                    off += 8

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_tflag
                    a2 = 3
                    invoke mem.copy
                    off += 3

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_portable
                    a2 = 9
                    invoke mem.copy
                    off += 9

                    a0 := va
                    a0 += off
                    a1 := leaf_p
                    a2 := leaf_n
                    invoke mem.copy
                    off += leaf_n
                    t0 = 0
                    mem8[va + off] = t0
                    off += 1

                    a0 := va
                    a0 += off
                    addr @a1, str_tc_oflag
                    a2 = 3
                    invoke mem.copy
                    off += 3

                    // "<stem>.asm\0"
                    t1 = mem64[stack + frame.stem_n]
                    a0 := va
                    a0 += off
                    a1 := leaf_p
                    a2 := t1
                    invoke mem.copy
                    t1 = mem64[stack + frame.stem_n]
                    off += t1
                    a0 := va
                    a0 += off
                    addr @a1, str_ext_asm
                    a2 = 5
                    invoke mem.copy
                end

                a0 = sc.SYS_VM_UNMAP
                movi @a1, proto.HANDLE_SELF_SPACE
                a2 := va
                movi @a3, typ.PAGE_SIZE
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                va = 0

                t0 = mem64[stack + frame.out_p]
                mem64[t0] = vmo_h
                r0 = err.OK
                goto .done

            .fail:
                a0 := vmo_h
                a1 := va
                movi @a2, typ.PAGE_SIZE
                invoke rt.free_vmo
                r0 = mem64[stack + frame.err_st]
            .done:
            end
            ret
        end

    // build_cleanup_handles() — unbinds and closes build_stream_rx / build_proc_h / build_job_h (zero handle leaks)
    align 4
    build_cleanup_handles:
        do
            let h @ abi.s0
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, align 16
                addr @t0, rstate
                h = mem64[t0 + RuntimeState.build_stream_rx]
                if h ~= 0 then
                    t1 = 0
                    mem64[t0 + RuntimeState.build_stream_rx] = t1
                    a1 = mem64[t0 + RuntimeState.port_h]
                    if a1 ~= 0 then
                        a0 = sc.SYS_PORT_BIND
                        a2 := h
                        a3 = 0
                        a4 = 0
                        a5 = ipc.PORT_BIND_UNBIND
                        invoke usys.u_syscall5
                    end
                    a0 := h
                    invoke close_handle_if_valid
                end

                addr @t0, rstate
                h = mem64[t0 + RuntimeState.build_proc_h]
                if h ~= 0 then
                    t1 = 0
                    mem64[t0 + RuntimeState.build_proc_h] = t1
                    a1 = mem64[t0 + RuntimeState.port_h]
                    if a1 ~= 0 then
                        a0 = sc.SYS_PORT_BIND
                        a2 := h
                        a3 = 0
                        a4 = 0
                        a5 = ipc.PORT_BIND_UNBIND
                        invoke usys.u_syscall5
                    end
                    a0 := h
                    invoke close_handle_if_valid
                end

                addr @t0, rstate
                h = mem64[t0 + RuntimeState.build_job_h]
                if h ~= 0 then
                    t1 = 0
                    mem64[t0 + RuntimeState.build_job_h] = t1
                    a0 := h
                    invoke close_handle_if_valid
                end

                addr @t0, rstate
                t1 = 0
                mem32[t0 + RuntimeState.build_active] = t1:32
            end
            ret
        end

    // stop_build() — kills in-flight build_job_h via SYS_JOB_KILL, unbinds & closes all handles immediately
    align 4
    stop_build:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, align 16
                addr @t0, rstate
                a1 = mem64[t0 + RuntimeState.build_job_h]
                if a1 ~= 0 then
                    a0 = sc.SYS_JOB_KILL
                    a2 = 0
                    a3 = 0
                    a4 = 0
                    a5 = 0
                    invoke usys.u_syscall5
                end
                invoke build_cleanup_handles
                addr @a0, code_state
                invoke core.build_on_stopped
            end
            ret
        end

    // drain_build_stream() — non-blockingly drains SYS_STREAM_READ into CodeState's bounded 64 KiB ring buffer
    align 4
    drain_build_stream:
        do
            let h @ abi.s0
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0

            frame save abi.lr, abi.s0, align 16
                addr @t0, rstate
                h = mem64[t0 + RuntimeState.build_stream_rx]
                if h == 0 then
                    goto .done
                end

            .read_more:
                a0 = sc.SYS_STREAM_READ
                a1 := h
                addr @a2, build_rx_buf
                movi @a3, 2048
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                t0 = err.ERR_AGAIN
                if r1 == t0 then
                    goto .done
                end
                if r1 ~= err.OK then
                    goto .done
                end
                if r0 == 0 then
                    goto .done
                end
                a2 := r0
                addr @a0, code_state
                addr @a1, build_rx_buf
                invoke core.build_append_bytes
                goto .read_more

            .done:
            end
            ret
        end

    // on_build_proc_terminated() — drains final output, reads exit code via SYS_PROC_FAULT_INFO, cleans up handles
    align 4
    on_build_proc_terminated:
        do
            let rc @ abi.s0
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, locals(frec: u8[tt.FaultRecord.SIZE]), align 16
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.build_active]
                if t1:32 == 0 then
                    goto .done
                end

                invoke drain_build_stream

                rc = -1
                addr @t0, rstate
                a1 = mem64[t0 + RuntimeState.build_proc_h]
                if a1 ~= 0 then
                    a0 = sc.SYS_PROC_FAULT_INFO
                    addr_stack @a2, frame.frec
                    a3 = 0
                    a4 = 0
                    a5 = 0
                    invoke usys.u_syscall5
                    if r1 == err.OK then
                        addr_stack @t0, frame.frec
                        t1:32 = mem32[t0 + tt.FaultRecord.reason]
                        if t1:32 == tt.FAULT_NONE then
                            rc = smem32[t0 + tt.FaultRecord.exit_status]
                        end
                    end
                end

                invoke build_cleanup_handles

                addr @a0, code_state
                a1:32 := rc:32
                invoke core.build_on_finished

                if rc == 0 then
                    invoke refresh_active_project_tree
                end
            .done:
            end
            ret
        end

    // start_build(arg0=check_only) — auto-saves if dirty, spawns isolated sapphire.exe / hydro.exe child Job, binds to Port
    align 4
    start_build:
        do
            let chk @ abi.s0, ch_std @ abi.s1, ch_src @ abi.s2, ch_out @ abi.s3, sjob_h @ abi.s4, proc_h @ abi.s5
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, abi.s5, locals(plen32: u32, tool: u32, mode: u32, pad0: u32, pptr: u64, plen: u64, par_p: u64, par_n: u64, leaf_p: u64, leaf_n: u64, std_oid: u64, src_oid: u64, out_oid: u64, img_vmo: u64, args_vmo: u64, st_rx: u64, st_tx: u64, pair_ends: u64[2], oinfo: u8[sproto.ObjectInfo.SIZE], quota: u8[st.JobQuotaDesc.SIZE], grants: u8[5 * st.HandleGrant.SIZE], sdesc: u8[st.ProcSpawnDesc.SIZE]), align 16
                chk:32 := a0:32
                ch_std = 0
                ch_src = 0
                ch_out = 0
                sjob_h = 0
                proc_h = 0
                t0 = 0
                mem64[stack + frame.img_vmo] = t0
                mem64[stack + frame.args_vmo] = t0
                mem64[stack + frame.st_rx] = t0
                mem64[stack + frame.st_tx] = t0

                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.build_active]
                if t1:32 ~= 0 then
                    goto .done
                end
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    addr @a0, code_state
                    addr @a1, str_no_gfs
                    a2 = STR_NO_GFS_LEN
                    invoke core.set_status
                    goto .done
                end

                // Check active file path & language
                addr @a0, code_state
                addr_stack @a1, frame.plen32
                invoke core.get_active_path
                t1:32 = mem32[stack + frame.plen32]
                if t1:32 == 0 then
                    addr @a0, code_state
                    addr @a1, str_bld_nosave
                    a2 = STR_BLD_NOSAVE_LEN
                    invoke core.set_status
                    goto .done
                end
                mem64[stack + frame.pptr] = r0
                mem64[stack + frame.plen] = t1

                addr @a0, code_state
                invoke core.active_lang
                if r0 == core.LANG_BUILD_ASM then
                    t0 = core.BUILD_TOOL_SAPPHIRE
                    mem32[stack + frame.tool] = t0:32
                    if chk ~= 0 then
                        t0 = 1
                    else
                        t0 = 0
                    end
                    mem32[stack + frame.mode] = t0:32
                elseif r0 == core.LANG_BUILD_HYDRO then
                    t0 = core.BUILD_TOOL_HYDRO
                    mem32[stack + frame.tool] = t0:32
                    t0 = 2
                    mem32[stack + frame.mode] = t0:32
                else
                    addr @a0, code_state
                    addr @a1, str_bld_unsup
                    a2 = STR_BLD_UNSUP_LEN
                    invoke core.set_status
                    goto .done
                end

                // Auto-save active tab if modified before spawning compiler (when save_before_build is enabled)
                addr @t0, code_state
                movi @t1, core.State.save_before_build
                t0 += t1
                t1 = mem8[t0]
                if t1 ~= 0 then
                    addr @a0, code_state
                    invoke core.active_is_modified
                    if r0 ~= 0 then
                        invoke gfs_save_file
                    end
                end

                // Strip slashes and split into (parent_dir, leaf_name)
                a0 = mem64[stack + frame.pptr]
                a1 = mem64[stack + frame.plen]
                invoke storage.strip_slashes
                mem64[stack + frame.pptr] = r0
                mem64[stack + frame.plen] = r1
                if r1 == 0 then
                    goto .fail_msg
                end

                a0 := r0
                a1 := r1
                invoke storage.split_parent_leaf
                // r0 = parent_len, r1 = leaf_ptr (if parent_len == 0, leaf is entire path)
                if r0 == 0 then
                    addr @t0, str_home_dir
                    mem64[stack + frame.par_p] = t0
                    t0 = 4
                    mem64[stack + frame.par_n] = t0
                    t0 = mem64[stack + frame.pptr]
                    mem64[stack + frame.leaf_p] = t0
                    t0 = mem64[stack + frame.plen]
                    mem64[stack + frame.leaf_n] = t0
                else
                    t0 = mem64[stack + frame.pptr]
                    mem64[stack + frame.par_p] = t0
                    mem64[stack + frame.par_n] = r0
                    mem64[stack + frame.leaf_p] = r1
                    t1 = mem64[stack + frame.pptr]
                    a0 = mem64[stack + frame.plen]
                    t1 += a0
                    t1 -= r1
                    mem64[stack + frame.leaf_n] = t1
                end

                // 1. Resolve System/Toolchain/std, parent dir (src/out), and optional Temp fallback
                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                addr @a3, str_std_dir
                a4 = 20
                addr_stack @a5, frame.oinfo
                invoke storage.open_path
                if r0 ~= err.OK then
                    goto .fail_notool
                end
                addr_stack @t0, frame.oinfo
                t1 = mem64[t0 + sproto.ObjectInfo.object_id]
                mem64[stack + frame.std_oid] = t1

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = 0
                a3 = mem64[stack + frame.par_p]
                a4 = mem64[stack + frame.par_n]
                addr_stack @a5, frame.oinfo
                invoke storage.open_path
                if r0 ~= err.OK then
                    goto .fail_msg
                end
                addr_stack @t0, frame.oinfo
                t1 = mem64[t0 + sproto.ObjectInfo.object_id]
                mem64[stack + frame.src_oid] = t1
                mem64[stack + frame.out_oid] = t1

                // 2. Load sealed EXE1 compiler image from /System/Toolchain/
                t0:32 = mem32[stack + frame.tool]
                if t0:32 == core.BUILD_TOOL_SAPPHIRE then
                    addr @a0, str_sapphire_exe
                    a1 = 29
                else
                    addr @a0, str_hydro_exe
                    a1 = 26
                end
                addr_stack @a2, frame.img_vmo
                invoke load_sealed_exe_from_gfs
                if r0 ~= err.OK then
                    goto .fail_notool
                end

                // 3. Build sealed RO H_TC_ARGS_VMO
                a0:32 = mem32[stack + frame.mode]
                a1 = mem64[stack + frame.leaf_p]
                a2 = mem64[stack + frame.leaf_n]
                addr_stack @a3, frame.args_vmo
                invoke build_args_vmo
                if r0 ~= err.OK then
                    goto .fail_msg
                end

                // 4. Derive scoped GFS channels: std RO, src RO, out RW (fallback to Temp if parent is RO)
                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = mem64[stack + frame.std_oid]
                movi @a3, GFS_RIGHTS_RO
                invoke storage.derive_root
                if r1 ~= err.OK then
                    goto .fail_msg
                end
                ch_std := r0

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = mem64[stack + frame.src_oid]
                movi @a3, GFS_RIGHTS_RO
                invoke storage.derive_root
                if r1 ~= err.OK then
                    goto .fail_msg
                end
                ch_src := r0

                movi @a0, HANDLE_STORAGE_DIR
                addr @a1, rstate
                a1 += RuntimeState.fs_port_h
                a2 = mem64[stack + frame.out_oid]
                movi @a3, GFS_RIGHTS_RW
                invoke storage.derive_root
                if r1 ~= err.OK then
                    // Fallback to Temp RW if source folder is read-only
                    movi @a0, HANDLE_STORAGE_DIR
                    addr @a1, rstate
                    a1 += RuntimeState.fs_port_h
                    a2 = 0
                    addr @a3, str_temp_dir
                    a4 = 4
                    addr_stack @a5, frame.oinfo
                    invoke storage.open_path
                    if r0 ~= err.OK then
                        goto .fail_msg
                    end
                    addr_stack @t0, frame.oinfo
                    a2 = mem64[t0 + sproto.ObjectInfo.object_id]
                    movi @a0, HANDLE_STORAGE_DIR
                    addr @a1, rstate
                    a1 += RuntimeState.fs_port_h
                    movi @a3, GFS_RIGHTS_RW
                    invoke storage.derive_root
                    if r1 ~= err.OK then
                        goto .fail_msg
                    end
                end
                ch_out := r0

                // 5. Create 16 KiB ByteStream pair for H_TC_CONSOLE
                a0 = sc.SYS_STREAM_CREATE
                movi @a1, proto.HANDLE_SELF_JOB
                movi @a2, BUILD_STREAM_CAP
                a3 = 0
                addr_stack @a4, frame.pair_ends
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    goto .fail_msg
                end
                addr_stack @t0, frame.pair_ends
                t1 = mem64[t0 + 0]
                mem64[stack + frame.st_rx] = t1
                t1 = mem64[t0 + 8]
                mem64[stack + frame.st_tx] = t1

                // 6. Create isolated 64 MiB child Job (max_handles = 32)
                a0 = sc.SYS_JOB_CREATE
                movi @a1, proto.HANDLE_SELF_JOB
                a2 = 0
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    goto .fail_msg
                end
                sjob_h := r0

                addr_stack @t0, frame.quota
                movi @t1, BUILD_MEM_LIMIT
                mem64[t0 + st.JobQuotaDesc.mem_limit] = t1
                t1 = 100
                mem32[t0 + st.JobQuotaDesc.cpu_weight] = t1:32
                t1 = BUILD_MAX_HANDLES
                mem32[t0 + st.JobQuotaDesc.max_handles] = t1:32
                t1 = 0
                mem64[t0 + st.JobQuotaDesc.cpu_mask] = t1
                mem64[t0 + st.JobQuotaDesc.flags] = t1

                a0 = sc.SYS_JOB_SET_QUOTA
                a1 := sjob_h
                addr_stack @a2, frame.quota
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    goto .fail_msg
                end

                // 7. Populate HandleGrants (Slots 3..7, GRANT_MOVE)
                addr_stack @t0, frame.grants
                // Slot 3: H_TC_STD_DIR
                mem64[t0 + st.HandleGrant.src_handle] = ch_std
                t1 = 3
                mem32[t0 + st.HandleGrant.dst_slot] = t1:32
                movi @t1, CHAN_IPC_RIGHTS
                mem32[t0 + st.HandleGrant.rights_mask] = t1:32
                t1 = st.GRANT_MOVE
                mem32[t0 + st.HandleGrant.flags] = t1:32
                t1 = 0
                mem32[t0 + st.HandleGrant.pad] = t1:32

                // Slot 4: H_TC_SRC_DIR
                t0 += st.HandleGrant.SIZE
                mem64[t0 + st.HandleGrant.src_handle] = ch_src
                t1 = 4
                mem32[t0 + st.HandleGrant.dst_slot] = t1:32
                movi @t1, CHAN_IPC_RIGHTS
                mem32[t0 + st.HandleGrant.rights_mask] = t1:32
                t1 = st.GRANT_MOVE
                mem32[t0 + st.HandleGrant.flags] = t1:32
                t1 = 0
                mem32[t0 + st.HandleGrant.pad] = t1:32

                // Slot 5: H_TC_OUT_DIR
                t0 += st.HandleGrant.SIZE
                mem64[t0 + st.HandleGrant.src_handle] = ch_out
                t1 = 5
                mem32[t0 + st.HandleGrant.dst_slot] = t1:32
                movi @t1, CHAN_IPC_RIGHTS
                mem32[t0 + st.HandleGrant.rights_mask] = t1:32
                t1 = st.GRANT_MOVE
                mem32[t0 + st.HandleGrant.flags] = t1:32
                t1 = 0
                mem32[t0 + st.HandleGrant.pad] = t1:32

                // Slot 6: H_TC_CONSOLE (ByteStream write-end)
                t0 += st.HandleGrant.SIZE
                t1 = mem64[stack + frame.st_tx]
                mem64[t0 + st.HandleGrant.src_handle] = t1
                t1 = 6
                mem32[t0 + st.HandleGrant.dst_slot] = t1:32
                movi @t1, STREAM_WR_RIGHTS
                mem32[t0 + st.HandleGrant.rights_mask] = t1:32
                t1 = st.GRANT_MOVE
                mem32[t0 + st.HandleGrant.flags] = t1:32
                t1 = 0
                mem32[t0 + st.HandleGrant.pad] = t1:32

                // Slot 7: H_TC_ARGS_VMO (sealed RO VMO)
                t0 += st.HandleGrant.SIZE
                t1 = mem64[stack + frame.args_vmo]
                mem64[t0 + st.HandleGrant.src_handle] = t1
                t1 = 7
                mem32[t0 + st.HandleGrant.dst_slot] = t1:32
                movi @t1, VMO_RO_RIGHTS
                mem32[t0 + st.HandleGrant.rights_mask] = t1:32
                t1 = st.GRANT_MOVE
                mem32[t0 + st.HandleGrant.flags] = t1:32
                t1 = 0
                mem32[t0 + st.HandleGrant.pad] = t1:32

                // 8. Spawn compiler process suspended (256 KiB stack)
                addr_stack @t0, frame.sdesc
                addr_stack @t1, frame.grants
                mem64[t0 + st.ProcSpawnDesc.grants_ptr] = t1
                t1 = 5
                mem32[t0 + st.ProcSpawnDesc.grants_len] = t1:32
                t1 = st.SPAWN_SUSPENDED
                mem32[t0 + st.ProcSpawnDesc.flags] = t1:32
                t1 = 0
                mem64[t0 + st.ProcSpawnDesc.entry_arg] = t1
                movi @t1, BUILD_STACK_BYTES
                mem64[t0 + st.ProcSpawnDesc.stack_bytes] = t1
                t1 = 0
                mem64[t0 + st.ProcSpawnDesc.bootstrap_vmo] = t1
                mem64[t0 + st.ProcSpawnDesc.exception_port] = t1
                addr @t1, str_bld_proc_nm
                mem64[t0 + st.ProcSpawnDesc.name_ptr] = t1
                t1 = 10
                mem32[t0 + st.ProcSpawnDesc.name_len] = t1:32
                t1 = 0
                mem32[t0 + st.ProcSpawnDesc.pad] = t1:32

                a0 = sc.SYS_PROC_SPAWN
                a1 := sjob_h
                a2 = mem64[stack + frame.img_vmo]
                addr_stack @a3, frame.sdesc
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    goto .fail_msg
                end
                proc_h := r0
                // GRANT_MOVE handles consumed atomically on SYS_PROC_SPAWN success!
                ch_std = 0
                ch_src = 0
                ch_out = 0
                t0 = 0
                mem64[stack + frame.st_tx] = t0
                mem64[stack + frame.args_vmo] = t0

                // Close parent's reference to img_vmo immediately (child holds its own ref)
                a0 = mem64[stack + frame.img_vmo]
                invoke close_handle_if_valid
                t0 = 0
                mem64[stack + frame.img_vmo] = t0

                // 9. Bind BOTH build_stream_rx & build_proc_h onto main Port BEFORE SYS_PROC_START (race-free!)
                addr @t0, rstate
                a1 = mem64[t0 + RuntimeState.port_h]
                a0 = sc.SYS_PORT_BIND
                a2 = mem64[stack + frame.st_rx]
                a3 = ipc.SIG_READABLE | ipc.SIG_PEER_CLOSED
                a4 = KEY_BUILD_STREAM
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    goto .fail_kill
                end

                addr @t0, rstate
                a1 = mem64[t0 + RuntimeState.port_h]
                a0 = sc.SYS_PORT_BIND
                a2 := proc_h
                a3 = ipc.SIG_PROC_TERMINATED
                a4 = KEY_BUILD_PROC
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    goto .fail_kill
                end

                // 10. Commit handles to rstate and start process asynchronously!
                addr @t0, rstate
                mem64[t0 + RuntimeState.build_job_h] = sjob_h
                mem64[t0 + RuntimeState.build_proc_h] = proc_h
                t1 = mem64[stack + frame.st_rx]
                mem64[t0 + RuntimeState.build_stream_rx] = t1
                t1 = 1
                mem32[t0 + RuntimeState.build_active] = t1:32

                a0 = sc.SYS_PROC_START
                a1 := proc_h
                a2 = 0
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    invoke stop_build
                    goto .fail_msg_only
                end

                addr @a0, code_state
                a1:32 = mem32[stack + frame.tool]
                a2 = mem64[stack + frame.par_p]
                a3 = mem64[stack + frame.par_n]
                a4 = mem64[stack + frame.leaf_p]
                a5 = mem64[stack + frame.leaf_n]
                invoke core.build_on_started
                goto .done

            .fail_kill:
                a0 = sc.SYS_JOB_KILL
                a1 := sjob_h
                a2 = 0
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
            .fail_msg:
                a0 := proc_h
                invoke close_handle_if_valid
                a0 := sjob_h
                invoke close_handle_if_valid
                a0 = mem64[stack + frame.st_rx]
                invoke close_handle_if_valid
                a0 = mem64[stack + frame.st_tx]
                invoke close_handle_if_valid
                a0 = mem64[stack + frame.args_vmo]
                invoke close_handle_if_valid
                a0 = mem64[stack + frame.img_vmo]
                invoke close_handle_if_valid
                a0 := ch_out
                invoke close_handle_if_valid
                a0 := ch_src
                invoke close_handle_if_valid
                a0 := ch_std
                invoke close_handle_if_valid
            .fail_msg_only:
                addr @a0, code_state
                addr @a1, str_bld_err
                a2 = STR_BLD_ERR_LEN
                invoke core.set_status
                goto .done

            .fail_notool:
                a0 = mem64[stack + frame.img_vmo]
                invoke close_handle_if_valid
                addr @a0, code_state
                addr @a1, str_bld_notool
                a2 = STR_BLD_NOTOOL_LEN
                invoke core.set_status
            .done:
            end
            ret
        end

    // open_diag_file() — opens clicked diagnostic file from Build Output pane and jumps to (line, col)
    align 4
    open_diag_file:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0
            frame save abi.lr, locals(plen: u32), align 16
                addr @a0, code_state
                addr_stack @a1, frame.plen
                invoke core.get_diag_target
                a0 := r0
                a1:32 = mem32[stack + frame.plen]
                a2 = 1
                invoke gfs_load_path
                if r0 ~= 0 then
                    addr @a0, code_state
                    invoke core.apply_pending_diag_jump
                else
                    addr @a0, code_state
                    addr @a1, str_open_err
                    a2 = STR_OPEN_ERR_LEN
                    invoke core.set_status
                end
            end
            ret
        end

    // dispatch_outcome(action, aux, press_serial)
    align 4
    dispatch_outcome:
        do
            let act @ abi.s0, aux_v @ abi.s1, pser @ abi.s2, sel_len @ abi.s3
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, locals(iout: u8[core.Outcome.SIZE]), align 16
                act:32 := a0:32
                aux_v:32 := a1:32
                pser:32 := a2:32

                if act:32 == core.ACTION_CLOSE then
                    invoke close_picker_window
                    invoke close_prefs_window
                    invoke stop_build
                    movi @a0, proto.HANDLE_WINDOW
                    invoke window.close
                    addr @t0, rstate
                    t1 = 1
                    mem32[t0 + RuntimeState.should_exit] = t1:32
                elseif act:32 == core.ACTION_TOGGLE_MAX then
                    movi @a0, proto.HANDLE_WINDOW
                    a1 = proto.REQUEST_TOGGLE_MAX
                    invoke window.request_state
                elseif act:32 == core.ACTION_MINIMIZE then
                    movi @a0, proto.HANDLE_WINDOW
                    a1 = proto.REQUEST_MINIMIZE
                    invoke window.request_state
                elseif act:32 == core.ACTION_BEGIN_MOVE then
                    movi @a0, proto.HANDLE_WINDOW
                    a1 := pser
                    invoke window.begin_move
                elseif act:32 == core.ACTION_BEGIN_RESIZE then
                    movi @a0, proto.HANDLE_WINDOW
                    a1 := pser
                    a2 := aux_v
                    invoke window.begin_resize
                elseif act:32 == core.ACTION_SAVE then
                    invoke gfs_save_file
                    if r0 ~= 0 then
                        movi @a0, proto.HANDLE_WINDOW
                        invoke window.close
                        addr @t0, rstate
                        t1 = 1
                        mem32[t0 + RuntimeState.should_exit] = t1:32
                    end
                elseif act:32 == core.ACTION_RELOAD then
                    invoke do_reload
                elseif act:32 == core.ACTION_CLIPBOARD_COPY then
                    addr @a0, code_state
                    invoke core.selection_length
                    sel_len := r0
                    if sel_len ~= 0 then
                        if aux_v ~= 0 then
                            // Cut: refuse destructive deletion if > 1024 B (window.clipboard_set inline cap) or read-only!
                            addr @a0, code_state
                            invoke core.active_is_read_only
                            if r0 ~= 0 then
                                addr @a0, code_state
                                addr @a1, str_ro_file
                                a2 = STR_RO_FILE_LEN
                                invoke core.set_status
                                goto .done_act
                            end
                            movi @t0, 1024
                            if sel_len >u t0 then
                                addr @a0, code_state
                                addr @a1, str_cut_limit
                                a2 = STR_CUT_LIM_LEN
                                invoke core.set_status
                                goto .done_act
                            end
                        end
                        addr @a0, code_state
                        addr @a1, clip_buf
                        movi @a2, 1024
                        invoke core.copy_selection
                        if r0 ~= 0 then
                            a2 := r0
                            movi @a0, proto.HANDLE_WINDOW
                            addr @a1, clip_buf
                            invoke window.clipboard_set
                            if aux_v ~= 0 then
                                addr @a0, code_state
                                invoke core.cut_delete_selection
                            else
                                movi @t0, 1024
                                if sel_len >u t0 then
                                    addr @a0, code_state
                                    addr @a1, str_copy_limit
                                    a2 = STR_COPY_LIM_LEN
                                    invoke core.set_status
                                end
                            end
                        end
                    end
                elseif act:32 == core.ACTION_CLIPBOARD_PASTE then
                    movi @a0, proto.HANDLE_WINDOW
                    invoke window.clipboard_get
                elseif act:32 == core.ACTION_OPEN_TREE_FILE then
                    a0 := aux_v
                    invoke open_tree_file
                elseif act:32 == core.ACTION_OPEN_PATH then
                    invoke open_path_file
                elseif act:32 == core.ACTION_RUN_BUILD then
                    a0 := aux_v
                    invoke start_build
                elseif act:32 == core.ACTION_STOP_BUILD then
                    invoke stop_build
                elseif act:32 == core.ACTION_OPEN_DIAG_FILE then
                    invoke open_diag_file
                elseif act:32 == core.ACTION_OPEN_FOLDER then
                    invoke open_folder_bar
                elseif act:32 == core.ACTION_TOGGLE_TREE_DIR then
                    a0 := aux_v
                    invoke gfs_toggle_tree_dir
                elseif act:32 == core.ACTION_NEW_WINDOW then
                    invoke spawn_new_window
                elseif act:32 == core.ACTION_SAVE_PREFS then
                    invoke save_user_settings
                    a0 = plugins.EV_THEME_CHANGE
                    invoke emit_plugin_event
                    addr @t0, rstate
                    t1 = mem64[t0 + RuntimeState.prefs_win_ch]
                    if t1 ~= 0 then
                        addr @t0, prefs_state
                        a0 = 1
                        mem32[t0 + core.PrefsState.dirty] = a0:32
                    end
                    invoke sync_picker_palette
                elseif act:32 == core.ACTION_OPEN_PREFS then
                    invoke open_prefs_window
                elseif act:32 == core.ACTION_PICK_FILE then
                    a0 = fpick.PICK_OPEN_FILE
                    invoke open_picker_window
                elseif act:32 == core.ACTION_PICK_FOLDER then
                    a0 = fpick.PICK_OPEN_FOLDER
                    invoke open_picker_window
                elseif act:32 == core.ACTION_PICK_SAVE_AS then
                    a0 = fpick.PICK_SAVE_FILE
                    invoke open_picker_window
                elseif act:32 == core.ACTION_RUN_PLUGIN_CMD then
                    a0 := aux_v
                    invoke run_plugin_command
                elseif act:32 == core.ACTION_RELOAD_PLUGINS then
                    invoke reload_plugins
                    addr @a0, code_state
                    addr @a1, str_plug_ok
                    a2 = STR_PLUG_OK_LEN
                    invoke core.set_status
                elseif act:32 == core.ACTION_TRIGGER_COMPLETE then
                    invoke intel_do_complete
                elseif act:32 == core.ACTION_GOTO_DEF then
                    invoke intel_refresh_active
                    addr @a0, code_state
                    addr_stack @a1, frame.iout
                    invoke core.intel_run_goto_def
                    addr_stack @t0, frame.iout
                    t1:32 = mem32[t0 + core.Outcome.action]
                    if t1:32 == core.ACTION_OPEN_INTEL_LOC then
                        invoke open_intel_loc
                    end
                elseif act:32 == core.ACTION_FIND_REFS then
                    invoke intel_refresh_active
                    invoke usys.u_clock_monotonic
                    a1 := r0
                    addr @a0, code_state
                    invoke core.intel_run_find_refs
                elseif act:32 == core.ACTION_WORKSPACE_SYMS then
                    invoke usys.u_clock_monotonic
                    a1 := r0
                    addr @a0, code_state
                    invoke core.intel_run_workspace_syms
                elseif act:32 == core.ACTION_FORMAT_DOC then
                    invoke intel_do_format
                elseif act:32 == core.ACTION_RENAME_SYMBOL then
                    invoke intel_do_rename
                elseif act:32 == core.ACTION_OPEN_INTEL_LOC then
                    invoke open_intel_loc
                end
            .done_act:
            end
            ret
        end

    // handle_window_event(buf_ptr, blen, rx_handle)
    align 4
    handle_window_event:
        do
            let bufp @ abi.s0, blen @ abi.s1, kind @ abi.s2, rxh @ abi.s3
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, locals(out: u8[core.Outcome.SIZE], new_va: u64, new_mlen: u64), align 16
                bufp := a0
                blen := a1
                rxh := a2
                if blen <u proto.Header.SIZE then
                    goto .done
                end
                kind = mem16[bufp + proto.Header.kind]

                if kind == proto.EVENT_CONFIGURED then
                    if blen <u proto.ConfigureEvent.SIZE then
                        goto .done
                    end
                    addr @t0, rstate
                    t1:32 = mem32[bufp + proto.Header.serial]
                    mem32[t0 + RuntimeState.config_serial] = t1:32
                    t1:32 = mem32[bufp + proto.Header.aux]
                    if t1:32 ~= 0 then
                        mem32[t0 + RuntimeState.main_surface_id] = t1:32
                    end

                    movi @a0, proto.HANDLE_WINDOW
                    a1:32 = mem32[bufp + proto.Header.serial]
                    invoke window.ack_configure

                    invoke usys.u_clock_monotonic
                    a3 := r0
                    addr @a0, code_state
                    a1 := bufp
                    addr @t0, render_res
                    a2 = mem64[t0 + core.RenderResources.fonts]
                    invoke core.configure

                    addr @a0, rstate
                    movi @a1, proto.HANDLE_WINDOW
                    a2:32 = mem32[bufp + proto.ConfigureEvent.native_width]
                    a3:32 = mem32[bufp + proto.ConfigureEvent.native_height]
                    a4 = 64
                    a5 = 64
                    invoke rt.ensure_pool_size

                    addr @t0, rstate
                    t1 = mem64[t0 + RuntimeState.prefs_win_ch]
                    if t1 ~= 0 then
                        addr @t0, prefs_state
                        a0 = 1
                        mem32[t0 + core.PrefsState.dirty] = a0:32
                    end
                    invoke sync_picker_palette

                elseif kind == proto.EVENT_FRAME_SHOWN then
                    addr @a0, rstate
                    a1:32 = mem32[bufp + proto.Header.serial]
                    invoke rt.pool_on_frame_shown_serial

                elseif kind == proto.EVENT_BUFFER_RELEASED then
                    addr @a0, rstate
                    invoke rt.retire_old_pool

                elseif kind == proto.EVENT_FOCUS then
                    addr @a0, code_state
                    a1:32 = mem32[bufp + proto.Header.aux]
                    invoke core.set_focus
                    t0:32 = mem32[bufp + proto.Header.aux]
                    if t0:32 == 0 then
                        addr @t0, code_state
                        movi @t1, core.State.auto_save_on_blur
                        t0 += t1
                        t1 = mem8[t0]
                        if t1 ~= 0 then
                            invoke auto_save_dirty_tabs
                        end
                    end

                elseif kind == proto.EVENT_POINTER then
                    if blen <u proto.PointerEvent.SIZE then
                        goto .done
                    end
                    invoke usys.u_clock_monotonic
                    a3 := r0
                    addr @a0, code_chrome
                    addr @a1, code_state
                    a2 := bufp
                    addr_stack @a4, frame.out
                    invoke cchrome.on_pointer
                    if r0 == 0 then
                        invoke usys.u_clock_monotonic
                        a2 := r0
                        addr @a0, code_state
                        a1 := bufp
                        addr_stack @a3, frame.out
                        invoke core.on_pointer
                    end

                    addr_stack @t0, frame.out
                    a0:32 = mem32[t0 + core.Outcome.action]
                    a1:32 = mem32[t0 + core.Outcome.aux]
                    a2:32 = mem32[bufp + proto.PointerEvent.press_serial]
                    invoke dispatch_outcome

                elseif kind == proto.EVENT_KEY then
                    if blen <u proto.KeyEvent.SIZE then
                        goto .done
                    end
                    invoke usys.u_clock_monotonic
                    a3 := r0
                    addr @a0, code_chrome
                    addr @a1, code_state
                    a2 := bufp
                    addr_stack @a4, frame.out
                    invoke cchrome.on_key
                    if r0 == 0 then
                        addr @a0, code_state
                        a1 := bufp
                        addr_stack @a2, frame.out
                        invoke core.on_key
                    end

                    addr_stack @t0, frame.out
                    a0:32 = mem32[t0 + core.Outcome.action]
                    a1:32 = mem32[t0 + core.Outcome.aux]
                    a2 = 0
                    invoke dispatch_outcome

                elseif kind == proto.EVENT_CLIPBOARD_DATA then
                    if blen >u proto.Header.SIZE then
                        t0 := blen
                        t0 -= proto.Header.SIZE
                        t1:32 = mem32[bufp + proto.Header.aux]
                        if t1 <u t0 then
                            t0 := t1
                        end
                        if t0 ~= 0 then
                            addr @a0, code_state
                            a1 := bufp
                            a1 += proto.Header.SIZE
                            a2 := t0
                            invoke core.paste_text
                        end
                    end

                elseif kind == proto.EVENT_DROP then
                    if blen >=u proto.DropEvent.SIZE then
                        t0:32 = mem32[bufp + proto.DropEvent.kind]
                        if t0:32 == 2 then
                            t1:32 = mem32[bufp + proto.DropEvent.payload_len]
                            if t1:32 ~= 0 then
                                if t1:32 <=u 255 then
                                    t0 := blen
                                    t0 -= proto.DropEvent.SIZE
                                    if t1 <=u t0 then
                                        a0 := bufp
                                        a0 += proto.DropEvent.SIZE
                                        a1 := t1
                                        invoke gfs_open_dropped_path
                                    end
                                end
                            end
                        end
                    end

                elseif kind == proto.EVENT_FONT_CHANGED then
                    if rxh ~= 0 then
                        a0 := rxh
                        movi @a1, rt.MAGIC_GLYF
                        a2 = 48
                        a3 = 1
                        addr_stack @a4, frame.new_va
                        addr_stack @a5, frame.new_mlen
                        invoke rt.map_ro_vmo_ex
                        if r0 ~= 0 then
                            a2 := r1
                            a1 := r0
                            addr @a0, font_svc
                            addr @a3, font_cache
                            movi @a4, FONT_CACHE_BYTES
                            invoke font.init
                            if r0 == font.OK then
                                addr @t0, rstate
                                t1 = 1
                                mem32[t0 + RuntimeState.has_fonts] = t1:32
                                addr @t0, render_res
                                addr @t1, font_svc
                                mem64[t0 + core.RenderResources.fonts] = t1

                                addr @t0, rstate
                                a1 = mem64[t0 + RuntimeState.fonts_va]
                                a2 = mem64[t0 + RuntimeState.fonts_map_len]
                                if a1 ~= 0 then
                                    if a2 ~= 0 then
                                        addr @a0, font_svc
                                        invoke font.set_fallback
                                    end
                                end

                                addr @t0, rstate
                                a0 = mem64[t0 + RuntimeState.custom_font_vmo]
                                a1 = mem64[t0 + RuntimeState.custom_font_va]
                                a2 = mem64[t0 + RuntimeState.custom_font_mlen]
                                invoke rt.free_vmo

                                addr @t0, rstate
                                mem64[t0 + RuntimeState.custom_font_vmo] = rxh
                                t1 = mem64[stack + frame.new_va]
                                mem64[t0 + RuntimeState.custom_font_va] = t1
                                t1 = mem64[stack + frame.new_mlen]
                                mem64[t0 + RuntimeState.custom_font_mlen] = t1
                                rxh = 0

                                // Mark font metrics & full editor buffer dirty so end-of-batch flush_frame recomputes metrics and repaints
                                addr @t0, code_state
                                movi @t1, core.State.font_metrics_dirty
                                t0 += t1
                                a0 = 1
                                mem8[t0] = a0
                                addr @t0, code_state
                                movi @t1, core.State.dirty_full
                                t0 += t1
                                mem32[t0] = a0:32
                            else
                                a0 := rxh
                                a1 = mem64[stack + frame.new_va]
                                a2 = mem64[stack + frame.new_mlen]
                                invoke rt.free_vmo
                                rxh = 0
                            end
                        else
                            a0 := rxh
                            a1 = 0
                            a2 = 0
                            invoke rt.free_vmo
                            rxh = 0
                        end
                    end

                elseif kind == proto.EVENT_MENU_ACTION then
                    a0:32 = mem32[bufp + proto.Header.serial]
                    a1 = 0
                    invoke dispatch_menu_action

                elseif kind == proto.EVENT_CLOSE_REQUESTED then
                    addr @a0, code_state
                    invoke core.on_close_requested
                    if r0 ~= 0 then
                        invoke close_picker_window
                        invoke close_prefs_window
                        invoke stop_build
                        movi @a0, proto.HANDLE_WINDOW
                        invoke window.close
                        addr @t0, rstate
                        t1 = 1
                        mem32[t0 + RuntimeState.should_exit] = t1:32
                    end
                end
            .done:
                if rxh ~= 0 then
                    a0 := rxh
                    a1 = 0
                    a2 = 0
                    invoke rt.free_vmo
                end
            end
            ret
        end

    // publish_global_menu() — registers Code's native macOS-style Global Menu ("GMNU" v1)
    align 4
    publish_global_menu:
        do
            let b @ abi.s0
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, t0 @ abi.t0
            frame save abi.lr, abi.s0, align 16
                addr @b, gm_builder
                addr @t0, gm_secs
                mem64[b + gmenu.MenuBuilder.sections_ptr] = t0
                t0 = 8
                mem32[b + gmenu.MenuBuilder.sections_cap] = t0:32
                addr @t0, gm_items
                mem64[b + gmenu.MenuBuilder.items_ptr] = t0
                t0 = 64
                mem32[b + gmenu.MenuBuilder.items_cap] = t0:32
                addr @t0, gm_strs
                mem64[b + gmenu.MenuBuilder.strings_ptr] = t0
                t0 = 2048
                mem32[b + gmenu.MenuBuilder.strings_cap] = t0:32
                a0 := b
                invoke gmenu.builder_reset

                // 1. Code (bold primary app menu)
                a0 := b
                addr @a1, sm_code
                a2 = 4
                a3 = proto.MENU_SEC_APP_TITLE
                invoke gmenu.builder_begin_menu
                a0 := b
                a1 = proto.MENU_ACT_ABOUT
                addr @a2, sm_about
                a3 = 10
                a4 = 0
                movi @a5, (proto.MENU_ITEM_ENABLED << 32)
                invoke gmenu.builder_add_item
                a0 := b
                invoke gmenu.builder_add_separator
                a0 := b
                a1 = proto.MENU_ACT_PREFERENCES
                addr @a2, sm_prefs
                a3 = 14
                addr @a4, sm_sc_prefs
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                invoke gmenu.builder_add_separator
                a0 := b
                a1 = proto.MENU_ACT_QUIT
                addr @a2, sm_quit
                a3 = 9
                addr @a4, sm_sc_quit
                movi @a5, (((proto.MENU_ITEM_ENABLED | proto.MENU_ITEM_DESTRUCTIVE) << 32) | 6)
                invoke gmenu.builder_add_item

                // 2. File
                a0 := b
                addr @a1, sm_file
                a2 = 4
                a3 = 0
                invoke gmenu.builder_begin_menu
                a0 := b
                a1 = proto.MENU_ACT_NEW_TAB
                addr @a2, sm_new
                a3 = 8
                addr @a4, sm_sc_new
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_OPEN
                addr @a2, sm_open
                a3 = 12
                addr @a4, sm_sc_open
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 1
                addr @a2, sm_openf
                a3 = 14
                addr @a4, sm_sc_openf
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 12)
                invoke gmenu.builder_add_item
                a0 := b
                invoke gmenu.builder_add_separator
                a0 := b
                a1 = proto.MENU_ACT_SAVE
                addr @a2, sm_save
                a3 = 4
                addr @a4, sm_sc_save
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_SAVE_AS
                addr @a2, sm_saveas
                a3 = 10
                addr @a4, sm_sc_saveas
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 12)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_REFRESH
                addr @a2, sm_reload
                a3 = 11
                addr @a4, sm_sc_reload
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                invoke gmenu.builder_add_separator
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 2
                addr @a2, sm_clstab
                a3 = 9
                addr @a4, sm_sc_clstab
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_CLOSE_WINDOW
                addr @a2, sm_clswin
                a3 = 12
                a4 = 0
                movi @a5, (proto.MENU_ITEM_ENABLED << 32)
                invoke gmenu.builder_add_item

                // 3. Edit
                a0 := b
                addr @a1, sm_edit
                a2 = 4
                a3 = 0
                invoke gmenu.builder_begin_menu
                a0 := b
                a1 = proto.MENU_ACT_UNDO
                addr @a2, sm_undo
                a3 = 4
                addr @a4, sm_sc_undo
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_REDO
                addr @a2, sm_redo
                a3 = 4
                addr @a4, sm_sc_redo
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 12)
                invoke gmenu.builder_add_item
                a0 := b
                invoke gmenu.builder_add_separator
                a0 := b
                a1 = proto.MENU_ACT_CUT
                addr @a2, sm_cut
                a3 = 3
                addr @a4, sm_sc_cut
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_COPY
                addr @a2, sm_copy
                a3 = 4
                addr @a4, sm_sc_copy
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_PASTE
                addr @a2, sm_paste
                a3 = 5
                addr @a4, sm_sc_paste
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_SELECT_ALL
                addr @a2, sm_selall
                a3 = 10
                addr @a4, sm_sc_selall
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                invoke gmenu.builder_add_separator
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 3
                addr @a2, sm_dup
                a3 = 14
                addr @a4, sm_sc_dup
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 4
                addr @a2, sm_cmt
                a3 = 14
                addr @a4, sm_sc_cmt
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                invoke gmenu.builder_add_separator
                a0 := b
                a1 = proto.MENU_ACT_FIND
                addr @a2, sm_find
                a3 = 7
                addr @a4, sm_sc_find
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 5
                addr @a2, sm_repl
                a3 = 17
                addr @a4, sm_sc_repl
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 6
                addr @a2, sm_goto
                a3 = 13
                addr @a4, sm_sc_goto
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item

                // 4. View
                a0 := b
                addr @a1, sm_view
                a2 = 4
                a3 = 0
                invoke gmenu.builder_begin_menu
                a0 := b
                a1 = proto.MENU_ACT_TOGGLE_SIDEBAR
                addr @a2, sm_side
                a3 = 14
                addr @a4, sm_sc_side
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 2)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 7
                addr @a2, sm_bldo
                a3 = 19
                addr @a4, sm_sc_bldo
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 12)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 8
                addr @a2, sm_vexp
                a3 = 18
                addr @a4, sm_sc_vexp
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                invoke gmenu.builder_add_separator
                a0 := b
                a1 = proto.MENU_ACT_ZOOM_IN
                addr @a2, sm_zin
                a3 = 7
                addr @a4, sm_sc_zin
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_ZOOM_OUT
                addr @a2, sm_zout
                a3 = 8
                addr @a4, sm_sc_zout
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_ZOOM_RESET
                addr @a2, sm_zrst
                a3 = 11
                addr @a4, sm_sc_zrst
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                invoke gmenu.builder_add_separator
                a0 := b
                a1 = proto.MENU_ACT_FULLSCREEN
                addr @a2, sm_full
                a3 = 15
                addr @a4, sm_sc_full
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 3)
                invoke gmenu.builder_add_item

                // 5. Build
                a0 := b
                addr @a1, sm_build
                a2 = 5
                a3 = 0
                invoke gmenu.builder_begin_menu
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 9
                addr @a2, sm_bldrun
                a3 = 12
                addr @a4, sm_sc_bldrun
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 10
                addr @a2, sm_diag
                a3 = 15
                addr @a4, sm_sc_diag
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 2)
                invoke gmenu.builder_add_item
                a0 := b
                invoke gmenu.builder_add_separator
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 11
                addr @a2, sm_gdef
                a3 = 16
                addr @a4, sm_sc_gdef
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 3)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 12
                addr @a2, sm_fref
                a3 = 15
                addr @a4, sm_sc_fref
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 9)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_CUSTOM_BASE + 13
                addr @a2, sm_ren
                a3 = 13
                addr @a4, sm_sc_ren
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 2)
                invoke gmenu.builder_add_item

                // 6. Window
                a0 := b
                addr @a1, sm_win
                a2 = 6
                a3 = 0
                invoke gmenu.builder_begin_menu
                a0 := b
                a1 = proto.MENU_ACT_MINIMIZE
                addr @a2, sm_min
                a3 = 8
                addr @a4, sm_sc_min
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 6)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_ZOOM_WINDOW
                addr @a2, sm_max
                a3 = 18
                a4 = 0
                movi @a5, (proto.MENU_ITEM_ENABLED << 32)
                invoke gmenu.builder_add_item
                a0 := b
                a1 = proto.MENU_ACT_CLOSE_WINDOW
                addr @a2, sm_clswin
                a3 = 12
                a4 = 0
                movi @a5, (proto.MENU_ITEM_ENABLED << 32)
                invoke gmenu.builder_add_item

                // 7. Help
                a0 := b
                addr @a1, sm_help
                a2 = 4
                a3 = 0
                invoke gmenu.builder_begin_menu
                a0 := b
                a1 = proto.MENU_ACT_HELP
                addr @a2, sm_codehelp
                a3 = 9
                addr @a4, sm_sc_help
                movi @a5, ((proto.MENU_ITEM_ENABLED << 32) | 2)
                invoke gmenu.builder_add_item

                a0 := b
                addr @a1, gm_out
                movi @a2, 4096
                invoke gmenu.builder_finish
                if r0 >u 0 then
                    addr @t0, rstate
                    mem32[t0 + RuntimeState.gm_len] = r0:32
                    a2 := r0
                    movi @a0, proto.HANDLE_WINDOW
                    addr @a1, gm_out
                    invoke window.set_menu
                end
            end
            ret
        end

    // close_prefs_window() — cleanly unbinds/closes ONLY prefs_win_ch and frees its SurfacePool VMO
    align 4
    close_prefs_window:
        do
            let pch @ abi.s0
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let t0 @ abi.t0, t1 @ abi.t1

            addr @t0, rstate
            t1 = mem64[t0 + RuntimeState.prefs_win_ch]
            if t1 == 0 then
                ret
            end

            frame save abi.lr, abi.s0, align 16
                pch := t1
                t1 = 0
                mem64[t0 + RuntimeState.prefs_win_ch] = t1
                mem32[t0 + RuntimeState.prefs_cfg_ser] = t1:32

                a0 := pch
                invoke window.close

                a0 = sc.SYS_HANDLE_CLOSE
                a1 := pch
                a2 = 0
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5

                addr @t0, rstate
                a0 = mem64[t0 + RuntimeState.prefs_pool + rt.SurfacePool.vmo_h]
                a1 = mem64[t0 + RuntimeState.prefs_pool + rt.SurfacePool.vmo_va]
                a2 = mem64[t0 + RuntimeState.prefs_pool + rt.SurfacePool.vmo_bytes]
                invoke rt.free_vmo

                addr @a0, rstate
                a0 += RuntimeState.prefs_pool
                invoke rt.retire_old_pool

                addr @a0, rstate
                a0 += RuntimeState.prefs_pool
                movi @a1, rt.SurfacePool.SIZE
                invoke mem.zero
            end
            ret
        end

    // open_prefs_window() — lazy singleton: activates existing prefs_win_ch or creates a fresh 500x440 window
    align 4
    open_prefs_window:
        do
            let pch @ abi.s0
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, align 16
                addr @t0, rstate
                t1 = mem64[t0 + RuntimeState.prefs_win_ch]
                if t1 ~= 0 then
                    // Singleton invariant: activate/restore existing window instead of spawning duplicate
                    a0 := t1
                    a1 = proto.REQUEST_RESTORE
                    invoke window.request_state
                    goto .done
                end

                movi @a0, proto.HANDLE_WINDOW
                invoke window.create_window
                if r1 ~= err.OK then
                    goto .done
                end
                if r0 == 0 then
                    goto .done
                end
                pch := r0

                addr @t0, rstate
                mem64[t0 + RuntimeState.prefs_win_ch] = pch
                t1 = 0
                mem32[t0 + RuntimeState.prefs_cfg_ser] = t1:32

                addr @a0, rstate
                a0 += RuntimeState.prefs_pool
                movi @a1, rt.SurfacePool.SIZE
                invoke mem.zero

                addr @a0, prefs_state
                addr @a1, code_state
                invoke core.prefs_init

                // Bind prefs_win_ch to master Port under distinct KEY_PREFS_WIN
                addr @t0, rstate
                a1 = mem64[t0 + RuntimeState.port_h]
                a0 = sc.SYS_PORT_BIND
                a2 := pch
                a3 = ipc.SIG_READABLE | ipc.SIG_PEER_CLOSED
                a4 = KEY_PREFS_WIN
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    invoke close_prefs_window
                    goto .done
                end

                // Open 760x560 resizable pure-CSD "Code Preferences" window
                addr @a1, open_req
                a0 = 0
                t0 = 0
                while a0 <u proto.OpenRequest.SIZE do
                    mem64[a1 + a0] = t0
                    a0 += 8
                end
                t0 = proto.ROLE_WINDOW
                mem32[a1 + proto.OpenRequest.role] = t0:32
                t0 = 6
                mem32[a1 + proto.OpenRequest.corner_radius] = t0:32
                t0 = 760
                mem32[a1 + proto.OpenRequest.width] = t0:32
                t0 = 560
                mem32[a1 + proto.OpenRequest.height] = t0:32
                t0 = 640
                mem32[a1 + proto.OpenRequest.min_width] = t0:32
                t0 = 460
                mem32[a1 + proto.OpenRequest.min_height] = t0:32
                t0 = proto.FLAG_RESIZABLE | proto.FLAG_MAXIMIZABLE | proto.FLAG_CLOSABLE | proto.FLAG_PREMUL_ALPHA | proto.FLAG_ROUNDED_CLIP
                mem32[a1 + proto.OpenRequest.surface_flags] = t0:32
                t0 = 16
                mem32[a1 + proto.OpenRequest.title_len] = t0:32
                t0 = 9
                mem32[a1 + proto.OpenRequest.app_id_len] = t0:32

                addr @a2, str_prefs_title
                a3 := a1
                a3 += proto.OpenRequest.title
                a0 = 0
                while a0 <u 16 do
                    t0 = mem8[a2 + a0]
                    mem8[a3 + a0] = t0
                    a0 += 1
                end

                addr @a2, str_app_id
                a3 := a1
                a3 += proto.OpenRequest.app_id
                a0 = 0
                while a0 <u 9 do
                    t0 = mem8[a2 + a0]
                    mem8[a3 + a0] = t0
                    a0 += 1
                end

                a0 := pch
                invoke window.open

                // Share Code's Global Menu with the Preferences window while focused
                addr @t0, rstate
                a2:32 = mem32[t0 + RuntimeState.gm_len]
                if a2:32 >u 0 then
                    a0 := pch
                    addr @a1, gm_out
                    invoke window.set_menu
                end
            .done:
            end
            ret
        end

    // flush_prefs_frame() — independent 1-frame-in-flight presentation for prefs_win_ch
    align 4
    flush_prefs_frame:
        do
            let slot_i @ abi.s0, now_ns @ abi.s1, pch @ abi.s2
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            addr @t0, rstate
            t1 = mem64[t0 + RuntimeState.prefs_win_ch]
            if t1 == 0 then
                ret
            end
            a0 = mem64[t0 + RuntimeState.prefs_pool + rt.SurfacePool.vmo_va]
            if a0 == 0 then
                ret
            end

            frame save abi.lr, abi.s0, abi.s1, abi.s2, locals(surf: u8[blit.BlitSurface.SIZE]), align 16
                pch := t1
                addr @a0, code_prefs
                addr @a1, prefs_state
                addr @a2, code_state
                addr @t0, render_res
                a3 = mem64[t0 + core.RenderResources.fonts]
                invoke cchrome.prefs_sync

                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.prefs_pool + rt.SurfacePool.fresh_pool]
                if t1:32 ~= 0 then
                    addr @t0, prefs_state
                    a0 = 1
                    mem32[t0 + core.PrefsState.dirty] = a0:32
                else
                    addr @a0, code_prefs
                    addr @a1, prefs_state
                    invoke cchrome.prefs_needs_repaint
                    if r0 == 0 then
                        goto .done
                    end
                end

                invoke usys.u_clock_monotonic
                now_ns := r0
                addr @a0, rstate
                a0 += RuntimeState.prefs_pool
                a1 := now_ns
                invoke rt.pool_can_present
                if r0 == 0 then
                    goto .done
                end

                addr @a0, rstate
                a0 += RuntimeState.prefs_pool
                invoke rt.pool_acquire_back_slot
                if r1 == 0 then
                    goto .done
                end
                slot_i := r0

                addr @t0, rstate
                a1 := r1
                a2:32 = mem32[t0 + RuntimeState.prefs_pool + rt.SurfacePool.native_w]
                a3:32 = mem32[t0 + RuntimeState.prefs_pool + rt.SurfacePool.native_h]
                a4 := a2
                addr_stack @a0, frame.surf
                invoke blit.surface_init

                addr @a0, code_prefs
                addr @a1, prefs_state
                addr_stack @a2, frame.surf
                addr @a3, render_res
                invoke cchrome.prefs_paint

                addr @a0, rstate
                a3:32 = mem32[a0 + RuntimeState.prefs_cfg_ser]
                a0 += RuntimeState.prefs_pool
                a1 := pch
                a2:32 := slot_i:32
                a4 = 0
                a5 = 0
                invoke rt.pool_present
                if r0 ~= err.OK then
                    addr @t0, prefs_state
                    a0 = 1
                    mem32[t0 + core.PrefsState.dirty] = a0:32
                end
            .done:
            end
            ret
        end

    // dispatch_menu_action(action_id, from_prefs_win)
    align 4
    dispatch_menu_action:
        do
            let act_id @ abi.s0, from_prefs @ abi.s1
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, locals(out: u8[core.Outcome.SIZE]), align 16
                act_id:32 := a0:32
                from_prefs:32 := a1:32

                if act_id:32 == proto.MENU_ACT_QUIT then
                    invoke close_picker_window
                    invoke close_prefs_window
                    invoke stop_build
                    movi @a0, proto.HANDLE_WINDOW
                    invoke window.close
                    addr @t0, rstate
                    t1 = 1
                    mem32[t0 + RuntimeState.should_exit] = t1:32
                elseif act_id:32 == proto.MENU_ACT_CLOSE_WINDOW then
                    if from_prefs:32 ~= 0 then
                        invoke close_prefs_window
                    else
                        addr @a0, code_state
                        invoke core.on_close_requested
                        if r0 ~= 0 then
                            invoke close_picker_window
                            invoke close_prefs_window
                            invoke stop_build
                            movi @a0, proto.HANDLE_WINDOW
                            invoke window.close
                            addr @t0, rstate
                            t1 = 1
                            mem32[t0 + RuntimeState.should_exit] = t1:32
                        end
                    end
                elseif act_id:32 == proto.MENU_ACT_PREFERENCES then
                    invoke open_prefs_window
                elseif act_id:32 == proto.MENU_ACT_MINIMIZE then
                    if from_prefs:32 ~= 0 then
                        addr @t0, rstate
                        a0 = mem64[t0 + RuntimeState.prefs_win_ch]
                        if a0 ~= 0 then
                            a1 = proto.REQUEST_MINIMIZE
                            invoke window.request_state
                        end
                    else
                        movi @a0, proto.HANDLE_WINDOW
                        a1 = proto.REQUEST_MINIMIZE
                        invoke window.request_state
                    end
                elseif act_id:32 == proto.MENU_ACT_FULLSCREEN then
                    movi @a0, proto.HANDLE_WINDOW
                    a1 = proto.REQUEST_TOGGLE_MAX
                    invoke window.request_state
                elseif act_id:32 == proto.MENU_ACT_ZOOM_WINDOW then
                    movi @a0, proto.HANDLE_WINDOW
                    a1 = proto.REQUEST_TOGGLE_MAX
                    invoke window.request_state
                else
                    invoke usys.u_clock_monotonic
                    a2 := r0
                    addr @a0, code_state
                    a1:32 := act_id:32
                    addr_stack @a3, frame.out
                    invoke core.on_menu_action

                    addr_stack @t0, frame.out
                    a0:32 = mem32[t0 + core.Outcome.action]
                    a1:32 = mem32[t0 + core.Outcome.aux]
                    a2 = 0
                    invoke dispatch_outcome
                end
            end
            ret
        end

    // handle_prefs_event(buf_ptr, blen, rx_handle)
    align 4
    handle_prefs_event:
        do
            let bufp @ abi.s0, blen @ abi.s1, kind @ abi.s2, rxh @ abi.s3, pch @ abi.s4
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, locals(out: u8[core.Outcome.SIZE]), align 16
                bufp := a0
                blen := a1
                rxh := a2
                addr @t0, rstate
                pch = mem64[t0 + RuntimeState.prefs_win_ch]
                if pch == 0 then
                    goto .done
                end
                if blen <u proto.Header.SIZE then
                    goto .done
                end
                kind = mem16[bufp + proto.Header.kind]

                if kind == proto.EVENT_CONFIGURED then
                    if blen <u proto.ConfigureEvent.SIZE then
                        goto .done
                    end
                    addr @t0, rstate
                    t1:32 = mem32[bufp + proto.Header.serial]
                    mem32[t0 + RuntimeState.prefs_cfg_ser] = t1:32

                    a0 := pch
                    a1:32 := t1:32
                    invoke window.ack_configure

                    addr @a0, prefs_state
                    addr @a1, code_state
                    a2 := bufp
                    invoke core.prefs_configure

                    addr @a0, rstate
                    a0 += RuntimeState.prefs_pool
                    a1 := pch
                    a2:32 = mem32[bufp + proto.ConfigureEvent.native_width]
                    a3:32 = mem32[bufp + proto.ConfigureEvent.native_height]
                    a4 = 760
                    a5 = 560
                    invoke rt.ensure_pool_size

                elseif kind == proto.EVENT_FRAME_SHOWN then
                    addr @a0, rstate
                    a0 += RuntimeState.prefs_pool
                    a1:32 = mem32[bufp + proto.Header.serial]
                    invoke rt.pool_on_frame_shown_serial

                elseif kind == proto.EVENT_BUFFER_RELEASED then
                    addr @a0, rstate
                    a0 += RuntimeState.prefs_pool
                    invoke rt.retire_old_pool

                elseif kind == proto.EVENT_FOCUS then
                    addr @a0, prefs_state
                    a1:32 = mem32[bufp + proto.Header.aux]
                    invoke core.prefs_set_focus

                elseif kind == proto.EVENT_POINTER then
                    if blen <u proto.PointerEvent.SIZE then
                        goto .done
                    end
                    invoke usys.u_clock_monotonic
                    a4 := r0
                    addr @a0, code_prefs
                    addr @a1, prefs_state
                    addr @a2, code_state
                    a3 := bufp
                    addr_stack @a5, frame.out
                    invoke cchrome.prefs_on_pointer

                    addr_stack @t0, frame.out
                    a0:32 = mem32[t0 + core.Outcome.action]
                    a2:32 = mem32[t0 + core.Outcome.aux]
                    if a0:32 == core.ACTION_CLOSE then
                        invoke close_prefs_window
                    elseif a0:32 == core.ACTION_MINIMIZE then
                        a0 := pch
                        a1 = proto.REQUEST_MINIMIZE
                        invoke window.request_state
                    elseif a0:32 == core.ACTION_TOGGLE_MAX then
                        a0 := pch
                        a1 = proto.REQUEST_TOGGLE_MAX
                        invoke window.request_state
                    elseif a0:32 == core.ACTION_BEGIN_MOVE then
                        a0 := pch
                        a1:32 = mem32[bufp + proto.PointerEvent.press_serial]
                        invoke window.begin_move
                    elseif a0:32 == core.ACTION_BEGIN_RESIZE then
                        a0 := pch
                        a1:32 = mem32[bufp + proto.PointerEvent.press_serial]
                        invoke window.begin_resize
                    elseif a0:32 == core.ACTION_SAVE_PREFS then
                        invoke save_user_settings
                        a0 = plugins.EV_THEME_CHANGE
                        invoke emit_plugin_event
                        invoke sync_picker_palette
                    end

                elseif kind == proto.EVENT_KEY then
                    if blen <u proto.KeyEvent.SIZE then
                        goto .done
                    end
                    addr @a0, code_prefs
                    addr @a1, prefs_state
                    a2 := bufp
                    addr_stack @a3, frame.out
                    invoke cchrome.prefs_on_key

                    addr_stack @t0, frame.out
                    a0:32 = mem32[t0 + core.Outcome.action]
                    a1:32 = mem32[t0 + core.Outcome.aux]
                    if a0:32 == core.ACTION_CLOSE then
                        if a1:32 ~= 0 then
                            // Ctrl+Q on Preferences window quits the entire app cleanly
                            invoke close_picker_window
                            invoke close_prefs_window
                            invoke stop_build
                            movi @a0, proto.HANDLE_WINDOW
                            invoke window.close
                            addr @t0, rstate
                            t1 = 1
                            mem32[t0 + RuntimeState.should_exit] = t1:32
                        else
                            invoke close_prefs_window
                        end
                    end

                elseif kind == proto.EVENT_MENU_ACTION then
                    a0:32 = mem32[bufp + proto.Header.serial]
                    a1 = 1
                    invoke dispatch_menu_action

                elseif kind == proto.EVENT_CLOSE_REQUESTED then
                    invoke close_prefs_window
                end
            .done:
                if rxh ~= 0 then
                    a0 := rxh
                    a1 = 0
                    a2 = 0
                    invoke rt.free_vmo
                end
            end
            ret
        end

    // ========================================================================
    // Shared Native File Picker Dialog (Open File / Open Folder / Save As)
    // ========================================================================

    // sync_picker_palette() — live-syncs Code's active color theme onto an open File Picker dialog
    align 4
    sync_picker_palette:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, t0 @ abi.t0, t1 @ abi.t1

            addr @t0, rstate
            t1 = mem64[t0 + RuntimeState.picker_win_ch]
            if t1 == 0 then
                ret
            end

            frame save abi.lr, locals(pal: u8[ui.ThemeSurfacePalette.SIZE]), align 16
                addr @a0, code_state
                addr_stack @a1, frame.pal
                invoke core.fill_picker_palette

                addr @a0, picker_state
                addr_stack @a1, frame.pal
                invoke fpick.picker_set_palette
            end
            ret
        end

    // close_picker_window() — tears down picker_win_ch, frees SurfacePool VMO & transient 64 KiB entries VMO
    align 4
    close_picker_window:
        do
            let pch @ abi.s0
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let t0 @ abi.t0, t1 @ abi.t1

            addr @t0, rstate
            t1 = mem64[t0 + RuntimeState.picker_win_ch]
            a0 = mem64[t0 + RuntimeState.picker_entries_vmo]
            if t1 == 0 then
                if a0 == 0 then
                    ret
                end
            end

            frame save abi.lr, abi.s0, align 16
                pch := t1
                if pch ~= 0 then
                    addr @t0, rstate
                    t1 = 0
                    mem64[t0 + RuntimeState.picker_win_ch] = t1
                    mem32[t0 + RuntimeState.picker_cfg_ser] = t1:32

                    a0 := pch
                    invoke window.close

                    a0 = sc.SYS_HANDLE_CLOSE
                    a1 := pch
                    a2 = 0
                    a3 = 0
                    a4 = 0
                    a5 = 0
                    invoke usys.u_syscall5

                    addr @t0, rstate
                    a0 = mem64[t0 + RuntimeState.picker_pool + rt.SurfacePool.vmo_h]
                    a1 = mem64[t0 + RuntimeState.picker_pool + rt.SurfacePool.vmo_va]
                    a2 = mem64[t0 + RuntimeState.picker_pool + rt.SurfacePool.vmo_bytes]
                    invoke rt.free_vmo

                    addr @a0, rstate
                    a0 += RuntimeState.picker_pool
                    invoke rt.retire_old_pool

                    addr @a0, rstate
                    a0 += RuntimeState.picker_pool
                    movi @a1, rt.SurfacePool.SIZE
                    invoke mem.zero
                end

                // Always release the transient 64 KiB PickerEntry VMO immediately on close
                addr @t0, rstate
                a0 = mem64[t0 + RuntimeState.picker_entries_vmo]
                if a0 ~= 0 then
                    a1 = mem64[t0 + RuntimeState.picker_entries_va]
                    movi @a2, PICKER_ENTRIES_VMO_BYTES
                    t1 = 0
                    mem64[t0 + RuntimeState.picker_entries_vmo] = t1
                    mem64[t0 + RuntimeState.picker_entries_va] = t1
                    invoke rt.free_vmo
                end

                addr @t0, picker_state
                t1 = 0
                mem64[t0 + fpick.FilePickerState.entries] = t1
            end
            ret
        end

    // open_picker_window(arg0 = mode: 0=PICK_OPEN_FILE, 1=PICK_OPEN_FOLDER, 2=PICK_SAVE_FILE)
    align 4
    open_picker_window:
        do
            let pmode @ abi.s0, pch @ abi.s1, pva @ abi.s2, used_def @ abi.s3, str_p @ abi.s4, str_l @ abi.s5
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, abi.s5, locals(spec: u8[fpick.FilePickerSpec.SIZE], plen32: u32), align 16
                pmode:32 := a0:32
                used_def = 0

                // Diskless fallback: use inline path bar if storage.exe is unavailable
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.has_storage]
                if t1:32 == 0 then
                    addr @a0, code_state
                    if pmode:32 == fpick.PICK_OPEN_FOLDER then
                        a1 = 3
                    elseif pmode:32 == fpick.PICK_SAVE_FILE then
                        a1 = 2
                    else
                        a1 = 1
                    end
                    invoke core.open_path_bar
                    goto .done
                end

                // Singleton invariant: focus/restore existing picker dialog if already open
                t1 = mem64[t0 + RuntimeState.picker_win_ch]
                if t1 ~= 0 then
                    a0 := t1
                    a1 = proto.REQUEST_RESTORE
                    invoke window.request_state
                    goto .done
                end

                // Lazily allocate transient 64 KiB RW VMO for PickerEntry[512]
                a0 = sc.SYS_VMOBJ_CREATE
                movi @a1, proto.HANDLE_SELF_JOB
                movi @a2, PICKER_ENTRIES_VMO_BYTES
                a3 = 0
                a4 = 0
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    goto .fallback_bar
                end
                if r0 == 0 then
                    goto .fallback_bar
                end
                addr @t0, rstate
                mem64[t0 + RuntimeState.picker_entries_vmo] = r0

                a2 := r0
                movi @a0, proto.HANDLE_SELF_SPACE
                a1 = 0
                a3 = 0
                movi @a4, PICKER_ENTRIES_VMO_BYTES
                a5 = mm.VM_PROT_READ | mm.VM_PROT_WRITE
                invoke usys.u_sys_vm_map
                if r1 ~= err.OK then
                    invoke close_picker_window
                    goto .fallback_bar
                end
                pva := r0
                addr @t0, rstate
                mem64[t0 + RuntimeState.picker_entries_va] = pva

                movi @a0, proto.HANDLE_WINDOW
                invoke window.create_window
                if r1 ~= err.OK then
                    invoke close_picker_window
                    goto .done
                end
                if r0 == 0 then
                    invoke close_picker_window
                    goto .done
                end
                pch := r0

                addr @t0, rstate
                mem64[t0 + RuntimeState.picker_win_ch] = pch
                t1 = 0
                mem32[t0 + RuntimeState.picker_cfg_ser] = t1:32

                addr @a0, rstate
                a0 += RuntimeState.picker_pool
                movi @a1, rt.SurfacePool.SIZE
                invoke mem.zero

                // Populate FilePickerSpec with Code's live color theme palette
                addr_stack @a0, frame.spec
                movi @a1, fpick.FilePickerSpec.SIZE
                invoke mem.zero

                addr_stack @t0, frame.spec
                mem32[t0 + fpick.FilePickerSpec.mode] = pmode:32
                t1 = 1
                mem32[t0 + fpick.FilePickerSpec.has_custom_pal] = t1:32
                addr @a0, code_state
                movi @t1, core.State.theme
                a0 += t1
                t1:32 = mem32[a0]
                mem32[t0 + fpick.FilePickerSpec.theme] = t1:32
                addr @a0, code_state
                movi @t1, core.State.accent
                a0 += t1
                t1:32 = mem32[a0]
                mem32[t0 + fpick.FilePickerSpec.accent] = t1:32
                mem64[t0 + fpick.FilePickerSpec.entries_ptr] = pva
                movi @t1, fpick.PICKER_MAX_ENTRIES
                mem32[t0 + fpick.FilePickerSpec.entries_cap] = t1:32

                addr @a0, code_state
                addr_stack @a1, frame.spec
                a1 += fpick.FilePickerSpec.custom_pal
                invoke core.fill_picker_palette

                // Smart starting directory: active project folder, else /Home/Projects (with /Home fallback)
                addr @a0, code_state
                addr_stack @a1, frame.plen32
                invoke core.get_project_path
                t1:32 = mem32[stack + frame.plen32]
                addr_stack @t0, frame.spec
                if t1:32 >u 0 then
                    mem64[t0 + fpick.FilePickerSpec.start_dir_ptr] = r0
                    mem32[t0 + fpick.FilePickerSpec.start_dir_len] = t1:32
                    used_def = 0
                else
                    addr @a0, str_home_projects
                    mem64[t0 + fpick.FilePickerSpec.start_dir_ptr] = a0
                    a1 = 14
                    mem32[t0 + fpick.FilePickerSpec.start_dir_len] = a1:32
                    used_def = 1
                end

                // For Save As: seed default_name with active tab's leaf filename (or "untitled.txt")
                if pmode:32 == fpick.PICK_SAVE_FILE then
                    addr @a0, code_state
                    addr_stack @a1, frame.plen32
                    invoke core.get_active_path
                    str_p := r0
                    str_l:32 = mem32[stack + frame.plen32]
                    if str_l >u 0 then
                        // Scan backwards for last '/' to extract leaf filename
                        t0 := str_l
                        while t0 >u 0 do
                            t0 -= 1
                            t1 = mem8[str_p + t0]
                            if t1 == 47 then
                                t0 += 1
                                str_p += t0
                                str_l -= t0
                                break
                            end
                        end
                    end
                    addr_stack @t0, frame.spec
                    if str_l >u 0 then
                        mem64[t0 + fpick.FilePickerSpec.default_name_ptr] = str_p
                        mem32[t0 + fpick.FilePickerSpec.default_name_len] = str_l:32
                    else
                        addr @a0, str_untitled_name
                        mem64[t0 + fpick.FilePickerSpec.default_name_ptr] = a0
                        a1 = 12
                        mem32[t0 + fpick.FilePickerSpec.default_name_len] = a1:32
                    end
                end

                addr @a0, picker_state
                addr_stack @a1, frame.spec
                invoke fpick.picker_init

                // Bind picker_win_ch to master Port under distinct KEY_PICKER_WIN
                addr @t0, rstate
                a1 = mem64[t0 + RuntimeState.port_h]
                a0 = sc.SYS_PORT_BIND
                a2 := pch
                a3 = ipc.SIG_READABLE | ipc.SIG_PEER_CLOSED
                a4 = KEY_PICKER_WIN
                a5 = 0
                invoke usys.u_syscall5
                if r1 ~= err.OK then
                    invoke close_picker_window
                    goto .fallback_bar
                end

                // Open 680x480 (min 560x380) ROLE_DIALOG parented to main Code window
                addr @a1, open_req
                a0 = 0
                t0 = 0
                while a0 <u proto.OpenRequest.SIZE do
                    mem64[a1 + a0] = t0
                    a0 += 8
                end
                t0 = proto.ROLE_DIALOG
                mem32[a1 + proto.OpenRequest.role] = t0:32
                addr @t0, rstate
                t1:32 = mem32[t0 + RuntimeState.main_surface_id]
                mem32[a1 + proto.OpenRequest.parent_id] = t1:32
                t0 = 6
                mem32[a1 + proto.OpenRequest.corner_radius] = t0:32
                movi @t0, fpick.PICKER_WIN_W_PT
                mem32[a1 + proto.OpenRequest.width] = t0:32
                movi @t0, fpick.PICKER_WIN_H_PT
                mem32[a1 + proto.OpenRequest.height] = t0:32
                movi @t0, fpick.PICKER_MIN_W_PT
                mem32[a1 + proto.OpenRequest.min_width] = t0:32
                movi @t0, fpick.PICKER_MIN_H_PT
                mem32[a1 + proto.OpenRequest.min_height] = t0:32
                t0 = proto.FLAG_RESIZABLE | proto.FLAG_MAXIMIZABLE | proto.FLAG_CLOSABLE | proto.FLAG_PREMUL_ALPHA | proto.FLAG_ROUNDED_CLIP
                mem32[a1 + proto.OpenRequest.surface_flags] = t0:32

                if pmode:32 == fpick.PICK_OPEN_FOLDER then
                    addr @str_p, str_pick_open_dir
                    str_l = 11
                elseif pmode:32 == fpick.PICK_SAVE_FILE then
                    addr @str_p, str_pick_save_as
                    str_l = 7
                else
                    addr @str_p, str_pick_open_file
                    str_l = 9
                end
                mem32[a1 + proto.OpenRequest.title_len] = str_l:32
                t0 = 9
                mem32[a1 + proto.OpenRequest.app_id_len] = t0:32

                a3 := a1
                a3 += proto.OpenRequest.title
                a0 = 0
                while a0 <u str_l do
                    t0 = mem8[str_p + a0]
                    mem8[a3 + a0] = t0
                    a0 += 1
                end

                addr @a2, str_app_id
                a3 := a1
                a3 += proto.OpenRequest.app_id
                a0 = 0
                while a0 <u 9 do
                    t0 = mem8[a2 + a0]
                    mem8[a3 + a0] = t0
                    a0 += 1
                end

                a0 := pch
                invoke window.open

                // Share Code's Global Menu with the File Picker dialog while focused
                addr @t0, rstate
                a2:32 = mem32[t0 + RuntimeState.gm_len]
                if a2:32 >u 0 then
                    a0 := pch
                    addr @a1, gm_out
                    invoke window.set_menu
                end

                // Load initial directory entries (falling back from /Home/Projects to /Home) and probe sidebar Places
                addr @a0, picker_state
                movi @a1, HANDLE_STORAGE_DIR
                addr @a2, rstate
                a2 += RuntimeState.fs_port_h
                addr @a3, dir_list_buf
                movi @a4, 3840
                invoke fpick.picker_load_storage_dir
                if r0 ~= 0 then
                    if used_def ~= 0 then
                        // Fallback from /Home/Projects to /Home if /Home/Projects does not exist
                        addr_stack @t0, frame.spec
                        addr @a0, str_home_root
                        mem64[t0 + fpick.FilePickerSpec.start_dir_ptr] = a0
                        a1 = 5
                        mem32[t0 + fpick.FilePickerSpec.start_dir_len] = a1:32
                        addr @a0, picker_state
                        addr_stack @a1, frame.spec
                        invoke fpick.picker_init
                        addr @a0, picker_state
                        movi @a1, HANDLE_STORAGE_DIR
                        addr @a2, rstate
                        a2 += RuntimeState.fs_port_h
                        addr @a3, dir_list_buf
                        movi @a4, 3840
                        invoke fpick.picker_load_storage_dir
                    end
                end

                addr @a0, picker_state
                movi @a1, HANDLE_STORAGE_DIR
                addr @a2, rstate
                a2 += RuntimeState.fs_port_h
                invoke fpick.picker_probe_places
                goto .done

            .fallback_bar:
                addr @a0, code_state
                if pmode:32 == fpick.PICK_OPEN_FOLDER then
                    a1 = 3
                elseif pmode:32 == fpick.PICK_SAVE_FILE then
                    a1 = 2
                else
                    a1 = 1
                end
                invoke core.open_path_bar
            .done:
            end
            ret
        end

    // flush_picker_frame() — independent 1-frame-in-flight presentation for picker_win_ch
    align 4
    flush_picker_frame:
        do
            let slot_i @ abi.s0, now_ns @ abi.s1, pch @ abi.s2
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            addr @t0, rstate
            t1 = mem64[t0 + RuntimeState.picker_win_ch]
            if t1 == 0 then
                ret
            end
            a0 = mem64[t0 + RuntimeState.picker_pool + rt.SurfacePool.vmo_va]
            if a0 == 0 then
                ret
            end

            frame save abi.lr, abi.s0, abi.s1, abi.s2, locals(surf: u8[blit.BlitSurface.SIZE], env: u8[ui.RenderEnv.SIZE]), align 16
                pch := t1
                t1:32 = mem32[t0 + RuntimeState.picker_pool + rt.SurfacePool.fresh_pool]
                if t1:32 ~= 0 then
                    addr @t0, picker_state
                    a0 = 1
                    mem32[t0 + fpick.FilePickerState.dirty] = a0:32
                else
                    addr @t0, picker_state
                    t1:32 = mem32[t0 + fpick.FilePickerState.dirty]
                    if t1:32 == 0 then
                        goto .done
                    end
                end

                invoke usys.u_clock_monotonic
                now_ns := r0
                addr @a0, rstate
                a0 += RuntimeState.picker_pool
                a1 := now_ns
                invoke rt.pool_can_present
                if r0 == 0 then
                    goto .done
                end

                addr @a0, rstate
                a0 += RuntimeState.picker_pool
                invoke rt.pool_acquire_back_slot
                if r1 == 0 then
                    goto .done
                end
                slot_i := r0

                addr @t0, rstate
                a1 := r1
                a2:32 = mem32[t0 + RuntimeState.picker_pool + rt.SurfacePool.native_w]
                a3:32 = mem32[t0 + RuntimeState.picker_pool + rt.SurfacePool.native_h]
                a4 := a2
                addr_stack @a0, frame.surf
                invoke blit.surface_init

                // Fill ui.RenderEnv from frame.surf and shared render_res
                addr_stack @t0, frame.env
                addr_stack @t1, frame.surf
                mem64[t0 + ui.RenderEnv.surface] = t1
                addr @a0, render_res
                t1 = mem64[a0 + core.RenderResources.fonts]
                mem64[t0 + ui.RenderEnv.fonts] = t1
                t1 = mem64[a0 + core.RenderResources.icons_pack]
                mem64[t0 + ui.RenderEnv.icons_pack] = t1
                t1 = mem64[a0 + core.RenderResources.icons_len]
                mem64[t0 + ui.RenderEnv.icons_len] = t1
                t1 = mem64[a0 + core.RenderResources.scratch]
                mem64[t0 + ui.RenderEnv.scratch] = t1
                t1 = mem64[a0 + core.RenderResources.scratch_len]
                mem64[t0 + ui.RenderEnv.scratch_len] = t1
                t1 = 0
                mem64[t0 + ui.RenderEnv.icon_cache] = t1

                addr @a0, picker_state
                addr_stack @a1, frame.env
                invoke fpick.picker_render

                addr @a0, rstate
                a3:32 = mem32[a0 + RuntimeState.picker_cfg_ser]
                a0 += RuntimeState.picker_pool
                a1 := pch
                a2:32 := slot_i:32
                a4 = 0
                a5 = 0
                invoke rt.pool_present
                if r0 ~= err.OK then
                    addr @t0, picker_state
                    a0 = 1
                    mem32[t0 + fpick.FilePickerState.dirty] = a0:32
                end
            .done:
            end
            ret
        end

    // handle_picker_event(buf_ptr, blen, rx_handle)
    align 4
    handle_picker_event:
        do
            let bufp @ abi.s0, blen @ abi.s1, kind @ abi.s2, rxh @ abi.s3, pch @ abi.s4, pmode @ abi.s5
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            frame save abi.lr, abi.s0, abi.s1, abi.s2, abi.s3, abi.s4, abi.s5, locals(out: u8[fpick.PickerOutcome.SIZE], rlen32: u32, pser32: u32), align 16
                bufp := a0
                blen := a1
                rxh := a2
                t0 = 0
                mem32[stack + frame.pser32] = t0:32
                addr @t0, rstate
                pch = mem64[t0 + RuntimeState.picker_win_ch]
                if pch == 0 then
                    goto .done
                end
                if blen <u proto.Header.SIZE then
                    goto .done
                end
                kind = mem16[bufp + proto.Header.kind]

                if kind == proto.EVENT_CONFIGURED then
                    if blen <u proto.ConfigureEvent.SIZE then
                        goto .done
                    end
                    addr @t0, rstate
                    t1:32 = mem32[bufp + proto.Header.serial]
                    mem32[t0 + RuntimeState.picker_cfg_ser] = t1:32

                    a0 := pch
                    a1:32 := t1:32
                    invoke window.ack_configure

                    addr @a0, picker_state
                    a1 := bufp
                    invoke fpick.picker_configure

                    addr @a0, rstate
                    a0 += RuntimeState.picker_pool
                    a1 := pch
                    a2:32 = mem32[bufp + proto.ConfigureEvent.native_width]
                    a3:32 = mem32[bufp + proto.ConfigureEvent.native_height]
                    movi @a4, fpick.PICKER_WIN_W_PT
                    movi @a5, fpick.PICKER_WIN_H_PT
                    invoke rt.ensure_pool_size

                elseif kind == proto.EVENT_FRAME_SHOWN then
                    addr @a0, rstate
                    a0 += RuntimeState.picker_pool
                    a1:32 = mem32[bufp + proto.Header.serial]
                    invoke rt.pool_on_frame_shown_serial

                elseif kind == proto.EVENT_BUFFER_RELEASED then
                    addr @a0, rstate
                    a0 += RuntimeState.picker_pool
                    invoke rt.retire_old_pool

                elseif kind == proto.EVENT_FOCUS then
                    addr @a0, picker_state
                    a1:32 = mem32[bufp + proto.Header.aux]
                    invoke fpick.picker_set_focus

                elseif kind == proto.EVENT_POINTER then
                    if blen <u proto.PointerEvent.SIZE then
                        goto .done
                    end
                    t0:32 = mem32[bufp + proto.PointerEvent.press_serial]
                    mem32[stack + frame.pser32] = t0:32
                    invoke usys.u_clock_monotonic
                    a2 := r0
                    addr @a0, picker_state
                    a1 := bufp
                    addr_stack @a3, frame.out
                    invoke fpick.picker_on_pointer
                    goto .dispatch_pick_out

                elseif kind == proto.EVENT_KEY then
                    if blen <u proto.KeyEvent.SIZE then
                        goto .done
                    end
                    addr @a0, picker_state
                    a1 := bufp
                    addr_stack @a2, frame.out
                    invoke fpick.picker_on_key
                    goto .dispatch_pick_out

                elseif kind == proto.EVENT_MENU_ACTION then
                    t0:32 = mem32[bufp + proto.Header.serial]
                    if t0:32 == proto.MENU_ACT_CLOSE_WINDOW then
                        addr @a0, code_state
                        invoke core.clear_close_after_save
                        invoke close_picker_window
                    elseif t0:32 == proto.MENU_ACT_QUIT then
                        invoke close_picker_window
                        invoke close_prefs_window
                        invoke stop_build
                        movi @a0, proto.HANDLE_WINDOW
                        invoke window.close
                        addr @t0, rstate
                        t1 = 1
                        mem32[t0 + RuntimeState.should_exit] = t1:32
                    end

                elseif kind == proto.EVENT_CLOSE_REQUESTED then
                    addr @a0, code_state
                    invoke core.clear_close_after_save
                    invoke close_picker_window
                end
                goto .done

            .dispatch_pick_out:
                addr_stack @t0, frame.out
                a0:32 = mem32[t0 + fpick.PickerOutcome.action]
                a2:32 = mem32[t0 + fpick.PickerOutcome.aux]
                if a0:32 == fpick.PICK_ACT_CONFIRM then
                    addr @t0, picker_state
                    pmode:32 = mem32[t0 + fpick.FilePickerState.mode]

                    addr @a0, picker_state
                    addr_stack @a1, frame.rlen32
                    invoke fpick.picker_get_result
                    t1:32 = mem32[stack + frame.rlen32]
                    if t1 >u 383 then
                        t1 = 383
                    end
                    addr @a1, picker_path_buf
                    a2 = 0
                    while a2 <u t1 do
                        t0 = mem8[r0 + a2]
                        mem8[a1 + a2] = t0
                        a2 += 1
                    end
                    t0 = 0
                    mem8[a1 + t1] = t0
                    mem32[stack + frame.rlen32] = t1:32

                    // Close picker & release transient 64 KiB VMO before opening/saving
                    invoke close_picker_window

                    a1:32 = mem32[stack + frame.rlen32]
                    if a1 >u 0 then
                        if pmode:32 == fpick.PICK_SAVE_FILE then
                            addr @a0, picker_path_buf
                            invoke storage.strip_slashes
                            if r1 >u 255 then
                                addr @a0, code_state
                                invoke core.clear_close_after_save
                                addr @a0, code_state
                                addr @a1, str_path_too_long
                                a2 = STR_PATH_TOO_LONG_LEN
                                invoke core.set_status
                            elseif r1 >u 0 then
                                a2 := r1
                                a1 := r0
                                addr @a0, code_state
                                invoke core.set_active_path
                                invoke gfs_save_file
                                if r0 ~= 0 then
                                    invoke close_prefs_window
                                    invoke stop_build
                                    movi @a0, proto.HANDLE_WINDOW
                                    invoke window.close
                                    addr @t0, rstate
                                    t1 = 1
                                    mem32[t0 + RuntimeState.should_exit] = t1:32
                                end
                            end
                        else
                            // PICK_OPEN_FILE or PICK_OPEN_FOLDER
                            addr @a0, picker_path_buf
                            invoke storage.strip_slashes
                            if r1 >u 255 then
                                addr @a0, code_state
                                addr @a1, str_path_too_long
                                a2 = STR_PATH_TOO_LONG_LEN
                                invoke core.set_status
                            else
                                addr @a0, picker_path_buf
                                a1:32 = mem32[stack + frame.rlen32]
                                invoke gfs_open_dropped_path
                            end
                        end
                    end

                elseif a0:32 == fpick.PICK_ACT_CANCEL then
                    addr @a0, code_state
                    invoke core.clear_close_after_save
                    invoke close_picker_window

                elseif a0:32 == fpick.PICK_ACT_RELOAD_DIR then
                    addr @a0, picker_state
                    movi @a1, HANDLE_STORAGE_DIR
                    addr @a2, rstate
                    a2 += RuntimeState.fs_port_h
                    addr @a3, dir_list_buf
                    movi @a4, 3840
                    invoke fpick.picker_load_storage_dir

                elseif a0:32 == fpick.PICK_ACT_CREATE_DIR then
                    addr @a0, picker_state
                    movi @a1, HANDLE_STORAGE_DIR
                    addr @a2, rstate
                    a2 += RuntimeState.fs_port_h
                    invoke fpick.picker_create_storage_dir
                    if r0 == 0 then
                        addr @a0, picker_state
                        movi @a1, HANDLE_STORAGE_DIR
                        addr @a2, rstate
                        a2 += RuntimeState.fs_port_h
                        addr @a3, dir_list_buf
                        movi @a4, 3840
                        invoke fpick.picker_load_storage_dir
                    end

                elseif a0:32 == fpick.PICK_ACT_BEGIN_MOVE then
                    a0 := pch
                    a1:32 = mem32[stack + frame.pser32]
                    invoke window.begin_move

                elseif a0:32 == fpick.PICK_ACT_BEGIN_RESIZE then
                    a0 := pch
                    a1:32 = mem32[stack + frame.pser32]
                    invoke window.begin_resize

                elseif a0:32 == fpick.PICK_ACT_MINIMIZE then
                    a0 := pch
                    a1 = proto.REQUEST_MINIMIZE
                    invoke window.request_state

                elseif a0:32 == fpick.PICK_ACT_TOGGLE_MAX then
                    a0 := pch
                    a1 = proto.REQUEST_TOGGLE_MAX
                    invoke window.request_state
                end

            .done:
                if rxh ~= 0 then
                    a0 := rxh
                    a1 = 0
                    a2 = 0
                    invoke rt.free_vmo
                end
            end
            ret
        end

    // ---- Entry Point ----
    align 4
    _start:
        do
            let ev_cnt @ abi.s0, ev_idx @ abi.s1, ev_key @ abi.s2
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3, a4 @ abi.arg4, a5 @ abi.arg5
            let r0 @ abi.ret0, r1 @ abi.ret1, t0 @ abi.t0, t1 @ abi.t1

            // 1. Initialize empty-window editor state, build ring, RO fonts/icons, ShellCtl, Bundle, Storage, Themes, Grammars & Lua Plugins
            addr @a0, code_state
            addr @a1, all_texts
            addr @a2, all_lines
            addr @a3, all_undos
            invoke core.init
            addr @a0, code_state
            addr @a1, build_ring_buf
            movi @a2, core.BUILD_RING_CAP
            invoke core.init_build_ring
            invoke init_assets
            invoke init_shell_ctl
            invoke init_bundle
            invoke init_storage
            invoke init_themes_grammars_plugins
            invoke init_intel
            invoke gfs_handle_launch_arg

            // 2. Create single master Port (0% idle CPU) and bind HANDLE_WINDOW
            a0 = sc.SYS_PORT_CREATE
            movi @a1, proto.HANDLE_SELF_JOB
            a2 = 16
            a3 = 0
            a4 = 0
            a5 = 0
            invoke usys.u_syscall5
            if r1 ~= err.OK then
                goto .exit_now
            end
            addr @t0, rstate
            mem64[t0 + RuntimeState.port_h] = r0

            a1 := r0
            a0 = sc.SYS_PORT_BIND
            movi @a2, proto.HANDLE_WINDOW
            a3 = ipc.SIG_READABLE | ipc.SIG_PEER_CLOSED
            a4 = KEY_WINDOW
            a5 = 0
            invoke usys.u_syscall5

            // Initialize Milotic UIML + CSS main-window chrome (HeaderBar, .sidebar.glass, StatusBar)
            addr @a0, code_ui_tree
            addr @a1, code_ui_nodes
            movi @a2, cchrome.CODE_UI_NODES
            addr @a3, code_ui_strings
            movi @a4, cchrome.CODE_UI_STRINGS
            invoke milotic.init_tree

            addr @a0, code_ui_sheet
            addr @a1, code_ui_rules
            movi @a2, cchrome.CODE_UI_RULES
            addr @a3, code_ui_decls
            movi @a4, cchrome.CODE_UI_DECLS
            invoke milotic.init_stylesheet

            addr @a0, code_ui_sheet
            addr @a1, code_ui_tracks
            movi @a2, cchrome.CODE_UI_TRACKS
            invoke milotic.set_stylesheet_tracks

            addr @a3, open_req
            addr @t0, code_uiml_start
            addr @t1, code_uiml_end
            t1 -= t0
            mem64[a3 + cchrome.CodeChromeAssets.uiml_ptr] = t0
            mem64[a3 + cchrome.CodeChromeAssets.uiml_len] = t1
            addr @t0, sys_css_start
            addr @t1, sys_css_end
            t1 -= t0
            mem64[a3 + cchrome.CodeChromeAssets.sys_css_ptr] = t0
            mem64[a3 + cchrome.CodeChromeAssets.sys_css_len] = t1
            addr @t0, code_css_start
            addr @t1, code_css_end
            t1 -= t0
            mem64[a3 + cchrome.CodeChromeAssets.app_css_ptr] = t0
            mem64[a3 + cchrome.CodeChromeAssets.app_css_len] = t1

            addr @a0, code_chrome
            addr @a1, code_ui_tree
            addr @a2, code_ui_sheet
            invoke cchrome.init

            // Initialize Milotic UIML + CSS secondary Preferences window (reusing shared code_ui_sheet!)
            addr @a0, code_prefs_tree
            addr @a1, code_prefs_nodes
            movi @a2, cchrome.CODE_PREFS_NODES
            addr @a3, code_prefs_strings
            movi @a4, cchrome.CODE_PREFS_STRINGS
            invoke milotic.init_tree

            addr @a0, code_prefs
            addr @a1, code_prefs_tree
            addr @a2, code_ui_sheet
            addr @a3, code_prefs_uiml_start
            addr @a4, code_prefs_uiml_end
            a4 -= a3
            invoke cchrome.prefs_init

            // 3. Open pure-CSD toplevel Code window (850x550 logical, min 450x400)
            addr @a1, open_req
            a0 = 0
            t0 = 0
            while a0 <u proto.OpenRequest.SIZE do
                mem64[a1 + a0] = t0
                a0 += 8
            end
            t0 = proto.ROLE_WINDOW
            mem32[a1 + proto.OpenRequest.role] = t0:32
            t0 = 6
            mem32[a1 + proto.OpenRequest.corner_radius] = t0:32
            t0 = 850
            mem32[a1 + proto.OpenRequest.width] = t0:32
            t0 = 550
            mem32[a1 + proto.OpenRequest.height] = t0:32
            t0 = 450
            mem32[a1 + proto.OpenRequest.min_width] = t0:32
            t0 = 400
            mem32[a1 + proto.OpenRequest.min_height] = t0:32
            t0 = proto.FLAG_RESIZABLE | proto.FLAG_CLOSABLE | proto.FLAG_MAXIMIZABLE | proto.FLAG_PREMUL_ALPHA | proto.FLAG_ROUNDED_CLIP | proto.FLAG_BACKDROP_BLUR
            mem32[a1 + proto.OpenRequest.surface_flags] = t0:32
            movi @t0, 22 | (328 << 8) | (246 << 20)
            mem32[a1 + proto.OpenRequest.header + proto.Header.aux] = t0:32
            t0 = 4
            mem32[a1 + proto.OpenRequest.title_len] = t0:32
            t0 = 9
            mem32[a1 + proto.OpenRequest.app_id_len] = t0:32

            addr @a2, str_init_title
            a3 := a1
            a3 += proto.OpenRequest.title
            a0 = 0
            while a0 <u 4 do
                t0 = mem8[a2 + a0]
                mem8[a3 + a0] = t0
                a0 += 1
            end

            addr @a2, str_app_id
            a3 := a1
            a3 += proto.OpenRequest.app_id
            a0 = 0
            while a0 <u 9 do
                t0 = mem8[a2 + a0]
                mem8[a3 + a0] = t0
                a0 += 1
            end

            movi @a0, proto.HANDLE_WINDOW
            invoke window.open
            invoke publish_global_menu

            // 4. Single-Port Blocking Event Loop (0% Idle CPU)
        .wait_loop:
            addr @t0, rstate
            t1:32 = mem32[t0 + RuntimeState.should_exit]
            if t1:32 ~= 0 then
                goto .exit_now
            end

            invoke ensure_anim_timer

            addr @t0, rstate
            a0 = sc.SYS_PORT_WAIT
            a1 = mem64[t0 + RuntimeState.port_h]
            addr @a2, port_evs
            a3 = 16
            a4 = 0
            a5 = 0
            invoke usys.u_syscall5
            if r1 ~= err.OK then
                goto .wait_loop
            end

            // Dispatch fired one-shot 16 ms animation timer if present
            ev_cnt := r0
            ev_idx = 0
            while ev_idx <u ev_cnt do
                t0 := ev_idx
                t0 <<= 6                    // * ipc.PortEvent.SIZE (64)
                addr @t1, port_evs
                t0 += t1
                ev_key = mem64[t0 + ipc.PortEvent.user_key]
                a1 = mem64[t0 + ipc.PortEvent.req_id]
                if ev_key == KEY_ANIM_TIMER then
                    addr @a0, rstate
                    a0 += RuntimeState.anim_timer
                    invoke rt.anim_timer_on_fired
                    if r0 ~= 0 then
                        invoke usys.u_clock_monotonic
                        a1 := r0
                        addr @a0, code_state
                        invoke core.on_anim_tick

                        invoke usys.u_clock_monotonic
                        a4 := r0
                        addr @a0, code_chrome
                        addr @a1, code_prefs
                        addr @a2, code_state
                        addr @a3, prefs_state
                        invoke cchrome.chrome_tick_anim
                    end
                elseif ev_key == KEY_BUILD_STREAM then
                    invoke drain_build_stream
                elseif ev_key == KEY_BUILD_PROC then
                    invoke on_build_proc_terminated
                end
                ev_idx += 1
            end

        .drain_window:
            movi @a0, proto.HANDLE_WINDOW
            addr @a1, ev_rx_buf
            movi @a2, ipc.CHAN_MAX_MSG_BYTES
            addr @a3, rx_handle
            invoke window.receive_event
            t0 = err.ERR_AGAIN
            if r1 == t0 then
                goto .drain_prefs
            end
            if r1 ~= err.OK then
                goto .exit_now
            end
            a1 := r0
            addr @a0, ev_rx_buf
            addr @t0, rx_handle
            a2 = mem64[t0]
            invoke handle_window_event
            addr @t0, rstate
            t1:32 = mem32[t0 + RuntimeState.should_exit]
            if t1:32 ~= 0 then
                goto .exit_now
            end
            goto .drain_window

        .drain_prefs:
            addr @t0, rstate
            a0 = mem64[t0 + RuntimeState.prefs_win_ch]
            if a0 == 0 then
                goto .drain_picker
            end
            addr @a1, ev_rx_buf
            movi @a2, ipc.CHAN_MAX_MSG_BYTES
            addr @a3, rx_handle
            invoke window.receive_event
            t0 = err.ERR_AGAIN
            if r1 == t0 then
                goto .drain_picker
            end
            if r1 ~= err.OK then
                // Peer closed on Preferences window tears down ONLY prefs_win_ch!
                invoke close_prefs_window
                goto .drain_picker
            end
            a1 := r0
            addr @a0, ev_rx_buf
            addr @t0, rx_handle
            a2 = mem64[t0]
            invoke handle_prefs_event
            addr @t0, rstate
            t1:32 = mem32[t0 + RuntimeState.should_exit]
            if t1:32 ~= 0 then
                goto .exit_now
            end
            goto .drain_prefs

        .drain_picker:
            addr @t0, rstate
            a0 = mem64[t0 + RuntimeState.picker_win_ch]
            if a0 == 0 then
                goto .batch_flush
            end
            addr @a1, ev_rx_buf
            movi @a2, ipc.CHAN_MAX_MSG_BYTES
            addr @a3, rx_handle
            invoke window.receive_event
            t0 = err.ERR_AGAIN
            if r1 == t0 then
                goto .batch_flush
            end
            if r1 ~= err.OK then
                // Peer closed on File Picker tears down ONLY picker_win_ch!
                invoke close_picker_window
                goto .batch_flush
            end
            a1 := r0
            addr @a0, ev_rx_buf
            addr @t0, rx_handle
            a2 = mem64[t0]
            invoke handle_picker_event
            addr @t0, rstate
            t1:32 = mem32[t0 + RuntimeState.should_exit]
            if t1:32 ~= 0 then
                goto .exit_now
            end
            goto .drain_picker

        .batch_flush:
            // Coalesce incremental lint/index, cursor & frame presentation to ONCE per wake batch
            addr @a0, code_state
            invoke core.intel_needs_lint
            if r0 ~= 0 then
                invoke intel_refresh_active
            end
            invoke sync_cursor
            invoke flush_frame
            addr @t0, rstate
            a1 = mem64[t0 + RuntimeState.prefs_win_ch]
            if a1 ~= 0 then
                addr @a0, rstate
                a0 += RuntimeState.prefs_pool
                addr @t0, prefs_state
                a2:32 = mem32[t0 + core.PrefsState.desired_cursor]
                invoke rt.sync_cursor
                invoke flush_prefs_frame
            end
            addr @t0, rstate
            a1 = mem64[t0 + RuntimeState.picker_win_ch]
            if a1 ~= 0 then
                addr @a0, rstate
                a0 += RuntimeState.picker_pool
                addr @t0, picker_state
                a2:32 = mem32[t0 + fpick.FilePickerState.desired_cursor]
                invoke rt.sync_cursor
                invoke flush_picker_frame
            end
            goto .wait_loop

        .exit_now:
            invoke close_picker_window
            invoke close_prefs_window
            invoke stop_build
            addr @t0, rstate
            a0 = mem64[t0 + RuntimeState.pool + rt.SurfacePool.vmo_h]
            a1 = mem64[t0 + RuntimeState.pool + rt.SurfacePool.vmo_va]
            a2 = mem64[t0 + RuntimeState.pool + rt.SurfacePool.vmo_bytes]
            invoke rt.free_vmo

            addr @a0, rstate
            invoke rt.retire_old_pool

            addr @t0, rstate
            a0 = mem64[t0 + RuntimeState.custom_font_vmo]
            a1 = mem64[t0 + RuntimeState.custom_font_va]
            a2 = mem64[t0 + RuntimeState.custom_font_mlen]
            invoke rt.free_vmo

            addr @t0, rstate
            a0 = mem64[t0 + RuntimeState.plug_heap_vmo]
            a1 = mem64[t0 + RuntimeState.plug_heap_va]
            movi @a2, PLUGIN_HEAP_BYTES
            invoke rt.free_vmo

            addr @t0, rstate
            a0 = mem64[t0 + RuntimeState.intel_arena_vmo]
            a1 = mem64[t0 + RuntimeState.intel_arena_va]
            movi @a2, INTEL_ARENA_BYTES
            invoke rt.free_vmo

            a0 = sc.SYS_PROC_EXIT
            a1 = 0
            a2 = 0
            a3 = 0
            a4 = 0
            a5 = 0
            invoke usys.u_syscall5
        .spin:
            a0 = sc.SYS_THREAD_YIELD
            a1 = 0
            a2 = 0
            a3 = 0
            a4 = 0
            a5 = 0
            invoke usys.u_syscall5
            goto .spin
        end

    emit usys.text
    emit mem.text
    emit unicode.text
    emit toml.text
    emit parse.text
    emit json.text
    emit storage.text
    emit blit.text
    emit math.text
    emit color.text
    emit motion.text
    emit surface.text
    emit effects.text
    emit font.text
    emit vector.text
    emit window.text
    emit gmenu.text
    emit rt.text
    emit klua.text
    emit mtypes.text
    emit msink.text
    emit muiml.text
    emit mcss.text
    emit mlay.text
    emit mprev.text
    emit mren.text
    emit milotic.text
    emit themes.text
    emit grammar.text
    emit intel.text
    emit plugins.text
    emit core.text
    emit cchrome.text
    // Keep std/ui/fpick modules that use addr.near right next to SEG_RO for AArch64 +-1 MiB range
    emit deflate.text
    emit codec.text
    emit png.text
    emit ui.text
    emit fpick.text
end
