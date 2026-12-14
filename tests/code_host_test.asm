// user/apps/code/tests/code_host_test.asm — End-to-End Host Verification Binary for Code.app
// Tests the REAL packed Code.app GRD1 bundle (all 18 TOML themes, all 15 Ruby+TextMate grammars, Lua plugins) + code_core!

if_abi darwin_a64
    org 0x100000000
    import "std/macho64_exe.asm" as mo_exe
    import "std/abi/darwin.asm" as dsys
else
    org 0x400000
    import "std/elf64_exe.asm" as elf_exe
    import "std/abi/linux.asm" as lsys
end
import "std/os/io.asm" as osio
import "std/mem.asm" as mem
import "std/unicode.asm" as unicode
import "std/toml.asm" as toml
import "std/parse.asm" as parse
import "std/json.asm" as json
import "std/gfx/blit.asm" as blit
import "std/compress/deflate.asm" as deflate
import "std/enc/codec.asm" as codec
import "std/gfx/png.asm" as png
import "user/lib/gfx/math.asm" as math
import "user/lib/gfx/color.asm" as color
import "user/lib/gfx/motion.asm" as motion
import "user/lib/gfx/surface.asm" as surface
import "user/lib/gfx/blur_shadow.asm" as effects
import "user/lib/gfx/font.asm" as font
import "user/vex/vector.asm" as vector
import "user/emerald/common/panel_ui.asm" as ui
import "kahlua/lib.asm" as klua
import "user/apps/code/themes.asm" as themes
import "user/apps/code/grammar.asm" as grammar
import "user/apps/code/intel.asm" as intel
import "user/apps/code/plugins.asm" as plugins
import "user/apps/code/code_core.asm" as core
import "user/apps/code/tests/test_core.asm" as tcore

PLUGIN_HEAP_BYTES = 524288
INTEL_ARENA_BYTES = 524288
JSON_TOK_CAP      = 2048

ehdr:
if_abi darwin_a64
    emit mo_exe.hdr_minimal_bss(entry=_start, base=ehdr, text_end=text_end, file_end=file_end, bss_size=bss_end - bss_start)
else
    emit elf_exe.wx(entry=_start, text_end=text_end, mem_end=bss_end)
end

contract plugin_dispatch_trampoline
    inputs    abi.arg0, abi.arg1, abi.arg2
    outputs   abi.ret0
    clobbers  abi.volatile_gp, flags
    stack_net 0
end

// ---- Code ----
    align 4
    plugin_dispatch_trampoline:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2, a3 @ abi.arg3
            a3 := a2
            a2 := a1
            a1 := a0
            addr @a0, g_plug_host
            tail_invoke plugins.handle_native
        end

    align 4
    _start:
if_abi darwin_a64
        bl host_main
        mov x16, dsys.SYS_EXIT
        svc 0x80
        brk 0
elseif_arch aarch64
        bl host_main
        mov x8, lsys.SYS_EXIT_GROUP
        svc 0
        brk 0
else
        and rsp, -16
        call host_main
        mov rdi, rax
        mov eax, lsys.SYS_EXIT_GROUP
        syscall
        ud2
end

    align 4
    host_main:
        do
            let a0 @ abi.arg0, a1 @ abi.arg1, a2 @ abi.arg2
            let r0 @ abi.ret0, t0 @ abi.t0, t1 @ abi.t1, code_s @ abi.s0
            frame save abi.lr, abi.s0, align 16

            addr @t0, g_assets
            addr @t1, inc_code_app
            mem64[t0 + tcore.TestAssets.code_app_grd_p] = t1
            movi @t1, inc_code_app_end - inc_code_app
            mem64[t0 + tcore.TestAssets.code_app_grd_n] = t1

            addr @t1, plugin_dispatch_trampoline
            mem64[t0 + tcore.TestAssets.plugin_dispatch] = t1
            addr @t1, g_plug_heap
            mem64[t0 + tcore.TestAssets.plugin_heap_p] = t1
            movi @t1, PLUGIN_HEAP_BYTES
            mem64[t0 + tcore.TestAssets.plugin_heap_n] = t1

            addr @t1, g_intel_arena
            mem64[t0 + tcore.TestAssets.intel_arena_p] = t1
            movi @t1, INTEL_ARENA_BYTES
            mem64[t0 + tcore.TestAssets.intel_arena_n] = t1

            addr @t1, g_theme_reg
            mem64[t0 + tcore.TestAssets.theme_reg] = t1
            addr @t1, g_gram_reg
            mem64[t0 + tcore.TestAssets.gram_reg] = t1
            addr @t1, g_intel_idx
            mem64[t0 + tcore.TestAssets.intel_idx] = t1
            addr @t1, g_intel_diags
            mem64[t0 + tcore.TestAssets.intel_diags] = t1
            addr @t1, g_intel_comps
            mem64[t0 + tcore.TestAssets.intel_comps] = t1
            addr @t1, g_intel_locs
            mem64[t0 + tcore.TestAssets.intel_locs] = t1
            addr @t1, g_plug_host
            mem64[t0 + tcore.TestAssets.plug_host] = t1
            addr @t1, g_code_st
            mem64[t0 + tcore.TestAssets.code_st] = t1
            addr @t1, g_all_texts
            mem64[t0 + tcore.TestAssets.all_texts] = t1
            addr @t1, g_all_lines
            mem64[t0 + tcore.TestAssets.all_lines] = t1
            addr @t1, g_all_lstates
            mem64[t0 + tcore.TestAssets.all_lstates] = t1
            addr @t1, g_all_undos
            mem64[t0 + tcore.TestAssets.all_undos] = t1
            addr @t1, g_json_toks
            mem64[t0 + tcore.TestAssets.json_toks] = t1
            movi @t1, JSON_TOK_CAP
            mem32[t0 + tcore.TestAssets.json_cap] = t1:32

            a0 := t0
            invoke tcore.run_all_tests
            code_s := r0

            if code_s == 0 then
                a0 = 1
                addr @a1, msg_pass
                movi @a2, msg_pass_end - msg_pass
                invoke osio.write_all
            else
                a0 = 1
                addr @a1, msg_fail
                movi @a2, msg_fail_end - msg_fail
                invoke osio.write_all
            end

            r0 := code_s
            end
            ret
        end

    emit osio.text
    emit mem.text
    emit unicode.text
    emit toml.text
    emit parse.text
    emit json.text
    emit blit.text
    emit deflate.text
    emit codec.text
    emit png.text
    emit math.text
    emit color.text
    emit motion.text
    emit surface.text
    emit effects.text
    emit font.text
    emit vector.text
    emit ui.text
    emit klua.text
    emit themes.text
    emit grammar.text
    emit intel.text
    emit plugins.text
    emit core.text
    emit tcore.text

align 8
    msg_pass: byte "[PASS] code_host_test: 18 themes + HeaderBar + 15 Ruby/TextMate grammars + ReDoS + empty window + tree + Kahlua plugins + Code Intel (index/goto-def/refs/complete/lint/format/rename/lua-providers)\n"
    msg_pass_end:
    msg_fail: byte "[FAIL] code_host_test failed (see exit code)\n"
    msg_fail_end:

    inc_code_app: incbin "build/x64/apps/Code.app"
    inc_code_app_end:

    emit unicode.rodata
    emit deflate.rodata
    emit codec.rodata
    emit png.rodata
    emit math.rodata
    emit color.rodata
    emit vector.rodata
    emit ui.rodata
    emit klua.rodata
    emit themes.rodata
    emit grammar.rodata
    emit intel.rodata
    emit plugins.rodata
    emit core.rodata
    emit tcore.rodata
text_end:
if_abi darwin_a64
    align 0x4000
else
    align 0x1000
end
file_end:

region bss, address=file_end
bss_start:
    g_assets:      reserve u8[tcore.TestAssets.SIZE], align=16
    g_theme_reg:   reserve u8[themes.ThemeRegistry.SIZE], align=16
    g_gram_reg:    reserve u8[grammar.GrammarRegistry.SIZE], align=16
    g_intel_idx:   reserve u8[intel.WorkspaceIndex.SIZE], align=16
    g_intel_diags: reserve u8[core.INTEL_DIAG_CAP * intel.Diagnostic.SIZE], align=16
    g_intel_comps: reserve u8[core.INTEL_COMP_CAP * intel.CompletionItem.SIZE], align=16
    g_intel_locs:  reserve u8[core.INTEL_LOC_CAP * intel.LocationResult.SIZE], align=16
    g_plug_host:   reserve u8[plugins.PluginHost.SIZE], align=16
    g_code_st:     reserve u8[core.State.SIZE], align=16
    g_all_texts:   reserve u8[core.MAX_TABS * core.TEXT_CAP], align=16
    g_all_lines:   reserve u32[core.MAX_TABS * core.MAX_LINES], align=16
    g_all_lstates: reserve u8[core.MAX_TABS * core.MAX_LINES], align=16
    g_all_undos:   reserve u8[core.MAX_TABS * core.UNDO_CAP * core.UndoEntry.SIZE], align=16
    g_json_toks:   reserve u8[JSON_TOK_CAP * json.JsonToken.SIZE], align=16
    g_plug_heap:   reserve u8[PLUGIN_HEAP_BYTES], align=16
    g_intel_arena: reserve u8[INTEL_ARENA_BYTES], align=16
bss_end:
end
